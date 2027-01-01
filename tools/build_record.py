#!/usr/bin/env python3
"""يبني «سجل التوثيق» docs/record.html مرتّباً بالتاريخ والإصدار.

أمر المالك (٢٥ ديسمبر ٢٠٢٦ ٩:٤١ م): «كان سجل التوثيق السابق افضل لانه يحتفظ بالاوامر حقي معك
لكنه غير مرتب ومنظم نعم اريد يكون ضمن ذلك الاصدارات والتواريخ».

المصادر:
- docs/owner-orders.md: أوامر المالك بنصّها وتاريخها ووقتها (لا يُغيَّر فيها شيء).
- docs/record-done.json: ما نُفّذ واختباره لكل إصدار (بالعربية والإنجليزية).
- docs/record-published.json: تاريخ نشر كل إصدار للناس.

بعد كل تحديث: أضف سطر «ما نُفّذ» إلى record-done.json، ثم شغّل:  python3 tools/build_record.py
"""
import html
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TR = str.maketrans('٠١٢٣٤٥٦٧٨٩', '0123456789')
TA = str.maketrans('0123456789', '٠١٢٣٤٥٦٧٨٩')
MON = {'نوفمبر': 11, 'ديسمبر': 12, 'يناير': 13, 'فبراير': 14, 'مارس': 15}
# الأشهر بعد ديسمبر ٢٠٢٦ تُرقَّم ١٣ فما بعد (يناير ٢٠٢٧ = ١٣) ليبقى الترتيب صحيحاً
MON_AR = {11: 'نوفمبر', 12: 'ديسمبر', 13: 'يناير', 14: 'فبراير', 15: 'مارس'}
MON_EN = {11: 'Nov', 12: 'Dec', 13: 'Jan', 14: 'Feb', 15: 'Mar'}


def nd(d):
    """تاريخ [شهر، يوم] من ملفات JSON: الشهر أقل من ١١ يعني سنة ٢٠٢٧"""
    return (d[0] + 12 if d[0] < 11 else d[0], d[1])


def yr_ar(m):
    return '٢٠٢٧' if m > 12 else '٢٠٢٦'


def yr_en(m):
    return '2027' if m > 12 else '2026'
# الإصدار الجاري اختباره (لم يُنشر بعد)
IN_TEST = set()
MERGED = {62: 63, 52: 53}


def ar(n):
    return str(n).translate(TA)


def parse_orders():
    s = (ROOT / 'docs/owner-orders.md').read_text()
    body = s[s.index('## سجل الأوامر بالتاريخ'):s.index('\n---\n## ملخّص التسليم')]
    cur = (11, 23)
    out = []
    for ln in body.split('\n')[1:]:
        t = ln.translate(TR)
        if ln.startswith('### '):
            m = re.search(r'(\d{1,2})\s*(نوفمبر|ديسمبر|يناير|فبراير|مارس)', t)
            if m:
                cur = (MON[m.group(2)], int(m.group(1)))
            out.append([cur, 'h', ln[4:].strip()])
        elif ln.startswith('- '):
            m = re.match(r'- \*\*(\d{1,2})\s*(نوفمبر|ديسمبر|يناير|فبراير|مارس)', t)
            if m:
                cur = (MON[m.group(2)], int(m.group(1)))
            out.append([cur, 'b', ln[2:].strip()])
        elif ln.strip() and out:
            out[-1][2] += '\n' + ln.strip()
    return out


def md(t):
    t = html.escape(t, quote=False)
    t = re.sub(r'\*\*(.+?)\*\*', r'<b>\1</b>', t)
    t = re.sub(r'`(.+?)`', r'<code>\1</code>', t)
    return t.replace('\n', '<br>')


def main():
    orders = parse_orders()
    done = json.loads((ROOT / 'docs/record-done.json').read_text())
    pub = {int(k): nd(v) for k, v in json.loads((ROOT / 'docs/record-published.json').read_text()).items()}
    days = sorted({o[0] for o in orders} | {nd(d['date']) for d in done})
    by_day_pub = {}
    for v, d in pub.items():
        by_day_pub.setdefault(d, []).append(v)
    versions = sorted(set(pub) | {d['version'] for d in done} | IN_TEST)

    def status_ar(v):
        if v in pub:
            return '<span class="pub">منشور للناس</span>'
        if v in IN_TEST:
            return f'<span class="test">قيد الاختبار — ينتظر «انشر {v}»</span>'
        if v in MERGED:
            return f'دُمج في الإصدار {ar(MERGED[v])}'
        return 'لم يُنشر منفرداً'

    def status_en(v):
        if v in pub:
            return '<span class="pub">Published</span>'
        if v in IN_TEST:
            return f'<span class="test">In testing — awaiting “publish {v}”</span>'
        if v in MERGED:
            return f'Merged into version {MERGED[v]}'
        return 'Not published separately'

    def first_day(v):
        if v in pub:
            return pub[v]
        ds = [nd(d['date']) for d in done if d['version'] == v]
        return min(ds) if ds else None

    o = ['''<!DOCTYPE html>
<html lang="ar" dir="rtl"><head><meta charset="utf-8"><title>سجل التوثيق — تطبيق الشريعة في حياتك</title>
<style>
body{font-family:"DejaVu Sans",sans-serif;margin:28px;color:#1b2a22;font-size:12.5px;line-height:1.75}
h1{color:#0E5A32;font-size:20px;margin:0 0 4px}h2{color:#0E5A32;font-size:16px;margin:24px 0 6px;border-bottom:2px solid #0E5A32}
h3{color:#fff;background:#0E5A32;font-size:13.5px;margin:20px 0 0;padding:6px 10px;border-radius:6px 6px 0 0;page-break-after:avoid}
h4{color:#0E5A32;font-size:12.5px;margin:8px 0 2px}
.day{border:1px solid #c9d8cc;border-top:0;padding:4px 12px 8px;border-radius:0 0 6px 6px}
p.note{color:#555;margin:0 0 12px}
table{width:100%;border-collapse:collapse;margin-bottom:8px}
th,td{border:1px solid #c9d8cc;padding:6px 8px;vertical-align:top;text-align:start}
th{background:#EEF6EF;color:#0E5A32}
ul{margin:2px 0 6px;padding-inline-start:18px}li{margin:2px 0}
.pub{color:#0E5A32;font-weight:bold}.test{color:#a15c00;font-weight:bold}
.vtag{background:#C9A84A;color:#1b2a22;border-radius:8px;padding:0 6px;font-weight:bold;white-space:nowrap}
.en{direction:ltr;text-align:left}
</style></head><body>
<h1>سجل التوثيق — «تطبيق الشريعة في حياتك»</h1>
<p class="note">مرتّب بالتاريخ والإصدار: فهرس الإصدارات أولاً، ثم كل يوم بعنوانه، وفيه أوامر المالك بنصّها ووقتها، ثم ما نُفّذ في كل إصدار واختباره.</p>
<h2>فهرس الإصدارات</h2>
<table><tr><th>الإصدار</th><th>التاريخ</th><th>الحالة</th></tr>
''']
    for v in versions:
        d = first_day(v)
        ds = f'{ar(d[1])} {MON_AR[d[0]]} {yr_ar(d[0])}' if d else '—'
        o.append(f'<tr><td>الإصدار {ar(v)}</td><td>{ds}</td><td>{status_ar(v)}</td></tr>\n')
    o.append('</table>\n<h2>الأوامر والتنفيذ يوماً بيوم</h2>\n')
    for day in days:
        vs = sorted(by_day_pub.get(day, []))
        vt = ('  — نُشر فيه: ' + '، '.join(f'الإصدار {ar(v)}' for v in vs)) if vs else ''
        o.append(f'<h3>{ar(day[1])} {MON_AR[day[0]]} {yr_ar(day[0])}{vt}</h3>\n<div class="day">\n')
        items = [x for x in orders if x[0] == day]
        if items:
            o.append('<h4>أوامر المالك (بنصّها)</h4>\n<ul>\n')
            for _, kind, text in items:
                o.append(f'<li>{"<b>" + md(text) + "</b>" if kind == "h" else md(text)}</li>\n')
            o.append('</ul>\n')
        rows = [d for d in done if nd(d['date']) == day]
        if rows:
            o.append('<h4>ما نُفّذ والاختبار</h4>\n<table><tr><th>الإصدار</th><th>ما نُفّذ والاختبار</th></tr>\n')
            for d in rows:
                o.append(f'<tr><td><span class="vtag">{ar(d["version"])}</span></td><td>{d["ar_done"]}</td></tr>\n')
            o.append('</table>\n')
        o.append('</div>\n')
    # الإنجليزية
    o.append('<h2 class="en">In English — version index</h2>\n<table class="en" dir="ltr"><tr><th>Version</th><th>Date</th><th>Status</th></tr>\n')
    for v in versions:
        d = first_day(v)
        ds = f'{d[1]} {MON_EN[d[0]]} {yr_en(d[0])}' if d else '—'
        o.append(f'<tr><td>Version {v}</td><td>{ds}</td><td>{status_en(v)}</td></tr>\n')
    o.append('</table>\n<h2 class="en">In English — what was done, by date and version</h2>\n')
    o.append('<p class="note en">The owner’s orders are recorded word for word in Arabic above; this part translates what was done.</p>\n')
    o.append('<table class="en" dir="ltr"><tr><th>Date</th><th>Version</th><th>Order</th><th>What was done and testing</th></tr>\n')
    for d in done:
        o.append(f'<tr><td>{d["date"][1]} {MON_EN[nd(d["date"])[0]]} {yr_en(nd(d["date"])[0])}</td><td>{d["version"]}</td><td>{d["en_order"]}</td><td>{d["en_done"]}</td></tr>\n')
    o.append('</table>\n</body></html>\n')
    (ROOT / 'docs/record.html').write_text(''.join(o))
    print('days', len(days), 'orders', len(orders), 'done', len(done))


if __name__ == '__main__':
    main()
