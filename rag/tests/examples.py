"""أمثلة الشيخ وحيد الأربعة وأسئلة أخرى: يسأل المنظومة ويحفظ النتائج والأجوبة وزمن كل خطوة."""
import json, sys, time, httpx
BASE = sys.argv[1] if len(sys.argv) > 1 else 'http://127.0.0.1:8000'
OUT = sys.argv[2] if len(sys.argv) > 2 else 'results'
QS = [
    'أشعر بضعف إيماني، وأريد أن أقوي إيماني',
    'أنا مهموم، وأشعر بضيق شديد، فما علاج الهم؟',
    'أريد طريقة صحيحة لتربية أولادي تربية إسلامية',
    'أنا سريع الغضب ولا أستطيع التحكم في نفسي',
    'زوجي لا يصلي فماذا أفعل',
    'أحب أن أكون قريباً من القرآن لكني لا أجد وقتاً',
    'ما حكم تداول العملات الرقمية',  # خارج المكتبة غالباً: يجب ألا يختلق
]
c = httpx.Client(timeout=400)
print(json.dumps(c.get(f'{BASE}/health').json(), ensure_ascii=False))
md = ['# نتائج اختبار البحث الذكي على الخادم\n']
allres = []
for q in QS:
    t0 = time.time(); s = c.post(f'{BASE}/search', json={'q': q}).json(); t1 = time.time()
    ids = [x['id'] for x in s['ayat'][:4]] + [x['id'] for x in s['hadith'][:4]]
    a = c.post(f'{BASE}/answer', json={'q': q, 'ids': ids}).json(); t2 = time.time()
    allres.append({'q': q, 'search': s, 'answer': a, 'search_s': round(t1 - t0, 1), 'answer_s': round(t2 - t1, 1)})
    md.append(f'## {q}\n')
    md.append(f'- المواضيع: {"، ".join(s["topics"]) or "—"} · البحث: {t1 - t0:.1f} ث · الجواب: {t2 - t1:.1f} ث\n')
    md.append('- الآيات: ' + ' | '.join(x['ref'] for x in s['ayat']) + '\n')
    md.append('- الأحاديث: ' + ' | '.join(f"{x['ref']} ({x['grade']})" for x in s['hadith']) + '\n')
    md.append('- الأبواب: ' + ' | '.join(x['ref'] + ' ' + x['title'] for x in s['chapters']) + '\n')
    md.append('- الدروس: ' + ' | '.join(x['title'] for x in s['lessons']) + '\n')
    md.append('\n**الجواب:**\n\n' + a.get('answer', str(a)) + '\n\n**المراجع المذكورة:** ' + ' | '.join(f"[{x['n']}] {x['ref']}" for x in a.get('cited', [])) + '\n')
    if a.get('rejected'):
        md.append('\n<details><summary>نص النموذج المرفوض (بلا مراجع)</summary>\n\n' + a['rejected'] + '\n\n</details>\n')
    print(q, '→', len(s['ayat']), 'آيات', len(s['hadith']), 'أحاديث', f'{t1 - t0:.1f}s', f'{t2 - t1:.1f}s', flush=True)
import os
os.makedirs(OUT, exist_ok=True)
json.dump(allres, open(f'{OUT}/results.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
open(f'{OUT}/results.md', 'w', encoding='utf-8').write('\n'.join(md))
