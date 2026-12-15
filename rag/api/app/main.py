"""واجهة «البحث الذكي» (FastAPI):
  GET  /health            حالة المنظومة وعدد النصوص
  POST /search {q}        فهم السؤال واسترجاع النصوص بالمعنى (سريع، دون نموذج لغوي)
  POST /answer {q, ids}   جواب يصوغه النموذج من النصوص المسترجعة وحدها، بمراجعها
الضوابط (أمر الشيخ وحيد): لا آية إلا بنصها واسم سورتها ورقمها، ولا حديث إلا بتخريجه ودرجته،
ولا يُعرض من الأحاديث إلا المقبول، ولا اختلاق: إن لم توجد مادة كافية صُرّح بذلك."""
import json
import os
import re
import threading
import time

import httpx
import psycopg
from fastapi import FastAPI, HTTPException
from fastapi.responses import HTMLResponse
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from qdrant_client import QdrantClient
from qdrant_client.models import FieldCondition, Filter, MatchValue

from . import publish
from .common import COLLECTION, LIBRARY, LLM_MODEL, OLLAMA_URL, PG_DSN, QDRANT_URL, embed_query, norm

app = FastAPI(title='البحث الذكي – تطبيق الشريعة في حياتك')
app.add_middleware(CORSMiddleware, allow_origins=['*'], allow_methods=['GET', 'POST'], allow_headers=['*'])
qd = QdrantClient(url=QDRANT_URL, timeout=30)

# خريطة المواضيع نفسها التي في التطبيق: تقوّي فهم الأسئلة الشائعة بآياتها وأحاديثها الأصلية
TOPICS = []
for _p in (os.path.join(LIBRARY, 'assets/smart/topics.json'), os.path.join(os.path.dirname(__file__), 'topics.json')):
    try:
        TOPICS = json.load(open(_p, encoding='utf-8'))['topics']
        break
    except Exception:
        pass


@app.on_event('startup')
def _startup():
    publish.start()
    # تحميل نموذج التمثيل مبكراً حتى يكون أول سؤال سريعاً
    threading.Thread(target=lambda: embed_query('بسم الله'), daemon=True).start()


def core(w: str) -> str:
    for p in ('وبال', 'فبال', 'وال', 'فال', 'بال', 'كال', 'لل', 'ال'):
        if w.startswith(p) and len(w) - len(p) >= 3:
            w = w[len(p):]
            break
    else:
        if len(w) > 4 and w[0] in 'وفب':
            w = w[1:]
    for s in ('كما', 'هما', 'هم', 'ها', 'كم', 'نا', 'ني', 'ي', 'ك'):
        if w.endswith(s) and len(w) - len(s) >= 3:
            w = w[:-len(s)]
            break
    return w


def topics_of(q: str):
    qn = re.sub('[^ء-ي ]', ' ', norm(q))
    ws = qn.split()
    cores = [core(w) for w in ws]
    out = []
    for t in TOPICS:
        for tr in t['triggers']:
            if ' ' in tr:
                hit = f' {tr} ' in f' {qn} '
            else:
                ct = core(tr)
                hit = any(w == tr or c == tr or c == ct or (len(tr) >= 4 and c.startswith(tr)) for w, c in zip(ws, cores))
            if hit:
                out.append(t)
                break
    return out


def rows(pg, where: str, params) -> list:
    cur = pg.execute(f'SELECT id, kind, title, body, ref, meta, point FROM docs WHERE {where}', params)
    return [dict(id=r[0], kind=r[1], title=r[2], body=r[3], ref=r[4], meta=r[5], point=r[6]) for r in cur.fetchall()]


def view(d: dict) -> dict:
    """ما يُرسل للتطبيق: النص ومرجعه، وللآية تفسيرها، وللحديث تخريجه ودرجته."""
    m = d['meta']
    out = {'id': d['id'], 'kind': d['kind'], 'title': d['title'], 'text': d['body'], 'ref': d['ref']}
    if d['kind'] == 'ayah':
        out.update(surah=m['surah'], fromAyah=m['from'], toAyah=m['to'], tafsir=m['tafsir'], message=m['message'], apply=m['apply'], source=m['source'])
    elif d['kind'] == 'hadith':
        out.update(book=m['bookAr'], n=m['n'], grade=m['grade'], takhrij=f"رواه {m['bookAr'].replace('صحيح ', '').replace('سنن ', '').replace('جامع ', '')} ({m['n']})")
    elif d['kind'] == 'chapter':
        out.update(book=m['book'], bookTitle=m['bookTitle'], page=m['page'])
    return out


class SearchIn(BaseModel):
    q: str = Field(min_length=3, max_length=500)


class AnswerIn(BaseModel):
    q: str = Field(min_length=3, max_length=500)
    ids: list[str] = Field(default_factory=list, max_length=12)


@app.get('/health')
def health():
    try:
        with psycopg.connect(PG_DSN) as pg:
            n = dict(pg.execute('SELECT kind, count(*) FROM docs GROUP BY kind').fetchall())
    except Exception as e:
        raise HTTPException(503, f'قاعدة البيانات غير جاهزة: {e}')
    return {'ok': True, 'docs': n, 'model': MODEL_NAME, 'provider': PROVIDER, 'public_url': publish.state['url'], 'published': publish.state['published'] == publish.state['url'] and bool(publish.state['url']), 'tunnel': publish.state['tunnel'], 'publish_error': publish.state['error'], 'qaf': bool(QAF_KEY)}


@app.get('/', response_class=HTMLResponse)
@app.get('/ask', response_class=HTMLResponse)
def page():
    """صفحة تجربة بالعربية: يكتب فيها المالك سؤالاً ويرى الجواب ومراجعه."""
    return open(os.path.join(os.path.dirname(__file__), 'page.html'), encoding='utf-8').read()


@app.post('/search')
def search(inp: SearchIn):
    t0 = time.time()
    tops = topics_of(inp.q)
    v = embed_query(inp.q)
    want = {'ayah': 5, 'hadith': 5, 'chapter': 3, 'lesson': 3}
    found: dict[str, list[int]] = {}
    for kind, k in want.items():
        must = [FieldCondition(key='kind', match=MatchValue(value=kind))]
        if kind == 'hadith':
            must.append(FieldCondition(key='accepted', match=MatchValue(value=True)))
        res = qd.query_points(COLLECTION, query=v, query_filter=Filter(must=must), limit=k, with_payload=False).points
        found[kind] = [p.id for p in res]
    with psycopg.connect(PG_DSN) as pg:
        out = {}
        for kind, pts in found.items():
            got = {d['point']: d for d in rows(pg, 'point = ANY(%s)', (pts,))} if pts else {}
            out[kind] = [got[p] for p in pts if p in got]
        # الآيات والأحاديث الأصلية للموضوع أولاً
        anchor_ay, anchor_h = [], []
        for t in tops:
            for s, a in t['ayat'][:3]:
                anchor_ay += rows(pg, "kind='ayah' AND (meta->>'surah')::int=%s AND (meta->>'from')::int<=%s AND (meta->>'to')::int>=%s", (s, a, a))
            for h in t['hadith'][:3]:
                anchor_h += rows(pg, 'id=%s', (f"hadith:{h['book']}:{h['n']}",))
    def merge(first, rest, n):
        seen, res = set(), []
        for d in first + rest:
            if d['id'] not in seen:
                seen.add(d['id'])
                res.append(view(d))
        return res[:n]
    return {
        'q': inp.q,
        'topics': [t['title'] for t in tops],
        'ayat': merge(anchor_ay, out['ayah'], 6),
        'hadith': merge(anchor_h, out['hadith'], 6),
        'chapters': merge([], out['chapter'], 3),
        'lessons': merge([], out['lesson'], 3),
        'ms': int((time.time() - t0) * 1000),
    }


SYSTEM = """أنت مساعد في تطبيق «الشريعة في حياتك» تحت إشراف الشيخ وحيد بالي.
تجيب عن مشكلة المستخدم بالاعتماد على «المصادر» المرقّمة المعطاة لك فقط.
الضوابط الواجبة:
- لا تذكر آية ولا حديثاً ولا قولاً إلا من المصادر المعطاة، واذكر رقم مصدره بين قوسين مربعين هكذا [١].
- لا تخترع حديثاً ولا حكماً شرعياً ولا تنسب قولاً لعالم.
- لا تنقل نص الآية أو الحديث كاملاً؛ أشر إليه برقمه فقط، فالتطبيق يعرض النص بمرجعه.
- إن لم تكفِ المصادر للجواب فقل: «لم أجد في مكتبة التطبيق ما يكفي للجواب عن هذا»، ولا تزد.
- اكتب بالعربية الفصحى السهلة، باختصار (من ٥ إلى ١٠ أسطر)، ثم «خطوات عملية» مرقّمة (٣ إلى ٥) مستمدة من المصادر.
- إن كانت المسألة تحتاج فتوى في حالة خاصة فانصح بسؤال أهل العلم."""

AR = '٠١٢٣٤٥٦٧٨٩'
# مَن يصوغ الجواب: Gemini (خدمة Google AI Studio المجانية بمفتاح المالك) إن وُجد مفتاحه، وإلا Ollama على الجهاز
GEMINI_KEY = os.environ.get('GEMINI_API_KEY', '').strip()
GEMINI_MODEL = os.environ.get('GEMINI_MODEL', 'gemini-flash-latest')
PROVIDER = 'gemini' if GEMINI_KEY else 'ollama'
MODEL_NAME = GEMINI_MODEL if PROVIDER == 'gemini' else LLM_MODEL


GEMINI_FALLBACKS = [m for m in dict.fromkeys([GEMINI_MODEL, 'gemini-2.5-flash', 'gemini-2.5-flash-lite', 'gemini-2.0-flash']) if m]


def generate(prompt: str) -> str:
    global MODEL_NAME
    if PROVIDER == 'gemini':
        # خوادم Google المجانية تردّ أحياناً 503 (ضغط) أو 429 (حدّ الطلبات): نعيد المحاولة ثم ننتقل لنموذج بديل
        last = None
        for model in GEMINI_FALLBACKS:
            # النماذج «المفكِّرة» تصرف حدّ الكلمات في التفكير فيُقطع الجواب: نطفئ التفكير ونرفع الحد
            gen = {'temperature': 0.2, 'maxOutputTokens': 4096, 'thinkingConfig': {'thinkingBudget': 0}}
            for attempt in range(3):
                try:
                    r = httpx.post(f'https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent', timeout=90,
                                   headers={'x-goog-api-key': GEMINI_KEY, 'Content-Type': 'application/json'},
                                   json={'systemInstruction': {'parts': [{'text': SYSTEM}]},
                                         'contents': [{'role': 'user', 'parts': [{'text': prompt}]}],
                                         'generationConfig': gen})
                    if r.status_code in (429, 500, 502, 503, 504):
                        last = f'{model}: {r.status_code}'
                        time.sleep(2 + 3 * attempt)
                        continue
                    if r.status_code == 400 and 'thinkingConfig' in gen:
                        gen = {'temperature': 0.2, 'maxOutputTokens': 8192}
                        continue
                    if r.status_code == 404:
                        last = f'{model}: 404'
                        break
                    r.raise_for_status()
                    cand = r.json()['candidates'][0]
                    text = ''.join(p.get('text', '') for p in cand.get('content', {}).get('parts', []) if not p.get('thought')).strip()
                    if cand.get('finishReason') == 'MAX_TOKENS' and 'thinkingConfig' in gen:
                        gen = {'temperature': 0.2, 'maxOutputTokens': 8192}
                        continue
                    MODEL_NAME = model
                    return text
                except (httpx.TimeoutException, httpx.TransportError) as e:
                    last = f'{model}: {e}'
        raise RuntimeError(f'خوادم Gemini مشغولة الآن، أعد المحاولة بعد قليل ({last})')
    r = httpx.post(f'{OLLAMA_URL}/api/chat', timeout=600, json={
        'model': MODEL_NAME, 'stream': False,
        'options': {'temperature': 0.2, 'num_predict': 700, 'num_ctx': 6144},
        'messages': [{'role': 'system', 'content': SYSTEM}, {'role': 'user', 'content': prompt}],
    })
    r.raise_for_status()
    return r.json()['message']['content'].strip()


def ar(n: int) -> str:
    return ''.join(AR[int(c)] for c in str(n))


@app.post('/answer')
def answer(inp: AnswerIn):
    t0 = time.time()
    with psycopg.connect(PG_DSN) as pg:
        got = {d['id']: d for d in rows(pg, 'id = ANY(%s)', (inp.ids,))}
    srcs = [got[i] for i in inp.ids if i in got and (got[i]['kind'] != 'hadith' or got[i]['meta'].get('accepted'))]
    if not srcs:
        return {'answer': 'لم أجد في مكتبة التطبيق ما يكفي للجواب عن هذا.', 'cited': [], 'model': MODEL_NAME, 'ms': 0}
    ctx = []
    for i, d in enumerate(srcs, 1):
        m = d['meta']
        if d['kind'] == 'ayah':
            ctx.append(f"[{ar(i)}] آية – {d['ref']}: {d['body']}\nخلاصة التفسير: {m['tafsir']}\nرسالة الآية: {m['message']}\nالتطبيق: {'؛ '.join(m['apply'])}")
        elif d['kind'] == 'hadith':
            ctx.append(f"[{ar(i)}] حديث – {d['ref']} – الدرجة: {m['grade']}: {d['body'][:900]}")
        else:
            ctx.append(f"[{ar(i)}] {d['title']}: {d['body'][:600]}")
    prompt = (f"المصادر:\n\n" + '\n\n'.join(ctx) + f"\n\nسؤال المستخدم: {inp.q}\n\n"
              "تذكير: كل جملة فيها معلومة يجب أن تنتهي برقم مصدرها مثل [١]. لا تكتب آية أو حديثاً أو نصيحة ليس لها رقم من المصادر أعلاه.")
    try:
        text = generate(prompt)
    except Exception as e:
        raise HTTPException(503, f'نموذج الذكاء الاصطناعي غير متاح: {e}')
    raw = text
    text = re.sub(r'\*\*|^#+\s*', '', text, flags=re.M)  # إزالة رموز التنسيق (** و #) لتظهر نصاً نظيفاً في التطبيق
    # توحيد أشكال الإحالة: (١) 【١】 [المصدر ١] [مصدر 1] ← [١]
    text = re.sub(r'[\(\[【「]\s*(?:المصدر|مصدر|رقم)?\s*([٠-٩0-9]+(?:\s*[،,و]\s*[٠-٩0-9]+)*)\s*[\)\]】」]',
                  lambda mo: '[' + re.sub(r'\s*[،,و]\s*', '، ', mo.group(1)) + ']', text)
    # التحقق: أرقام المصادر المذكورة يجب أن تكون من المصادر المعطاة، وغيرها يُحذف
    to_int = lambda s: int(s.translate(str.maketrans(AR, '0123456789')))
    def fix(mo):
        nums = [x for x in re.split('[،,\\s]+', mo.group(1)) if x]
        ok = [x for x in nums if x.translate(str.maketrans(AR, '0123456789')).isdigit() and 1 <= to_int(x) <= len(srcs)]
        return f"[{'، '.join(ok)}]" if ok else ''
    text = re.sub(r'\[([٠-٩0-9،,\s]+)\]', fix, text)
    cited = sorted({to_int(x) for x in re.findall('[٠-٩0-9]+', ' '.join(re.findall(r'\[([٠-٩0-9،,\s]+)\]', text)))})
    if not cited and 'لم أجد' not in text:
        # جواب بلا أي مرجع لا يُعرض، حتى لا يُنسب إلى المكتبة ما ليس فيها
        print('جواب بلا مراجع رُفض:', raw[:500].replace('\n', ' '), flush=True)
        return {'answer': 'لم أجد في مكتبة التطبيق ما يكفي للجواب عن هذا.', 'cited': [], 'model': MODEL_NAME, 'rejected': raw[:1500],
                'ms': int((time.time() - t0) * 1000)}
    return {'answer': text, 'cited': [{'n': ar(i), 'id': srcs[i - 1]['id'], 'ref': srcs[i - 1]['ref']} for i in cited],
            'sources': [{'n': ar(i), 'id': d['id'], 'ref': d['ref']} for i, d in enumerate(srcs, 1)],
            'model': MODEL_NAME, 'ms': int((time.time() - t0) * 1000)}


# ===== البحث في كتب التراث عبر مكتبة «قاف» (qaf.ai) =====
# أمر الشيخ وحيد (١٤ ديسمبر ٢٠٢٦): «نعمل أيقونة داخل التطبيق بحث في كتب التراث ونربطها بمكتبة قاف».
# المفتاح في ملف .env على هذا الجهاز وحده (QAF_API_KEY)، ولا يوضع في التطبيق. والنصوص تُعرض كما هي
# بكتابها ومؤلفها وجزئها وصفحتها، ولا يُكتب منها جواب، ولا تُخلط بمكتبة التطبيق.
QAF_KEY = os.environ.get('QAF_API_KEY', '').strip()
QAF_URL = 'https://api.qaf.ai/v1/search'
_qaf_cache: dict = {}  # حفظ نتائج الأسئلة المتكررة يوفّر حصة قاف (٢٥٠٠ بحث في الأسبوع)


class TurathIn(BaseModel):
    q: str = Field(min_length=2, max_length=300)
    limit: int = Field(default=8, ge=1, le=15)


def _plain(t: str) -> str:
    """إزالة وسوم HTML إن وُجدت، وتوحيد المسافات، مع إبقاء النص كما هو."""
    t = re.sub(r'<br\s*/?>|</p>', '\n', t or '')
    t = re.sub(r'<[^>]+>', '', t)
    return re.sub(r'[ \t]+', ' ', t).strip()


def qaf_result(x: dict) -> dict:
    b = x.get('book') or {}
    a = x.get('author') or {}
    return {
        'id': x.get('id') or '',
        'text': _plain(x.get('text') or ''),
        # عنوان قاف بالحروف اللاتينية (مثل Fatawa ... vol. 13, p. 204) لا يُعرض؛ فالكتاب والمؤلف والموضع بالعربية تحته
        'title': t if re.search('[\u0600-\u06FF]', t := _plain(x.get('title') or '')) else '',
        'book': b.get('titleArabic') or b.get('title') or '',
        'author': a.get('nameArabic') or a.get('name') or '',
        'pages': [{'vol': p.get('vol'), 'page': p.get('page')} for p in (x.get('pages') or []) if isinstance(p, dict)],
        'url': x.get('url') or '',
        'turathUrl': x.get('turathUrl') or '',
    }


@app.post('/turath')
def turath(inp: TurathIn):
    if not QAF_KEY:
        raise HTTPException(503, 'مفتاح مكتبة قاف لم يوضع على الخادم بعد')
    q = ' '.join(inp.q.split())
    key = (q, inp.limit)
    hit = _qaf_cache.get(key)
    if hit and time.time() - hit[0] < 7 * 86400:
        return hit[1]
    try:
        r = httpx.post(QAF_URL, headers={'Authorization': f'Bearer {QAF_KEY}', 'Content-Type': 'application/json'},
                       json={'query': q, 'limit': inp.limit}, timeout=30)
    except Exception as e:
        raise HTTPException(502, f'تعذّر الاتصال بمكتبة قاف: {e}')
    if r.status_code == 401:
        raise HTTPException(503, 'مفتاح مكتبة قاف غير صحيح')
    if r.status_code == 429:
        raise HTTPException(429, 'بلغ البحث في كتب التراث حدّه الآن، حاول بعد قليل')
    if r.status_code != 200:
        raise HTTPException(502, f'مكتبة قاف أجابت بالرمز {r.status_code}')
    out = {'results': [qaf_result(x) for x in (r.json().get('results') or []) if isinstance(x, dict)], 'source': 'qaf.ai'}
    if len(_qaf_cache) > 2000:
        _qaf_cache.clear()
    _qaf_cache[key] = (time.time(), out)
    return out
