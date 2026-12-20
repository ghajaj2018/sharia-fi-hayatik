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
    return {'ok': True, 'docs': n, 'model': MODEL_NAME, 'provider': PROVIDER, 'public_url': publish.state['url'], 'published': publish.state['published'] == publish.state['url'] and bool(publish.state['url']), 'tunnel': publish.state['tunnel'], 'publish_error': publish.state['error'], 'qaf': bool(qaf.key()), 'turath_open': qaf.is_open()}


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
        # أمر الشيخ وحيد (فلترة الصلة): البحث بالمعنى وحده قد يجلب «إحياء» ويفوته «الحياء»،
        # فتُضاف النصوص التي فيها كلمة الموضوع نفسها (كلمةً لا حروفاً)، ثم تحكم عليها فلترة الصلة
        lex_ay, lex_h = lexical_rows(pg, inp.q)
    def merge(first, rest, n):
        seen, res = set(), []
        for d in first + rest:
            if d['id'] not in seen:
                seen.add(d['id'])
                res.append(view(d))
        return res[:n]
    res = {
        'q': inp.q,
        'topics': [t['title'] for t in tops],
        'ayat': merge(anchor_ay + lex_ay, out['ayah'], 8),
        'hadith': merge(anchor_h + lex_h, out['hadith'], 8),
        'chapters': merge([], out['chapter'], 3),
        'lessons': merge([], out['lesson'], 3),
    }
    relevance_filter(inp.q, res)
    res['ms'] = int((time.time() - t0) * 1000)
    return res


# ===== «فلترة الصلة بالموضوع» (أمر الشيخ وحيد ٢٠ ديسمبر ٢٠٢٦: منع النتائج غير المرتبطة والتشابه اللفظي) =====
# «العبرة باتحاد المعنى والموضوع، لا بمجرد اتحاد اللفظ أو تشابه الحروف أو الاشتقاق اللغوي».
# بعد الاسترجاع وقبل العرض: يصنّف النموذج كل نص: مباشر، أو مرتبط (مع وجه الصلة)، أو غير مرتبط فيُستبعد.
RELEVANCE_SYSTEM = (
    "أنت مُحكِّم صلة بين موضوع بحث شرعي ونصوص (آيات وأحاديث وأبواب ودروس).\n"
    "حلّل مقصد البحث: المعنى الشرعي المقصود لا الحروف. مثال: «الحياء» صفة الحياء وآدابها وفضلها، وليس «إحياء الأرض بعد موتها».\n"
    "لكل نص قرِّر: direct (يتحدث عن الموضوع صراحة)، أو related (له صلة دلالية واضحة: فضله أو حكمه أو آدابه أو التحذير من ضده) مع جملة قصيرة في وجه الصلة، "
    "أو none (لا صلة حقيقية، ولو اشترك في كلمة أو جذر).\n"
    "لا تقبل نصاً لمجرد تشابه لفظي أو اشتقاقي. لا تضحِّ بالدقة من أجل الكثرة.\n"
    "أجب بكائن JSON فقط: {\"<id>\": {\"r\": \"direct|related|none\", \"why\": \"...\"}, ...}")


def relevance_filter(q: str, res: dict) -> None:
    items = [d for k in ('ayat', 'hadith', 'chapters', 'lessons') for d in res[k]]
    if not items:
        return
    if PROVIDER != 'gemini':
        _lexical_filter(q, res)  # Ollama بطيء: يُكتفى بالفلترة بالكلمة
        return
    lines = [f"{d['id']} | {d.get('ref', '')} | {(d.get('title') or '')[:60]} | {(d.get('text') or '')[:350]}" for d in items]
    try:
        raw = generate(f"موضوع البحث: {q}\n\nالنصوص (المعرّف | المرجع | العنوان | النص):\n" + '\n'.join(lines),
                       system=RELEVANCE_SYSTEM, max_tokens=2048)
        m = re.search(r'\{[\s\S]*\}', raw)
        verdict = json.loads(m.group(0)) if m else {}
    except Exception as e:
        print('فلترة الصلة تعذّرت:', e, flush=True)
        verdict = {}
    if not verdict:
        _lexical_filter(q, res)
        return
    rank = {'direct': 0, 'related': 1}
    dropped = 0
    for k in ('ayat', 'hadith', 'chapters', 'lessons'):
        kept = []
        for d in res[k]:
            v = verdict.get(d['id']) or {}
            r = v.get('r', 'related')  # ما لم يُحكم عليه يبقى «مرتبطاً» ولا يُحذف خطأً
            if r == 'none':
                dropped += 1
                continue
            d['relevance'] = r
            if r == 'related' and v.get('why'):
                d['why'] = str(v['why'])[:200]
            kept.append(d)
        kept.sort(key=lambda d: rank.get(d.get('relevance'), 1))
        res[k] = kept
    res['filtered'] = dropped
    if not any(res[k] for k in ('ayat', 'hadith', 'chapters', 'lessons')):
        res['note'] = 'لم أجد نصوصاً متعلقة بهذا الموضوع تعلقاً حقيقياً.'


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
_LISTED = False


def _refresh_models():
    """أسماء نماذج Google تتغيّر وتُسحب القديمة (رمز ٤٠٤): نسأل Google عن النماذج المتاحة لهذا المفتاح فعلاً."""
    global GEMINI_FALLBACKS, _LISTED
    _LISTED = True
    try:
        r = httpx.get('https://generativelanguage.googleapis.com/v1beta/models?pageSize=200', timeout=20, headers={'x-goog-api-key': GEMINI_KEY})
        r.raise_for_status()
        names = [m['name'].split('/', 1)[1] for m in r.json().get('models', [])
                 if 'generateContent' in m.get('supportedGenerationMethods', []) and 'flash' in m['name']
                 and not re.search(r'image|tts|audio|live|vision|exp|preview|thinking', m['name'])]
        names.sort(key=lambda n: ('lite' in n, [-int(x) for x in re.findall(r'\d+', n)][:2] or [0]))
        if names:
            GEMINI_FALLBACKS = list(dict.fromkeys([GEMINI_MODEL] + names))[:6]
            print('نماذج Gemini المتاحة:', GEMINI_FALLBACKS, flush=True)
    except Exception as e:
        print('تعذّر جلب قائمة نماذج Gemini:', e, flush=True)


def generate(prompt: str, system: str = None, max_tokens: int = 4096) -> str:
    system = system or SYSTEM
    global MODEL_NAME
    if PROVIDER == 'gemini':
        # خوادم Google المجانية تردّ أحياناً 503 (ضغط) أو 429 (حدّ الطلبات): نعيد المحاولة ثم ننتقل لنموذج بديل
        if not _LISTED:
            _refresh_models()
        errs = []
        last = None
        for model in GEMINI_FALLBACKS:
            # النماذج «المفكِّرة» تصرف حدّ الكلمات في التفكير فيُقطع الجواب: نطفئ التفكير ونرفع الحد
            gen = {'temperature': 0.2, 'maxOutputTokens': max_tokens, 'thinkingConfig': {'thinkingBudget': 0}}
            for attempt in range(3):
                try:
                    r = httpx.post(f'https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent', timeout=90,
                                   headers={'x-goog-api-key': GEMINI_KEY, 'Content-Type': 'application/json'},
                                   json={'systemInstruction': {'parts': [{'text': system}]},
                                         'contents': [{'role': 'user', 'parts': [{'text': prompt}]}],
                                         'generationConfig': gen})
                    if r.status_code in (429, 500, 502, 503, 504):
                        last = f'{model}: {r.status_code}'
                        errs.append(last)
                        time.sleep(2 + 3 * attempt)
                        continue
                    if r.status_code == 400 and 'thinkingConfig' in gen:
                        gen = {'temperature': 0.2, 'maxOutputTokens': 8192}
                        continue
                    if r.status_code == 404:
                        last = f'{model}: 404'
                        errs.append(last)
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
        if any(e.endswith('429') for e in errs):
            raise RuntimeError('انتهى الحدّ المجاني لطلبات Gemini مؤقتاً (429)، أعد المحاولة بعد دقيقة: ' + '، '.join(dict.fromkeys(errs)))
        raise RuntimeError('خوادم Gemini مشغولة الآن، أعد المحاولة بعد قليل: ' + '، '.join(dict.fromkeys(errs or [str(last)])))
    r = httpx.post(f'{OLLAMA_URL}/api/chat', timeout=600, json={
        'model': MODEL_NAME, 'stream': False,
        'options': {'temperature': 0.2, 'num_predict': 700 if system == SYSTEM else 3000, 'num_ctx': 8192},
        'messages': [{'role': 'system', 'content': system}, {'role': 'user', 'content': prompt}],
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


# ===== «اسأل الموسوعة» من التطبيق (أمر المالك ١٦ ديسمبر ١١:٣٢ ص) =====
# كان يسأل دالة على Supabase غير منشورة (رمز ٤٠٤ في كل اختبار)، فصار يسأل هذا الخادم:
# بحث بالمعنى في مكتبة التطبيق ثم جواب مصوغ منها وحدها بأرقام مراجعه، بالشكل الذي يفهمه التطبيق.
class AskIn(BaseModel):
    question: str = Field(min_length=3, max_length=500)
    lang: str = 'ar'


@app.post('/ask')
def ask_app(inp: AskIn):
    found = search(SearchIn(q=inp.question))
    items = found['ayat'][:4] + found['hadith'][:4] + found['chapters'][:2] + found['lessons'][:2]
    if not items:
        return {'answered': False, 'answer': 'لم أجد في مكتبة التطبيق ما يكفي للجواب عن هذا.', 'sources': [], 'log_id': None}
    a = answer(AnswerIn(q=inp.question, ids=[d['id'] for d in items]))
    by_id = {d['id']: d for d in items}
    to_int = lambda x: int(str(x).translate(str.maketrans(AR, '0123456789')))
    sources = []
    for c in a.get('cited', []):
        d = by_id.get(c['id'])
        if not d:
            continue
        ref = f"ayah:{d['surah']}:{d['fromAyah']}" if d['kind'] == 'ayah' else None
        title = d['ref'] if d['kind'] != 'hadith' else f"{d['ref']} – {d.get('grade', '')}"
        sources.append({'n': to_int(c['n']), 'title': title, 'excerpt': (d.get('text') or '')[:300], 'ref': ref})
    return {'answered': bool(sources), 'answer': a['answer'], 'sources': sources, 'log_id': None}


# ===== البحث في كتب التراث عبر مكتبة «قاف» بضوابط الشيخ وحيد (التفاصيل في turath.py) =====
from fastapi import Header  # noqa: E402

from . import turath as qaf  # noqa: E402


class TurathIn(BaseModel):
    q: str = Field(min_length=2, max_length=300)
    limit: int = Field(default=4, ge=1, le=10)


def _pilot(x_turath_pilot: str | None) -> bool:
    """المرحلة التجريبية المغلقة: تُفتح للعامة بـ TURATH_OPEN=1، وللنماذج بالترويسة X-Turath-Pilot."""
    return qaf.is_open() or (x_turath_pilot or '') == '1'


@app.get('/turath/status')
def turath_status():
    return {'open': qaf.is_open(), 'key': bool(qaf.key()), 'notice': qaf.NOTICE}


@app.get('/turath/whitelist')
def turath_whitelist(x_turath_pilot: str | None = Header(default=None)):
    """للمراجعة: ما الذي طابق كل كتاب أو مؤلف من القائمة البيضاء في فهرس قاف."""
    if not qaf.key():
        raise HTTPException(503, 'مفتاح مكتبة قاف لم يوضع على الخادم بعد')
    return {'items': qaf.resolve(force=(x_turath_pilot or '') == 'refresh')}


@app.post('/turath')
def turath(inp: TurathIn, x_turath_pilot: str | None = Header(default=None)):
    if not _pilot(x_turath_pilot):
        raise HTTPException(423, qaf.CLOSED)
    try:
        return {'results': qaf.search(inp.q, inp.limit), 'source': 'qaf.ai', 'notice': qaf.NOTICE}
    except qaf.QafError as e:
        raise HTTPException(e.status, e.message)


# ===== الشرح الإيماني لحديث ليس في صحيح البخاري (أوامر الشيخ وحيد ٢٠ ديسمبر ٢٠٢٦، خامساً وسادساً) =====
# «إذا لم يكن في صحيح البخاري، فاشرحه بنفس المنهج والأسلوب المعتمد في الشرح الإيماني لصحيح البخاري»،
# والأقسام الستة بالترتيب. النموذج المحتذى: شرح الشيخ للحديث الأول من موسوعته (imani_model.txt) بنصه.
IMANI_KEYS = ['heart', 'words', 'meaning', 'rulings', 'apply', 'sermon']
IMANI_TITLES = ['رسالة الحديث إلى القلب', 'معاني الكلمات ودلالاتها الإيمانية', 'المعنى الإجمالي بأسلوب أدبي مؤثر',
                'الأحكام المستنبطة من الحديث', 'كيف تطبق هذا الحديث في حياتك العملية؟', 'موعظة تعينك على العمل بالحديث بحب']
try:
    IMANI_MODEL = open(os.path.join(os.path.dirname(__file__), 'imani_model.txt'), encoding='utf-8').read()
except Exception:
    IMANI_MODEL = ''
IMANI_SYSTEM = (
    "أنت تكتب شرحاً إيمانياً لحديث نبوي على منهج «موسوعة الشرح الإيماني لصحيح البخاري» للشيخ وحيد عبد السلام بالي وأسلوبها.\n"
    "الضوابط الواجبة (من أوامر الشيخ):\n"
    "- التزم بعقيدة أهل السنة والجماعة، واجعل الشرح علمياً مؤصلاً، إيمانياً مؤثراً، بعيداً عن التكلف والاستدلال غير الصحيح.\n"
    "- لا تختلق حديثاً ولا تخريجاً ولا قولاً لعالم، ولا تنسب إلى أحد ما لم يقله. لا تذكر آية إلا بنصها المعروف واسم سورتها، ولا حديثاً آخر إلا إن كنت متيقناً من نصه ومصدره، والأولى ألا تستشهد بغير الحديث المشروح.\n"
    "- افصل بين نص الحديث وشرحه، ولا تُعِد كتابة الحديث.\n"
    "- اكتب بالعربية الفصحى، بأسلوب الشيخ في النموذج: خطاب للقلب، وجمل مؤثرة، ومعانٍ عملية.\n"
    "- أجب بكائن JSON فقط، مفاتيحه بالترتيب: " + ', '.join(IMANI_KEYS) + "، وقيمة كل مفتاح نص القسم:\n"
    + '\n'.join(f'  {k}: {t}' for k, t in zip(IMANI_KEYS, IMANI_TITLES)) +
    "\n\nنموذج المنهج والأسلوب (شرح الشيخ للحديث الأول، للاحتذاء لا للنقل):\n" + IMANI_MODEL)


class ImaniIn(BaseModel):
    matn: str = Field(min_length=5, max_length=6000)
    source: str = Field(default='', max_length=200)


@app.post('/sharh_imani')
def sharh_imani(inp: ImaniIn):
    t0 = time.time()
    prompt = f"الحديث ({inp.source}):\n{inp.matn}\n\nاكتب الشرح الإيماني بأقسامه الستة بالترتيب، في كائن JSON فقط."
    try:
        raw = generate(prompt, system=IMANI_SYSTEM, max_tokens=8192)
    except Exception as e:
        raise HTTPException(503, f'نموذج الذكاء الاصطناعي غير متاح: {e}')
    m = re.search(r'\{[\s\S]*\}', raw)
    try:
        data = json.loads(m.group(0)) if m else {}
    except Exception:
        data = {}
    out = {k: re.sub(r'\*\*|^#+\s*', '', str(data.get(k, '')), flags=re.M).strip() for k in IMANI_KEYS}
    if not any(out.values()):
        raise HTTPException(502, 'لم يكتمل الشرح، أعد المحاولة')
    out.update({'model': MODEL_NAME, 'ms': int((time.time() - t0) * 1000),
                'note': 'شرح مكتوب على طريقة موسوعة الشرح الإيماني — يحتاج مراجعة الشيخ وحيد قبل اعتماده.'})
    return out


_Q_STOP = set(norm('ما ماذا كيف هل من في على عن الى إلى او أو و ثم فضل حكم معنى آداب اداب احاديث أحاديث آيات ايات حديث آية ايه هو هي اريد أريد اعرف أعرف').split())
_PRE = ('وال', 'فال', 'بال', 'كال', 'لل', 'ال', 'و', 'ف', 'ب', 'ل', 'ك')


def _stem(w: str) -> str:
    for p in _PRE:
        if w.startswith(p) and len(w) - len(p) >= 3:
            return w[len(p):]
    return w


def _lexical_filter(q: str, res: dict) -> None:
    """إن تعذّرت الفلترة بالمعنى: يُبقى ما فيه كلمة الموضوع نفسها (كلمةً لا حروفاً)، ويُصرَّح بذلك (أمر الشيخ: «إذا تعذر… فصرِّح بذلك»).
    للمواضيع القصيرة فقط (كلمة أو كلمتان)؛ أما وصف المشكلة فيبقى بالمعنى."""
    keys = [_stem(w) for w in norm(q).split() if w not in _Q_STOP]
    keys = [k for k in keys if len(k) >= 3]
    if not keys or len(keys) > 2:
        res['note'] = 'تعذّرت فلترة الصلة بالمعنى الآن، فالنتائج قد تضم نصوصاً بعيدة عن الموضوع.'
        return
    pat = re.compile(r'(?:^|\s)(?:' + '|'.join(map(re.escape, _PRE)) + r')?(?:' + '|'.join(map(re.escape, keys)) + r')\S{0,3}(?=\s|$)')
    dropped = 0
    for k in ('ayat', 'hadith', 'chapters', 'lessons'):
        kept = []
        for d in res[k]:
            hay = norm(' '.join(str(d.get(x) or '') for x in ('title', 'text', 'tafsir', 'message')))
            if pat.search(hay):
                kept.append(d)
            else:
                dropped += 1
        res[k] = kept
    res['filtered'] = dropped
    res['note'] = 'فُلترت النتائج بكلمة الموضوع لأن فلترة المعنى تعذّرت الآن.'



def lexical_rows(pg, q: str):
    """آيات وأحاديث مقبولة فيها كلمة الموضوع (لموضوع من كلمة أو كلمتين)، الأقصر أولاً."""
    keys = [k for k in (_stem(w) for w in norm(q).split() if w not in _Q_STOP) if len(k) >= 3]
    if not keys or len(keys) > 2:
        return [], []
    pat = r'(^|\s)(وال|فال|بال|كال|لل|ال|و|ف|ب|ل|ك)?(' + '|'.join(re.escape(k) for k in keys) + r')[^\s]{0,3}(\s|$)'
    clean = "translate(regexp_replace(body, '[\u064B-\u0652\u0670\u0640]', '', 'g'), 'أإآٱىةؤئ', 'اااايهءء')"
    try:
        ay = rows(pg, f"kind='ayah' AND {clean} ~ %s ORDER BY length(body) LIMIT 6", (pat,))
        hd = rows(pg, f"kind='hadith' AND (meta->>'accepted')::boolean AND {clean} ~ %s ORDER BY length(body) LIMIT 8", (pat,))
        return ay, hd
    except Exception as e:
        print('البحث بالكلمة تعذّر:', e, flush=True)
        return [], []
