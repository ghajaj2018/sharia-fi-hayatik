"""البحث في كتب التراث عبر مكتبة «قاف» (qaf.ai) بضوابط الشيخ وحيد بالي (١٥ ديسمبر ٢٠٢٦).

نص الضوابط في docs/constitutions/موافقة-الشيخ-وحيد-على-ربط-قاف.txt، وخلاصتها:
١. الجواب الأصلي من مكتبة التطبيق وحدها، ونصوص قاف قسم مستقل لا يُخلط به.
٢. ثلاثة إلى أربعة نصوص بالكتاب والمؤلف والجزء والصفحة ورابط المطبوع.
٣. قائمة بيضاء من كتب أهل السنة والجماعة (WHITELIST أدناه)، وتؤجَّل المسانيد.
٤. النص كما ورد في مصدره.
٥. تنبيه ثابت (NOTICE).
٦. مرحلة تجريبية مغلقة: الخدمة مغلقة للعامة حتى يُفتح المتغيّر TURATH_OPEN=1 بعد موافقة الشيخ على النماذج.

المفتاح في ملف .env على اللابتوب وحده (QAF_API_KEY).
"""
import os
import re
import threading
import time

import httpx

API = 'https://api.qaf.ai/v1'
NOTICE = ('هذه نصوصٌ تراثيةٌ إضافيةٌ للاستئناس والمراجعة العلمية من مكتبة قاف، وليست فتوى صادرة عن التطبيق، '
          'ولا تُغني عن مراجعة درجة الأحاديث والقول الراجح عند أهل العلم')
CLOSED = 'البحث في كتب التراث في مرحلة تجريبية للمراجعة العلمية، ويُفتح للجميع قريباً بإذن الله.'

# القائمة البيضاء (الضابط الثالث). كل عنصر: (المجموعة، القسم، النوع، أسماء البحث في فهرس قاف مفصولة بـ |،
# كلمة من اسم المؤلف للتحقق، [كلمة يجب أن تكون في اسم الكتاب]، [كلمة يجب ألّا تكون فيه])
# المجموعة «أ» كتب بعينها (حدّ قاف ٢٠ كتاباً في الطلب الواحد)، والمجموعة «ب» مؤلفون بكل كتبهم مع كتب العقيدة.
WHITELIST = [
    # ١. التفسير
    ('أ', 'التفسير', 'book', 'جامع البيان عن تأويل آي القرآن', 'الطبري'),
    ('أ', 'التفسير', 'book', 'تفسير القرآن العظيم ابن أبي حاتم', 'أبي حاتم'),
    ('أ', 'التفسير', 'book', 'معالم التنزيل', 'البغوي'),
    ('أ', 'التفسير', 'book', 'تفسير القرآن العظيم ابن كثير', 'كثير'),
    ('أ', 'التفسير', 'book', 'تيسير الكريم الرحمن في تفسير كلام المنان', 'السعدي'),
    # ٢. الحديث وشروحه (تؤجَّل المسانيد والكتب التي يكثر فيها الضعيف)
    ('أ', 'الحديث وشروحه', 'book', 'صحيح البخاري', 'البخاري'),
    ('أ', 'الحديث وشروحه', 'book', 'صحيح مسلم', 'مسلم'),
    ('أ', 'الحديث وشروحه', 'book', 'فتح الباري شرح صحيح البخاري|فتح الباري لابن حجر|فتح الباري', 'حجر', 'فتح الباري'),
    ('أ', 'الحديث وشروحه', 'book', 'المنهاج شرح صحيح مسلم بن الحجاج', 'النووي'),
    ('أ', 'الحديث وشروحه', 'book', 'عون المعبود شرح سنن أبي داود', 'آبادي'),
    ('أ', 'الحديث وشروحه', 'book', 'تحفة الأحوذي بشرح جامع الترمذي', 'المباركفوري'),
    ('أ', 'الحديث وشروحه', 'book', 'سبل السلام', 'الصنعاني'),
    ('أ', 'الحديث وشروحه', 'book', 'نيل الأوطار', 'الشوكاني'),
    # ٤. الفقه وأصوله (ومجموع الفتاوى داخل كتب ابن تيمية في المجموعة «ب»)
    ('أ', 'الفقه', 'book', 'بدائع الصنائع في ترتيب الشرائع', 'الكاساني'),
    ('أ', 'الفقه', 'book', 'بداية المجتهد ونهاية المقتصد', 'رشد'),
    ('أ', 'الفقه', 'book', 'التمهيد لما في الموطأ من المعاني والأسانيد|التمهيد لابن عبد البر|التمهيد', 'عبد البر', 'التمهيد', 'تجريد'),
    ('أ', 'الفقه', 'book', 'المجموع شرح المهذب', 'النووي'),
    ('أ', 'الفقه', 'book', 'المغني', 'قدامة'),
    ('أ', 'الفقه', 'book', 'الشرح الممتع على زاد المستقنع', 'عثيمين'),
    # ٥. الرقائق
    ('أ', 'الرقائق والآداب', 'book', 'الزهد والرقائق', 'المبارك'),
    # ٣. العقيدة، و٥. الرقائق (المؤلفون بكل كتبهم)
    ('ب', 'العقيدة', 'author', 'ابن تيمية', 'تيمية'),
    ('ب', 'العقيدة', 'author', 'ابن قيم الجوزية', 'القيم'),
    ('ب', 'العقيدة', 'author', 'البربهاري', 'البربهاري'),
    ('ب', 'العقيدة', 'author', 'اللالكائي', 'اللالكائي'),
    ('ب', 'الرقائق والآداب', 'author', 'ابن رجب الحنبلي', 'رجب'),
    # كتب الإمام أحمد وابن أبي عاصم في العقيدة والزهد بعينها، حتى لا تدخل كتب المسانيد
    ('ب', 'العقيدة', 'book', 'أصول السنة للإمام أحمد|أصول السنة|أصول السنة أحمد بن حنبل', 'حنبل', 'أصول السنة'),
    ('ب', 'العقيدة', 'book', 'الرد على الجهمية والزنادقة', 'حنبل'),
    ('ب', 'الرقائق والآداب', 'book', 'الزهد للإمام أحمد|الزهد لأحمد بن حنبل|الزهد', 'حنبل', 'الزهد'),
    ('ب', 'العقيدة', 'book', 'السنة لابن أبي عاصم', 'عاصم'),
]


def key() -> str:
    return os.environ.get('QAF_API_KEY', '').strip()


def is_open() -> bool:
    """الضابط السادس: مغلق للعامة حتى يأذن الشيخ (TURATH_OPEN=1 في ملف .env)."""
    return os.environ.get('TURATH_OPEN', '').strip() == '1'


def _n(s: str) -> str:
    """توحيد الكتابة العربية للمقارنة: بلا تشكيل، والألفات والتاء المربوطة والياء موحّدة."""
    s = re.sub('[ً-ْٰـ]', '', s or '')
    s = re.sub('[إأآٱ]', 'ا', s).replace('ة', 'ه').replace('ى', 'ي')
    return ' '.join(s.split())


def _plain(t: str) -> str:
    """إزالة وسوم HTML إن وُجدت، وتوحيد المسافات، مع إبقاء النص كما هو (الضابط الرابع)."""
    t = re.sub(r'<br\s*/?>|</p>', '\n', t or '')
    t = re.sub(r'<[^>]+>', '', t)
    return re.sub(r'[ \t]+', ' ', t).strip()


def _headers() -> dict:
    return {'Authorization': f'Bearer {key()}', 'Content-Type': 'application/json'}


# ===== تحويل القائمة البيضاء إلى أرقام قاف (مرة عند أول استعمال، ثم تُحفظ في الذاكرة) =====
_lock = threading.Lock()
_resolved: list | None = None


def pick(kind: str, hint: str, candidates: list, must: str = '', never: str = '') -> dict | None:
    """يختار من نتائج فهرس قاف ما يطابق اسم المؤلف المتوقَّع (واسم الكتاب إن حُدّد)، ولا يقبل التطابق الضعيف."""
    h, m, nv = _n(hint), _n(must), _n(never)
    for c in candidates:
        if not isinstance(c, dict) or c.get('type') != kind:
            continue
        who = _n(c.get('authorLabel') if kind == 'book' else c.get('label'))
        label = _n(c.get('label'))
        if m and m not in label:
            continue
        if nv and nv in label:
            continue
        if h in who and float(c.get('matchScore') or 0) >= 0.5:
            return c
    return None


def resolve(force: bool = False) -> list:
    global _resolved
    with _lock:
        if _resolved is not None and not force:
            return _resolved
        out = []
        for group, cat, kind, queries, hint, *rest in WHITELIST:
            must = rest[0] if rest else ''
            never = rest[1] if len(rest) > 1 else ''
            item = {'group': group, 'category': cat, 'type': kind, 'query': queries, 'hint': hint, 'id': None, 'label': None, 'author': None}
            for query in queries.split('|'):  # تُجرَّب الأسماء بالترتيب حتى يطابق أحدها
                try:
                    r = httpx.get(f'{API}/catalog/lookup', params={'type': kind, 'query': query, 'locale': 'ar'}, headers=_headers(), timeout=20)
                    if r.status_code == 200:
                        c = pick(kind, hint, r.json().get('candidates') or [], must, never)
                        if c:
                            item.update(id=c.get('id'), label=c.get('label'), author=c.get('authorLabel') or c.get('label'),
                                        score=c.get('matchScore'))
                    else:
                        item['error'] = r.status_code
                except Exception as e:  # الشبكة: يبقى العنصر بلا رقم، ويُعاد المحاولة لاحقاً
                    item['error'] = str(e)[:80]
                time.sleep(0.3)  # حدّ قاف ٦٠ طلباً في الدقيقة
                if item['id']:
                    break
            out.append(item)
        if any(i['id'] for i in out):
            _resolved = out
        return out


def groups(items: list) -> list[dict]:
    """طلبان إلى قاف: «أ» كتب بعينها، و«ب» مؤلفون أو كتب (OR)."""
    a = [i['id'] for i in items if i['group'] == 'أ' and i['type'] == 'book' and i['id']][:20]
    b_auth = [i['id'] for i in items if i['group'] == 'ب' and i['type'] == 'author' and i['id']][:20]
    b_book = [i['id'] for i in items if i['group'] == 'ب' and i['type'] == 'book' and i['id']][:20]
    out = []
    if a:
        out.append({'filters': {'bookIds': a}})
    f = {}
    if b_auth:
        f['authorIds'] = b_auth
    if b_book:
        f['bookIds'] = b_book
    if f:
        out.append({'filters': f, 'filterOperator': 'OR'})
    return out


def result(x: dict) -> dict:
    b = x.get('book') or {}
    a = x.get('author') or {}
    t = _plain(x.get('title') or '')
    return {
        'id': x.get('id') or '',
        'text': _plain(x.get('text') or ''),
        # العنوان اللاتيني لا يُعرض؛ فالكتاب والمؤلف والموضع بالعربية
        'title': t if re.search('[؀-ۿ]', t) else '',
        'book': b.get('titleArabic') or b.get('title') or '',
        'bookId': b.get('id') or '',
        'author': a.get('nameArabic') or a.get('name') or '',
        'authorId': a.get('id'),
        'pages': [{'vol': p.get('vol'), 'page': p.get('page')} for p in (x.get('pages') or []) if isinstance(p, dict)],
        'url': x.get('url') or '',
        'turathUrl': x.get('turathUrl') or '',
    }


def allowed(r: dict, items: list) -> bool:
    """تحقّق أخير: لا يُعرض نص إلا من كتاب أو مؤلف في القائمة البيضاء."""
    books = {i['id'] for i in items if i['type'] == 'book' and i['id']}
    authors = {i['id'] for i in items if i['type'] == 'author' and i['id']}
    return r['bookId'] in books or r['authorId'] in authors


class QafError(Exception):
    def __init__(self, status: int, message: str):
        super().__init__(message)
        self.status = status
        self.message = message


_cache: dict = {}  # الأسئلة المتكررة أسبوعاً، توفيراً لحصة قاف (٢٥٠٠ بحث في الأسبوع)


def search(q: str, limit: int) -> list[dict]:
    if not key():
        raise QafError(503, 'مفتاح مكتبة قاف لم يوضع على الخادم بعد')
    q = ' '.join(q.split())
    hit = _cache.get((q, limit))
    if hit and time.time() - hit[0] < 7 * 86400:
        return hit[1]
    items = resolve()
    reqs = groups(items)
    if not reqs:
        raise QafError(503, 'لم تُجهَّز قائمة كتب التراث المعتمدة بعد، حاول بعد قليل')
    lists: list[list] = [[] for _ in reqs]
    errs: list = []

    def one(i: int, body: dict):
        try:
            r = httpx.post(f'{API}/search', headers=_headers(), json={'query': q, 'limit': limit, 'locale': 'ar', **body}, timeout=30)
            if r.status_code == 200:
                lists[i] = [result(x) for x in (r.json().get('results') or []) if isinstance(x, dict)]
            elif r.status_code == 400:
                lists[i] = []  # no_matching_books
            else:
                errs.append(r.status_code)
        except Exception:
            errs.append(0)

    ts = [threading.Thread(target=one, args=(i, b)) for i, b in enumerate(reqs)]
    [t.start() for t in ts]
    [t.join() for t in ts]
    if errs and not any(lists):
        e = errs[0]
        if e == 401:
            raise QafError(503, 'مفتاح مكتبة قاف غير صحيح')
        if e == 429:
            raise QafError(429, 'بلغ البحث في كتب التراث حدّه الآن، حاول بعد قليل')
        raise QafError(502, 'تعذّر الاتصال بمكتبة قاف، حاول بعد قليل')
    # دمج النتائج بالتناوب بين المجموعتين، وحذف المكرر، والتحقق من القائمة البيضاء
    out, seen = [], set()
    for k in range(max(len(x) for x in lists)):
        for lst in lists:
            if k < len(lst):
                r = lst[k]
                sig = _n(re.sub('[^\u0621-\u064A ]', '', r['text']))[:80]  # النص نفسه من طبعتين مختلفتين يُعرض مرة
                if r['id'] not in seen and sig not in seen and r['text'] and allowed(r, items):
                    seen.update((r['id'], sig))
                    out.append(r)
    out = out[:limit]
    if len(_cache) > 2000:
        _cache.clear()
    _cache[(q, limit)] = (time.time(), out)
    return out
