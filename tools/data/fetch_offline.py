"""يجهّز بيانات العمل دون إنترنت (يعمل في GitHub Actions لأن فيه إنترنت):
1) نص المصحف كاملاً (quran-uthmani من Al-Quran Cloud، أصله مشروع تنزيل) مع رقم الصفحة والجزء لكل آية.
2) متون الكتب الستة من قاعدة التطبيق (إن سمحت القراءة العامة)."""
import json, urllib.request, gzip, os, sys, re

def get(url, headers=None):
    req = urllib.request.Request(url, headers=headers or {'User-Agent': 'sharia-fi-hayatik'})
    with urllib.request.urlopen(req, timeout=120) as r:
        return r.read(), dict(r.headers)

os.makedirs('assets/data', exist_ok=True)
# 1) المصحف
body, _ = get('https://api.alquran.cloud/v1/quran/quran-uthmani')
data = json.loads(body)['data']['surahs']
BASM = 4
def strip(s, a, t):
    if s in (1, 9) or a != 1: return t
    w = t.split()
    return ' '.join(w[BASM:]) if len(w) > BASM and re.sub('[^بسم]', '', w[0]).startswith('بسم') else t
rows = [[s['number'], a['numberInSurah'], a['page'], a['juz'], strip(s['number'], a['numberInSurah'], a['text'])] for s in data for a in s['ayahs']]
assert len(rows) == 6236, len(rows)
assert max(r[2] for r in rows) == 604
json.dump(rows, open('assets/data/quran.json', 'w'), ensure_ascii=False, separators=(',', ':'))
print('quran.json', len(rows), os.path.getsize('assets/data/quran.json'))

# 2) الكتب الستة: عبر دالة البحث العامة (القراءة المباشرة للجدول غير مسموحة)
URL = 'https://ieklboewdmjdaimrjzrt.supabase.co/rest/v1/rpc/search_hadith'
K = 'sb_publishable_QxXNujSVrX1GZYJHaHmMag_rag_yu85'
H = {'apikey': K, 'Accept-Profile': 'rushd', 'Content-Profile': 'rushd', 'Content-Type': 'application/json', 'User-Agent': 'x'}
def rpc(q, book, lim):
    req = urllib.request.Request(URL, data=json.dumps({'q': q, 'p_book': book, 'lim': lim}).encode(), headers=H, method='POST')
    with urllib.request.urlopen(req, timeout=300) as r:
        return json.loads(r.read())
books = ['bukhari', 'muslim', 'abudawud', 'tirmidhi', 'nasai', 'ibnmajah']
allh = {}
for b in books:
    for q in ('', ' ', 'ا'):
        try:
            res = rpc(q, b, 20000)
        except Exception as e:
            print(b, repr(q), 'X', e); continue
        print(b, repr(q), len(res))
        for x in res: allh[(x['book'], str(x['number']))] = x
        if len(res) > 500: break
print('hadiths total', len(allh))
if len(allh) > 30000:
    out = [[x['book'], str(x['number']), x['matn'], x.get('grades') or []] for x in allh.values()]
    json.dump({'books': {b: next((x['book_ar'] for x in allh.values() if x['book'] == b), b) for b in books}, 'h': out},
              open('assets/data/six_books.json', 'w'), ensure_ascii=False, separators=(',', ':'))
    print('six_books.json', os.path.getsize('assets/data/six_books.json'))
