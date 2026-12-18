# -*- coding: utf-8 -*-
"""توليد قائمة دول العالم ومدنه للتطبيق (أمر المالك ١٨ ديسمبر ٤:٥٤ م: «معالجة الموقع حسب الدول والمدن وجميع الأماكن كل حسب توقيته»).

المصدر: قاعدة GeoNames المفتوحة (مدن يزيد سكانها على ٥٠٠٠ نسمة)، ولكل مدينة منطقتها الزمنية العالمية (IANA)
فيُحسب توقيتها والتوقيت الصيفي في التطبيق تلقائياً. أسماء الدول بالعربية من قاعدة CLDR (مكتبة babel).
يعمل على خوادم GitHub (فيها إنترنت) عبر .github/workflows/places.yml، والناتج:
  assets/places/countries.tsv : رمز الدولة، الاسم العربي، الاسم الإنجليزي
  assets/places/cities.tsv    : الرقم، الاسم العربي (أو فارغ)، الإنجليزي، المنطقة، العرض، الطول، رمز الدولة، المنطقة الزمنية، السكان
"""
import io, os, re, sys, urllib.request, zipfile
from babel import Locale

OUT = sys.argv[1] if len(sys.argv) > 1 else 'assets/places'
os.makedirs(OUT, exist_ok=True)
BASE = 'https://download.geonames.org/export/dump/'


def get(name):
    req = urllib.request.Request(BASE + name, headers={'User-Agent': 'sharia-fi-hayatik places generator'})
    with urllib.request.urlopen(req, timeout=300) as r:
        return r.read()


ARABIC = re.compile(r'[\u0621-\u064A]')
# حروف فارسية/أردية: الاسم الذي فيها ليس عربياً
NON_AR = re.compile(r'[\u067E\u0686\u0698\u06AF\u06A9\u06CC\u06C0\u06D2\u0679\u0688\u0691\u06BA\u06BE\u06C3\u06D5\u0672-\u0678\u06C1]')
LATIN = re.compile(r'[A-Za-z]')


def arabic_name(alts):
    cands = []
    for t in alts.split(','):
        t = t.strip()
        if not t or not ARABIC.search(t) or NON_AR.search(t) or LATIN.search(t):
            continue
        cands.append(t)
    if not cands:
        return ''
    # المفضَّل: ما يبدأ بـ«ال» (الصيغة العربية لا الفارسية)، ثم ما فيه تاء مربوطة، ثم الأقصر (الاسم الشائع لا الوصف)
    return min(cands, key=lambda t: (not t.startswith('ال'), 'ة' not in t and t.endswith('ه'), len(t)))


def clean(s):
    return s.replace('\t', ' ').replace('\n', ' ').strip()


ar = Locale('ar').territories
en = Locale('en').territories

# المناطق الإدارية (المحافظة/الولاية) بالإنجليزية للتمييز بين المدن المتشابهة
admin1 = {}
for line in get('admin1CodesASCII.txt').decode('utf-8').splitlines():
    p = line.split('\t')
    if len(p) >= 2:
        admin1[p[0]] = p[1]

z = zipfile.ZipFile(io.BytesIO(get('cities5000.zip')))
rows = []
for line in z.read('cities5000.txt').decode('utf-8').splitlines():
    p = line.split('\t')
    if len(p) < 19:
        continue
    gid, name, asc, alts, lat, lng, fcl, fcode, cc = p[0], p[1], p[2], p[3], p[4], p[5], p[6], p[7], p[8]
    tz, pop = p[17], int(p[14] or 0)
    if not tz or not cc or fcl != 'P' or fcode in ('PPLX', 'PPLH', 'PPLQ', 'PPLW'):
        continue
    rows.append((cc, -pop, gid, clean(arabic_name(alts)), clean(name), clean(admin1.get(f'{cc}.{p[10]}', '')), float(lat), float(lng), tz, pop))
rows.sort()

used = sorted({r[0] for r in rows})
with open(os.path.join(OUT, 'countries.tsv'), 'w', encoding='utf-8') as f:
    for cc in used:
        f.write(f"{cc.lower()}\t{clean(ar.get(cc, en.get(cc, cc)))}\t{clean(en.get(cc, cc))}\n")
with open(os.path.join(OUT, 'cities.tsv'), 'w', encoding='utf-8') as f:
    for cc, _, gid, a, n, reg, lat, lng, tz, pop in rows:
        f.write(f"{gid}\t{a}\t{n}\t{reg}\t{lat:.4f}\t{lng:.4f}\t{cc.lower()}\t{tz}\t{pop}\n")
withar = sum(1 for r in rows if r[3])
print(f'countries={len(used)} cities={len(rows)} arabic_names={withar}')
