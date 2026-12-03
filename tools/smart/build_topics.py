"""يبني assets/smart/topics.json للبحث الذكي من tools/smart/topics_src.py:
كل حديث يُؤخذ حرفياً من assets/data/six_books.json (الكتب الستة) بكتابه ورقمه ودرجته،
ولا يُقبل من غير الصحيحين إلا ما صحّحه أو حسّنه الألباني. وتُتحقق الآيات من وجودها في المصحف."""
import json, re, os, sys
here = os.path.dirname(__file__)
exec(open(os.path.join(here, 'topics_src.py'), encoding='utf-8').read())
D = re.compile('[ؐ-ًؚ-ٰٟۖ-ۭـ]')
def norm(s):
    s = D.sub('', s or ''); s = re.sub('[أإآٱ]', 'ا', s).replace('ى', 'ي').replace('ة', 'ه'); s = re.sub('[ؤئ]', 'ء', s)
    return re.sub(r'\s+', ' ', s).strip()
six = json.load(open('assets/data/six_books.json', encoding='utf-8'))
H = [(h[0], h[1], h[2], h[3], norm(h[2])) for h in six['h']]
BOOK = {'bukhari': 'صحيح البخاري', 'muslim': 'صحيح مسلم', 'abudawud': 'سنن أبي داود', 'tirmidhi': 'جامع الترمذي', 'nasai': 'سنن النسائي', 'ibnmajah': 'سنن ابن ماجه'}
ORD = {k: i for i, k in enumerate(BOOK)}
def albani(g):
    a = [x.split(':', 1)[1].strip() for x in g if x.startswith('Al-Albani')]
    return a[0] if a else ''
def ok(b, g):
    if b in ('bukhari', 'muslim'): return True
    a = albani(g).lower()
    return ('sahih' in a or 'hasan' in a) and not re.search('daif|da.if|munkar|mawdu|shadh', a)
def grade_ar(b, g):
    if b in ('bukhari', 'muslim'): return 'صحيح (متفق على صحة ما في الصحيحين)'
    a = albani(g)
    a = a.replace('Hasan Sahih', 'حسن صحيح').replace('Sahih', 'صحيح').replace('Hasan', 'حسن').replace('Lighairihi', 'لغيره').replace('Isnaad', 'الإسناد')
    return f'{a} (صحّحه الألباني)' if 'صحيح' in a else f'{a} (حسّنه الألباني)'
quran = {(r[0], r[1]) for r in json.load(open('assets/data/quran.json', encoding='utf-8'))}
out = []; bad = []
for (tid, title, trig, terms, ayat, had, adab, lessons) in T:
    hs = []
    for ph in had:
        p = norm(ph)
        c = sorted([h for h in H if p in h[4] and ok(h[0], h[3])], key=lambda h: (ORD[h[0]], len(h[2])))
        if not c: bad.append((tid, ph)); continue
        h = c[0]
        hs.append({'book': h[0], 'bookAr': BOOK[h[0]], 'n': h[1], 'text': h[2].strip(), 'grade': grade_ar(h[0], h[3])})
    ay = []
    for a in ayat:
        s, n = map(int, a.split(':'))
        if (s, n) not in quran: bad.append((tid, a)); continue
        ay.append([s, n])
    out.append({'id': tid, 'title': title, 'triggers': [norm(x) for x in trig], 'terms': [norm(x) for x in terms],
                'ayat': ay, 'hadith': hs, 'adab': adab, 'lessons': lessons})
if bad:
    print('لم يُعثر على:', bad); sys.exit(1)
json.dump({'v': 1, 'topics': out}, open('assets/smart/topics.json', 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
print('topics.json', len(out), 'موضوعاً،', sum(len(t['hadith']) for t in out), 'حديثاً،', os.path.getsize('assets/smart/topics.json') // 1024, 'KB')
