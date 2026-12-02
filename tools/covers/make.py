"""أغلفة كتب مكتبة الشيخ وحيد بأسلوب الأغلفة التي أرسلها المالك: إطار زخرفي ذهبي، ولوحة قوسية بلون الرق،
العنوان بخط عربي عريض، ثم «تأليف» واسم المؤلف، ومشهد غروب في الأسفل برسمة تناسب موضوع الكتاب."""
import base64, json, sys
from playwright.sync_api import sync_playwright

F = '/home/claude/rushd/fonts/'
cairo = base64.b64encode(open(F + 'Cairo-ar.woff2', 'rb').read()).decode()
kufi = base64.b64encode(open(F + 'ReemKufi-Bold.woff2', 'rb').read()).decode()

PAL = {  # الإطار الخارجي، ولون السطر الأول، ولون العنوان الرئيس
    'green': ('#0b4a2a', '#0b4a2a', '#8e1b1b'),
    'red': ('#7d1214', '#8e1b1b', '#8e1b1b'),
    'navy': ('#10345c', '#10345c', '#8e1b1b'),
    'teal': ('#0c4f55', '#0c4f55', '#8e1b1b'),
    'brown': ('#5a3311', '#0b4a2a', '#8e1b1b'),
}

G = '#d9a923'  # ذهبي


def corner():
    # زخرفة ركن: نجمة ثمانية وأغصان ملتفة
    return f'''<svg viewBox="0 0 80 80" width="78" height="78"><g fill="none" stroke="{G}" stroke-width="2.4" stroke-linecap="round">
<path d="M6 6 C40 6 60 14 74 30"/><path d="M6 6 C6 40 14 60 30 74"/>
<path d="M18 18 C34 14 44 22 46 34 C40 30 32 30 28 36 C24 30 22 24 18 18Z" fill="{G}" fill-opacity=".35"/>
<path d="M24 46 C14 40 12 30 18 24"/><path d="M46 24 C40 14 30 12 24 18"/>
<circle cx="52" cy="14" r="3" fill="{G}"/><circle cx="14" cy="52" r="3" fill="{G}"/></g>
<g transform="translate(16 16)" fill="{G}"><polygon points="0,-9 2.6,-2.6 9,0 2.6,2.6 0,9 -2.6,2.6 -9,0 -2.6,-2.6"/></g></svg>'''


def side():
    return f'''<svg viewBox="0 0 20 70" width="18" height="64"><g fill="{G}"><polygon points="10,0 14,10 10,20 6,10"/>
<polygon points="10,25 16,35 10,45 4,35" fill-opacity=".85"/><polygon points="10,50 14,60 10,70 6,60"/></g></svg>'''


def divider():
    return f'''<svg viewBox="0 0 300 24" width="270" height="22"><g stroke="{G}" stroke-width="2"><line x1="0" y1="12" x2="118" y2="12"/>
<line x1="182" y1="12" x2="300" y2="12"/></g><g fill="{G}"><polygon points="150,1 161,12 150,23 139,12"/>
<circle cx="130" cy="12" r="3.5"/><circle cx="170" cy="12" r="3.5"/></g></svg>'''


# ===== رسوم المشاهد (سلويت فوق غروب) =====
def mosque(x=150, s=1.0, c='#3a2410'):
    return f'''<g transform="translate({x} 0) scale({s})" fill="{c}">
<rect x="-70" y="-28" width="140" height="28"/><ellipse cx="0" cy="-30" rx="34" ry="30"/><rect x="-36" y="-32" width="72" height="6"/>
<rect x="-2" y="-74" width="4" height="16"/><circle cx="0" cy="-77" r="3"/>
<ellipse cx="-50" cy="-30" rx="12" ry="11"/><ellipse cx="50" cy="-30" rx="12" ry="11"/>
<rect x="-86" y="-88" width="9" height="88"/><polygon points="-86,-88 -81.5,-102 -77,-88"/>
<rect x="77" y="-88" width="9" height="88"/><polygon points="77,-88 81.5,-102 86,-88"/></g>'''


def books(x=0, c1='#1d5a36', c2='#7a1a1a'):
    return f'''<g transform="translate({x} 0)"><rect x="-58" y="-22" width="116" height="22" rx="3" fill="{c2}"/>
<rect x="-52" y="-42" width="104" height="20" rx="3" fill="{c1}"/><rect x="-46" y="-40" width="92" height="3" fill="{G}"/>
<rect x="-52" y="-20" width="104" height="3" fill="{G}" opacity=".8"/><rect x="-58" y="-6" width="116" height="2" fill="#f4e6c4" opacity=".5"/></g>'''


def lantern(x=0, s=1.0):
    return f'''<g transform="translate({x} 0) scale({s})"><circle cx="0" cy="-74" r="5" fill="none" stroke="#6b4a12" stroke-width="2.5"/>
<polygon points="-14,-66 14,-66 18,-58 -18,-58" fill="#6b4a12"/><rect x="-16" y="-58" width="32" height="44" fill="#ffcf5a"/>
<rect x="-16" y="-58" width="32" height="44" fill="none" stroke="#6b4a12" stroke-width="3"/>
<line x1="0" y1="-58" x2="0" y2="-14" stroke="#6b4a12" stroke-width="2"/><ellipse cx="0" cy="-34" rx="6" ry="10" fill="#fff6cf"/>
<polygon points="-18,-14 18,-14 12,-4 -12,-4" fill="#6b4a12"/><rect x="-8" y="-4" width="16" height="4" fill="#6b4a12"/></g>'''


def quill(x=0):
    return f'''<g transform="translate({x} 0)"><rect x="-12" y="-20" width="24" height="20" rx="4" fill="#2b2b2b"/>
<path d="M4 -18 C30 -60 52 -86 70 -96 C60 -70 40 -44 6 -16Z" fill="#f2e2b8" stroke="#b8953d" stroke-width="1.5"/>
<line x1="6" y1="-16" x2="62" y2="-88" stroke="#b8953d" stroke-width="1.5"/></g>'''


def scales(x=0):
    return f'''<g transform="translate({x} 0)" stroke="#5a3a0e" stroke-width="3" fill="none"><line x1="0" y1="-86" x2="0" y2="-6"/>
<line x1="-44" y1="-74" x2="44" y2="-74"/><polygon points="-14,0 14,0 8,-8 -8,-8" fill="#5a3a0e"/>
<line x1="-44" y1="-74" x2="-58" y2="-40"/><line x1="-44" y1="-74" x2="-30" y2="-40"/><path d="M-62 -40 Q-44 -26 -26 -40Z" fill="{G}"/>
<line x1="44" y1="-74" x2="30" y2="-40"/><line x1="44" y1="-74" x2="58" y2="-40"/><path d="M26 -40 Q44 -26 62 -40Z" fill="{G}"/>
<circle cx="0" cy="-88" r="5" fill="{G}"/></g>'''


def tree(x=0, s=1.0):
    return f'''<g transform="translate({x} 0) scale({s})"><path d="M-6 0 L-4 -40 L4 -40 L6 0Z" fill="#4a2e12"/>
<circle cx="0" cy="-58" r="26" fill="#2f6b2a"/><circle cx="-22" cy="-46" r="17" fill="#3a7d31"/><circle cx="22" cy="-46" r="17" fill="#3a7d31"/>
<circle cx="0" cy="-78" r="16" fill="#46913a"/></g>'''


def moon(x=0, y=-80):
    return f'''<g transform="translate({x} {y})"><circle r="20" fill="#fff1c4"/><circle cx="9" cy="-6" r="18" fill="#26346a"/></g>'''


def stand(x=0):
    # رحل القرآن ومصحف مفتوح
    return f'''<g transform="translate({x} 0)"><path d="M-46 0 L0 -34 L46 0 L36 0 L0 -26 L-36 0Z" fill="#6b3f14"/>
<path d="M-50 -30 Q-25 -44 0 -32 Q25 -44 50 -30 L46 -18 Q24 -30 0 -20 Q-24 -30 -46 -18Z" fill="#f4e6c4" stroke="#1d5a36" stroke-width="3"/>
<line x1="0" y1="-32" x2="0" y2="-20" stroke="#1d5a36" stroke-width="2"/></g>'''


def hourglass(x=0):
    return f'''<g transform="translate({x} 0)"><rect x="-26" y="-86" width="52" height="7" rx="2" fill="#5a3a0e"/><rect x="-26" y="-7" width="52" height="7" rx="2" fill="#5a3a0e"/>
<path d="M-20 -79 L20 -79 L3 -44 L20 -7 L-20 -7 L-3 -44Z" fill="#fff5d6" stroke="#5a3a0e" stroke-width="2.5"/>
<path d="M-12 -70 L12 -70 L2 -50 L-2 -50Z" fill="{G}"/><path d="M-14 -9 L14 -9 L2 -26 L-2 -26Z" fill="{G}"/></g>'''


def path_road():
    return '<path d="M150 0 C140 -14 175 -22 160 -34 C150 -42 168 -48 160 -56" stroke="#d8c08a" stroke-width="18" fill="none" opacity=".9"/>'


def family(x=0):
    def p(dx, h, c):
        return f'<circle cx="{dx}" cy="{-h-9}" r="8" fill="{c}"/><path d="M{dx-10} 0 L{dx-8} {-h} L{dx+8} {-h} L{dx+10} 0Z" fill="{c}"/>'
    return f'<g transform="translate({x} 0)">{p(-24,52,"#2b3a55")}{p(0,30,"#2f6b2a")}{p(22,46,"#6b2a2a")}</g>'


def cups(x=0):
    return f'''<g transform="translate({x} 0)"><path d="M-30 -60 Q-30 -40 -10 -36 L-10 -6 L-22 0 L22 0 L10 -6 L10 -36 Q30 -40 30 -60Z" fill="#b8892a"/>
<ellipse cx="0" cy="-60" rx="30" ry="6" fill="#e9c46a"/><circle cx="-52" cy="-14" r="13" fill="#b5281f"/><circle cx="-38" cy="-10" r="11" fill="#e07a1f"/>
<circle cx="50" cy="-12" r="12" fill="#6c8f2a"/><path d="M50 -24 l4 -8" stroke="#3a5a14" stroke-width="3"/></g>'''


def globe(x=0):
    return f'''<g transform="translate({x} -46)"><circle r="40" fill="#2f6aa0"/><path d="M-26 -18 q12 -10 22 0 q8 10 -4 18 q-14 6 -18 -6Z M8 6 q14 -6 22 4 q-4 16 -18 14Z" fill="#4c9a43"/>
<ellipse rx="40" ry="14" fill="none" stroke="#cfe6ff" stroke-width="1.5" opacity=".6"/></g>'''


def bed_mat(x=0):
    return f'''<g transform="translate({x} 0)"><path d="M-70 0 L-56 -16 L56 -16 L70 0Z" fill="#1d5a36"/><path d="M-50 -16 L-44 -22 L44 -22 L50 -16Z" fill="#8e1b1b"/>
<path d="M-28 -22 Q0 -60 28 -22Z" fill="none" stroke="{G}" stroke-width="3"/></g>'''


def scene(kind, night=False):
    sky = ('#22305e', '#3d4f86', '#7d6aa0') if night else ('#f6c36a', '#f4a24c', '#e0703a')
    ground = '#3b2a14' if not night else '#141b33'
    sun = '' if night else '<circle cx="230" cy="-54" r="20" fill="#fff0b8" opacity=".95"/>'
    hills = f'<path d="M0 -26 Q60 -54 120 -30 T240 -34 T300 -28 L300 0 L0 0Z" fill="{"#2d3a66" if night else "#c98e4a"}" opacity=".7"/>'
    art = {
        'mosque': mosque(150, .9),
        'books_quill': books(120) + quill(200),
        'lantern_books': books(170) + lantern(80, 1.1),
        'scales': mosque(70, .45, '#5a3a1e') + scales(185),
        'tree': tree(90, 1.1) + family(200),
        'moon': moon(220, -92) + mosque(120, .7, '#0d1430') + lantern(240, .9) + bed_mat(150) if night else '',
        'stand': mosque(225, .55, '#5a3a1e') + stand(115) + lantern(40, .8),
        'hourglass': mosque(70, .5, '#5a3a1e') + hourglass(190),
        'road': path_road() + tree(60, .8) + mosque(235, .5, '#5a3a1e'),
        'cups': lantern(60, .9) + cups(190),
        'globe': globe(150) + tree(45, .7) + tree(255, .65),
        'quill': books(110) + quill(190) + lantern(260, .7),
    }[kind]
    stars = ''.join(f'<circle cx="{x}" cy="{y}" r="1.6" fill="#fff"/>' for x, y in [(30, -110), (70, -96), (120, -118), (180, -104), (260, -120), (285, -98), (40, -80)]) if night else ''
    return f'''<svg viewBox="0 -130 300 130" width="100%" style="display:block"><defs><linearGradient id="sk" x1="0" y1="0" x2="0" y2="1">
<stop offset="0" stop-color="{sky[0]}"/><stop offset=".6" stop-color="{sky[1]}"/><stop offset="1" stop-color="{sky[2]}"/></linearGradient></defs>
<rect x="0" y="-130" width="300" height="130" fill="url(#sk)"/>{stars}{sun}{hills}{art}<rect x="0" y="-4" width="300" height="4" fill="{ground}"/></svg>'''


def cover(b):
    frame, c1, c2 = PAL[b['pal']]
    lines = b['lines']
    title = ''.join(
        f'<div style="font-size:{sz}px;color:{c1 if i == 0 and len(lines) > 1 else c2};line-height:1.15;font-weight:900">{t}</div>'
        if not small else f'<div style="font-size:{sz}px;color:{c1};line-height:1.3;font-weight:800">{t}</div>'
        for i, (t, sz, small) in enumerate(lines))
    sub = f'<div style="font-size:13px;color:#6b4a12;margin-top:4px;font-weight:700">{b["sub"]}</div>' if b.get('sub') else ''
    by = b.get('by', 'تأليف')
    pre = f'<div style="font-size:12px;color:#5a3a1e;margin-top:3px">{b["pre"]}</div>' if b.get('pre') else ''
    return f'''<html dir="rtl"><head><style>
@font-face{{font-family:C;src:url(data:font/woff2;base64,{cairo})}}@font-face{{font-family:K;src:url(data:font/woff2;base64,{kufi})}}
body{{margin:0}}*{{box-sizing:border-box}}</style></head><body>
<div style="width:360px;height:509px;background:{frame};position:relative;font-family:C;overflow:hidden;
background-image:radial-gradient(circle at 20% 20%,rgba(255,255,255,.07) 0 2px,transparent 3px),radial-gradient(circle at 70% 60%,rgba(0,0,0,.12) 0 2px,transparent 3px);background-size:14px 14px">
<div style="position:absolute;inset:12px;border:3px solid {G};border-radius:4px"></div>
<div style="position:absolute;inset:18px;border:1.5px solid {G};border-radius:3px"></div>
<div style="position:absolute;top:10px;right:10px">{corner()}</div>
<div style="position:absolute;top:10px;left:10px;transform:scaleX(-1)">{corner()}</div>
<div style="position:absolute;bottom:10px;right:10px;transform:scaleY(-1)">{corner()}</div>
<div style="position:absolute;bottom:10px;left:10px;transform:scale(-1,-1)">{corner()}</div>
<div style="position:absolute;top:220px;right:21px">{side()}</div><div style="position:absolute;top:220px;left:21px">{side()}</div>
<div style="position:absolute;top:34px;left:40px;right:40px;bottom:34px;border:3px solid {G};border-radius:150px 150px 6px 6px/70px 70px 6px 6px;
background:linear-gradient(#fbf3df,#f3e5c2);overflow:hidden;display:flex;flex-direction:column">
<div style="flex:1;display:flex;flex-direction:column;align-items:center;justify-content:center;text-align:center;padding:26px 14px 4px">
<svg viewBox="0 0 40 26" width="34" height="22" style="margin-bottom:2px"><polygon points="20,0 26,13 20,26 14,13" fill="{G}"/><circle cx="7" cy="13" r="3" fill="{G}"/><circle cx="33" cy="13" r="3" fill="{G}"/></svg>
{title}{sub}<div style="margin:8px 0 4px">{divider()}</div>
<div style="font-size:15px;color:#8e1b1b;font-weight:800">{by}</div>
<div style="font-size:{b.get('asz',17)}px;color:#1a1a1a;font-weight:800;line-height:1.3">{b['author']}</div>{pre}</div>
<div style="height:{b.get('sh',150)}px">{scene(b['scene'], b.get('night', False))}</div></div></div></body></html>'''


if __name__ == '__main__':
    spec = json.load(open(sys.argv[1]))
    out = sys.argv[2]
    with sync_playwright() as p:
        br = p.chromium.launch()
        pg = br.new_page(viewport={'width': 360, 'height': 509}, device_scale_factor=1)
        for b in spec:
            pg.set_content(cover(b))
            pg.wait_for_timeout(250)
            pg.screenshot(path=f'{out}/{b["id"]}.jpg', type='jpeg', quality=88)
        br.close()
