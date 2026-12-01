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

# 2) الكتب الستة
URL = 'https://ieklboewdmjdaimrjzrt.supabase.co/rest/v1'
K = 'sb_publishable_QxXNujSVrX1GZYJHaHmMag_rag_yu85'
H = {'apikey': K, 'Accept-Profile': 'rushd', 'Content-Profile': 'rushd', 'User-Agent': 'x'}
try:
    tables = json.loads(get(URL + '/', H)[0])
    print('paths:', [p for p in tables.get('paths', {}) if 'hadith' in p or 'book' in p][:20])
except Exception as e:
    print('openapi:', e)
for t in ('hadiths', 'six_hadiths', 'hadith'):
    try:
        b, h = get(f'{URL}/{t}?select=*&limit=2', H)
        print(t, b[:600].decode())
    except Exception as e:
        print(t, 'X', e)
