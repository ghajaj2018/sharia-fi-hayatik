"""يبني assets/smart/ayat.json للبحث الذكي: لكل مقطع من «التفسير الإيماني العملي» (assets/manar)
نصُّ الآيات وخلاصة التفسير ورسالة الآية والتطبيق، موحَّداً بلا تشكيل، ليُبحث فيه بالمعنى على الجهاز دون إنترنت.
يُشغَّل عند البناء في GitHub Actions، فيبقى مطابقاً لملفات التفسير."""
import json, re, glob, os
D = re.compile('[ؐ-ًؚ-ٰٟۖ-ۭـ]')
def norm(s):
    s = D.sub('', s or ''); s = re.sub('[أإآٱ]', 'ا', s).replace('ى', 'ي').replace('ة', 'ه'); s = re.sub('[ؤئ]', 'ء', s)
    s = re.sub('[^ء-ي ]', ' ', s)
    return re.sub(r'\s+', ' ', s).strip()
qt = {(r[0], r[1]): r[4] for r in json.load(open('assets/data/quran.json', encoding='utf-8'))}
rows = []
for f in sorted(glob.glob('assets/manar/*.json')):
    d = json.load(open(f, encoding='utf-8')); s = d.get('s')
    for u in d.get('u', []):
        if not isinstance(u, list) or len(u) < 5: continue
        t = ' '.join(qt.get((s, a), '') for a in range(u[0], u[1] + 1))
        rows.append([s, u[0], u[1], norm(t + ' ' + u[2] + ' ' + u[3] + ' ' + ' '.join(u[4]))])
os.makedirs('assets/smart', exist_ok=True)
json.dump(rows, open('assets/smart/ayat.json', 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
print('ayat.json', len(rows), 'مقطعاً،', os.path.getsize('assets/smart/ayat.json') // 1024, 'KB')
