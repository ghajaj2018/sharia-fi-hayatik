# عيّنة بأسلوب الملصقات المصوّرة (طلب المالك ٢ يناير ٢٠٢٧ ٣:٢٥ م: «اريد مثل هذا»): رسم متجهي ملوّن مرسوم بالكامل، بلا صور من الإنترنت.
# التشغيل: python3 tools/umrah_poster.py ← /tmp/umrah_poster.jpg
import pathlib, subprocess

ROOT = pathlib.Path(__file__).resolve().parent.parent
F = ROOT / 'assets/fonts'
DG, G, GOLD, CREAM, INK, SKIN = '#0d4f2e', '#1c7a45', '#c9962b', '#fbf5e6', '#1f2a24', '#d9a77c'
W, H = 1080, 1920


def kaaba(x, y, s=1.0):
    """الكعبة مجسّمة: واجهة وجانب وسطح، والحزام الذهبي والباب"""
    return f'''<g transform="translate({x},{y}) scale({s})">
<ellipse cx="0" cy="92" rx="150" ry="30" fill="#e9dcc0" opacity=".9"/>
<path d="M-90,-60 L20,-80 L20,90 L-90,80Z" fill="#121212"/>
<path d="M20,-80 L95,-55 L95,80 L20,90Z" fill="#262626"/>
<path d="M-90,-60 L20,-80 L95,-55 L-15,-38Z" fill="#3a3a3a"/>
<path d="M-90,-38 L20,-56 L20,-40 L-90,-23Z" fill="{GOLD}"/><path d="M20,-56 L95,-33 L95,-18 L20,-40Z" fill="#a87b22"/>
<path d="M-40,20 L-10,16 L-10,68 L-40,72Z" fill="{GOLD}"/>
<path d="M-86,-36 L16,-53" stroke="#f3d98a" stroke-width="2" stroke-dasharray="6 5"/></g>'''


def pilgrim(x, y, s=1.0, back=False, walk=False):
    """حاجّ بلباس الإحرام الأبيض (بلا ملامح)"""
    leg = '<path d="M-10,40 L-16,95 M10,40 L18,95" stroke="#c08f66" stroke-width="9" stroke-linecap="round"/>' if walk else \
          '<path d="M-9,40 L-10,95 M9,40 L10,95" stroke="#c08f66" stroke-width="9" stroke-linecap="round"/>'
    rida = '<path d="M-24,-40 Q0,-52 24,-40 L28,30 L-28,30Z" fill="#fff" stroke="#cfc8b8" stroke-width="2"/>'
    shoulder = '' if back else '<path d="M14,-44 Q30,-38 28,-10 L14,-8Z" fill="' + SKIN + '"/>'
    return f'''<g transform="translate({x},{y}) scale({s})">{leg}
<path d="M-26,10 L26,10 L30,60 L-30,60Z" fill="#f7f7f2" stroke="#cfc8b8" stroke-width="2"/>{rida}{shoulder}
<path d="M-22,-30 L-30,20 M22,-30 L30,20" stroke="{SKIN}" stroke-width="8" stroke-linecap="round"/>
<circle cx="0" cy="-64" r="19" fill="{SKIN}"/><path d="M-19,-68 Q0,-92 19,-68 Q10,-78 0,-79 Q-10,-78 -19,-68Z" fill="#3a2a1e"/></g>'''


def tile(x, y, w, h, inner, bg='#eaf3ea'):
    return (f'<clipPath id="c{x}{y}"><rect x="{x}" y="{y}" width="{w}" height="{h}" rx="26"/></clipPath>'
            f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="26" fill="{bg}"/><g clip-path="url(#c{x}{y})">{inner}</g>'
            f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="26" fill="none" stroke="{GOLD}" stroke-width="3"/>')


def scene(k, x, y, w, h):
    cx, cy = x + w / 2, y + h / 2
    sky = f'<rect x="{x}" y="{y}" width="{w}" height="{h * .55}" fill="url(#sky)"/><rect x="{x}" y="{y + h * .55}" width="{w}" height="{h * .45}" fill="#efe4cc"/>'
    if k == 1:
        mos = (f'<rect x="{cx - 120}" y="{cy - 20}" width="240" height="70" fill="#e7dcc3"/>'
               f'<path d="M{cx - 45},{cy - 20} a45,45 0 0 1 90,0z" fill="{G}"/>'
               f'<rect x="{cx + 95}" y="{cy - 95}" width="16" height="145" fill="#e7dcc3"/><path d="M{cx + 95},{cy - 95} l8,-22 l8,22z" fill="{G}"/>')
        return sky + f'<g opacity=".55">{mos}</g>' + pilgrim(cx - 10, cy + 20, 1.35)
    if k == 2:
        ring = ''.join(pilgrim(cx + 150 * __import__('math').cos(a / 10 * 6.283), cy + 30 + 46 * __import__('math').sin(a / 10 * 6.283), .42, back=True)
                       for a in range(10))
        return (f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#e9dcc0"/>'
                f'<ellipse cx="{cx}" cy="{cy + 40}" rx="170" ry="62" fill="none" stroke="#fff" stroke-width="3" stroke-dasharray="8 8"/>'
                + kaaba(cx, cy - 10, .8) + ring +
                f'<path d="M{cx + 120},{cy + 95} q-120,40 -240,0" fill="none" stroke="{G}" stroke-width="7" marker-end="url(#ar)"/>')
    if k == 3:
        return (sky + kaaba(cx - 80, cy - 20, .55) +
                f'<path d="M{cx + 50},{cy - 45} a32,32 0 0 1 64,0 v55 h-64z" fill="#f3d98a" stroke="{GOLD}" stroke-width="4" opacity=".95"/>'
                f'<rect x="{cx + 62}" y="{cy - 20}" width="40" height="30" rx="6" fill="{GOLD}"/>' + pilgrim(cx + 10, cy + 40, .9))
    if k == 4:
        return (sky + f'<path d="M{x},{y + h} L{x},{cy + 10} Q{x + 60},{cy - 60} {x + 130},{cy + 20} L{x + 130},{y + h}Z" fill="#b99b72"/>'
                f'<path d="M{x + w},{y + h} L{x + w},{cy + 10} Q{x + w - 60},{cy - 60} {x + w - 130},{cy + 20} L{x + w - 130},{y + h}Z" fill="#b99b72"/>'
                f'<rect x="{cx - 50}" y="{y}" width="12" height="{h}" fill="#19c15a" opacity=".6"/><rect x="{cx + 38}" y="{y}" width="12" height="{h}" fill="#19c15a" opacity=".6"/>'
                + pilgrim(cx - 60, cy + 40, .75, walk=True) + pilgrim(cx + 40, cy + 55, .75, walk=True) +
                f'<path d="M{x + 140},{cy + 110} L{x + w - 140},{cy + 110}" stroke="{G}" stroke-width="7" marker-end="url(#ar)" marker-start="url(#ar)"/>')
    if k == 5:
        return (f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#f1e9d6"/>'
                f'<g transform="translate({cx - 60},{cy + 10}) rotate(-20)"><circle cx="-30" cy="55" r="26" fill="none" stroke="{INK}" stroke-width="11"/>'
                f'<circle cx="32" cy="55" r="26" fill="none" stroke="{INK}" stroke-width="11"/>'
                f'<path d="M-15,35 L55,-95 M17,35 L-53,-95" stroke="#9aa3a8" stroke-width="15" stroke-linecap="round"/></g>'
                f'<g transform="translate({cx + 90},{cy})"><rect x="-14" y="-10" width="28" height="100" rx="12" fill="{G}"/>'
                f'<rect x="-40" y="-40" width="80" height="34" rx="8" fill="#9aa3a8"/></g>')
    return ''


STEPS = [
    (1, 'الإحرام', 'من الميقات: يغتسل ويلبس الإزار والرداء، وينوي ويقول: «لبيك عمرة»، ويلبّي', 'التلبية'),
    (2, 'الطواف', 'سبعة أشواط حول الكعبة، يبدأ من الحجر الأسود والكعبة عن يساره', '٧ أشواط'),
    (3, 'ركعتا الطواف', 'خلف مقام إبراهيم إن تيسّر، يقرأ «الكافرون» و«الإخلاص»', 'ركعتان'),
    (4, 'السعي', 'بين الصفا والمروة، يبدأ بالصفا وينتهي بالمروة، ويسرع الرجال بين العلمين', '٧ أشواط'),
    (5, 'الحلق أو التقصير', 'يحلق الرجل أو يقصّر، وتقصّر المرأة قدر أنملة، وبه تتم العمرة', 'تمت العمرة'),
]


def wrap(t, n):
    out, cur = [], ''
    for w in t.split():
        if len(cur) + len(w) + 1 > n and cur:
            out.append(cur); cur = w
        else:
            cur = (cur + ' ' + w).strip()
    return out + ([cur] if cur else [])


def card(n, t, d, tag, x, y, w=320, h=560):
    s = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="30" fill="#fff" stroke="#e3d6b6" stroke-width="3"/>',
         tile(x + 14, y + 14, w - 28, 250, scene(n, x + 14, y + 14, w - 28, 250)),
         f'<circle cx="{x + w / 2}" cy="{y + 268}" r="30" fill="{DG}" stroke="#fff" stroke-width="5"/>'
         f'<text x="{x + w / 2}" y="{y + 280}" font-family="C" font-size="32" text-anchor="middle" direction="rtl" fill="#fff">{"٠١٢٣٤٥٦٧٨٩"[n]}</text>',
         f'<text x="{x + w / 2}" y="{y + 345}" font-family="C" font-size="36" text-anchor="middle" direction="rtl" fill="{DG}">{t}</text>']
    for i, ln in enumerate(wrap(d, 26)):
        s.append(f'<text x="{x + w / 2}" y="{y + 395 + i * 38}" font-family="N" font-size="25" text-anchor="middle" direction="rtl" fill="{INK}">{ln}</text>')
    s.append(f'<rect x="{x + w / 2 - 80}" y="{y + h - 62}" width="160" height="42" rx="21" fill="{DG}"/>'
             f'<text x="{x + w / 2}" y="{y + h - 32}" font-family="C" font-size="22" text-anchor="middle" direction="rtl" fill="#fff">{tag}</text>')
    return ''.join(s)


def header():
    arches = ''.join(f'<path d="M{60 + i * 120},420 v-70 a50,50 0 0 1 100,0 v70" fill="#f3ead4" stroke="#d8c7a0" stroke-width="3"/>' for i in range(9))
    mins = ''.join(f'<rect x="{x}" y="150" width="26" height="270" fill="#efe4cc"/><path d="M{x - 4},150 l17,-50 l17,50z" fill="{GOLD}"/>'
                   f'<rect x="{x - 6}" y="230" width="38" height="10" fill="#d8c7a0"/>' for x in (120, 930))
    crowd = ''.join(f'<circle cx="{40 + (i * 37) % 1000}" cy="{455 + (i * 13) % 40}" r="7" fill="#fff" stroke="#d6cfbf"/>' for i in range(60))
    return (f'<rect width="{W}" height="520" fill="url(#sky)"/>{mins}{arches}'
            f'<rect y="420" width="{W}" height="100" fill="#ece3cf"/>{crowd}' + kaaba(540, 380, 1.25) +
            f'<rect y="505" width="{W}" height="15" fill="{GOLD}"/>')


def poster():
    s = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">',
         f'''<defs><linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#bfe0f2"/><stop offset="1" stop-color="#f4efe2"/></linearGradient>
<marker id="ar" viewBox="0 0 10 10" refX="6" refY="5" markerWidth="4" markerHeight="4" orient="auto-start-reverse"><path d="M0,0 L10,5 L0,10z" fill="{G}"/></marker></defs>''',
         f'<rect width="{W}" height="{H}" fill="{CREAM}"/>', header(),
         f'<rect x="200" y="540" width="680" height="120" rx="30" fill="{DG}"/>'
         f'<text x="540" y="618" font-family="C" font-size="64" text-anchor="middle" direction="rtl" fill="#fff">مناسك العمرة</text>',
         f'<text x="540" y="712" font-family="C" font-size="38" text-anchor="middle" direction="rtl" fill="{GOLD}">خطوة بخطوة</text>']
    xs3 = [W - 30 - 320 - i * 345 for i in range(3)]
    for i in range(3):
        s.append(card(*STEPS[i], xs3[i], 750))
    # أسهم الترتيب بين البطاقات
    s.append(f'<text x="540" y="1340" font-family="N" font-size="1" fill="none">.</text>')
    for i in range(2):
        s.append(card(*STEPS[3 + i], W - 30 - 320 - 172 - i * 345, 1330))
    s.append(f'<rect y="{H - 0}" width="{W}" height="0"/>')
    s.append('</svg>')
    return ''.join(s)


if __name__ == '__main__':
    t = pathlib.Path('/tmp/up'); t.mkdir(exist_ok=True)
    (t / 'p.html').write_text(f'''<html><head><meta charset="utf-8"><style>@font-face{{font-family:C;src:url(file://{F}/Cairo-Black.ttf)}}
@font-face{{font-family:N;src:url(file://{F}/NotoNaskhArabic-Bold.ttf)}}body{{margin:0}}</style></head><body>{poster().replace(f'height="{H}" viewBox="0 0 {W} {H}"', f'height="1920" viewBox="0 0 {W} 1920"').replace(f'<rect width="{W}" height="{H}" fill="{CREAM}"/>', f'<rect width="{W}" height="1920" fill="{CREAM}"/>')}</body></html>''', encoding='utf-8')
    subprocess.run(['google-chrome', '--headless=new', '--no-sandbox', '--disable-gpu', '--hide-scrollbars', f'--window-size={W},1920',
                    f'--screenshot={t}/p.png', f'file://{t}/p.html'], capture_output=True)
    from PIL import Image
    Image.open(t / 'p.png').convert('RGB').save('/tmp/umrah_poster.jpg', quality=88)
