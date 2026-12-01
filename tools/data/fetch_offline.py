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
rows = [[s['number'], a['numberInSurah'], a['page'], a['juz'], strip(s['number'], a['numberInSurah'], a['text'].replace('\ufeff', '').strip())] for s in data for a in s['ayahs']]
assert len(rows) == 6236, len(rows)
assert max(r[2] for r in rows) == 604
json.dump(rows, open('assets/data/quran.json', 'w'), ensure_ascii=False, separators=(',', ':'))
print('quran.json', len(rows), os.path.getsize('assets/data/quran.json'))

# 2) الكتب الستة: متون عربية من مشروع hadith-api المفتوح (fawazahmed0) لأن قاعدة التطبيق لا تسمح بالتنزيل الكامل
if not os.path.exists('assets/data/quran.json') or '--hadith' in sys.argv or True:
    names = {'bukhari': 'صحيح البخاري', 'muslim': 'صحيح مسلم', 'abudawud': 'سنن أبي داود', 'tirmidhi': 'جامع الترمذي', 'nasai': 'سنن النسائي', 'ibnmajah': 'سنن ابن ماجه'}
    out = []
    for b in names:
        body, _ = get(f'https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions/ara-{b}.min.json')
        d = json.loads(body)
        hs = d['hadiths']
        n0 = len(out)
        for h in hs:
            t = (h.get('text') or '').strip()
            if not t: continue
            g = [f"{x.get('name','')}: {x.get('grade','')}" for x in (h.get('grades') or [])]
            num = h.get('hadithnumber')
            num = int(num) if isinstance(num, (int, float)) and float(num).is_integer() else num
            out.append([b, str(num), t, g])
        print(b, len(out) - n0, 'sample:', out[n0][2][:80], out[n0][3][:2])
    json.dump({'books': names, 'h': out}, open('assets/data/six_books.json', 'w'), ensure_ascii=False, separators=(',', ':'))
    print('six_books.json', len(out), os.path.getsize('assets/data/six_books.json'))
