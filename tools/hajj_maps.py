# أمر المالك (٢ يناير ٢٠٢٧ ١:٤٣ م): مصوّرات أماكن مناسك الحج والعمرة وزيارة المسجد النبوي ومعالم المدينة، والشرح عليها.
# مخطّطات توضيحية مرسومة (ليست صوراً من الإنترنت)، تُرسم بالخطوط الموجودة في التطبيق ثم تُحفظ صوراً في assets/learn/maps.
# التشغيل: python3 tools/hajj_maps.py
import os, subprocess, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
FONTS = ROOT / 'assets/fonts'
OUT = ROOT / 'assets/learn/maps'
OUT.mkdir(parents=True, exist_ok=True)

GREEN, DGREEN, GOLD, INK, SAND, BLUE, RED = '#1c7a45', '#0E5A32', '#C9962B', '#1D2A24', '#F6EEDC', '#2F6FB0', '#B3261E'


def num(x, y, n, c=RED, r=24):
    """دائرة مرقّمة تطابق رقم الشرح تحت الصورة"""
    return (f'<circle cx="{x}" cy="{y}" r="{r}" fill="{c}" stroke="#fff" stroke-width="4"/>'
            f'<text x="{x}" y="{y + 9}" text-anchor="middle" font-family="C" font-size="{r + 4}" fill="#fff">{n}</text>')


def lab(x, y, t, s=30, c=INK, anchor='middle', w='C'):
    return f'<text x="{x}" y="{y}" text-anchor="{anchor}" font-family="{w}" font-size="{s}" fill="{c}" paint-order="stroke" stroke="#fff" stroke-width="7" stroke-linejoin="round">{t}</text>'


def arrow_defs():
    return ('<defs><marker id="ar" viewBox="0 0 10 10" refX="6" refY="5" markerWidth="5" markerHeight="5" orient="auto-start-reverse">'
            f'<path d="M0,0 L10,5 L0,10 z" fill="{GREEN}"/></marker>'
            '<marker id="ag" viewBox="0 0 10 10" refX="6" refY="5" markerWidth="5" markerHeight="5" orient="auto-start-reverse">'
            f'<path d="M0,0 L10,5 L0,10 z" fill="{GOLD}"/></marker></defs>')


def frame(title, body, h=1000, note='مخطّط توضيحي تقريبي — ليس بمقياس رسم'):
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1000 {h + 150}" width="1080" height="{round((h + 150) * 1.08)}">
{arrow_defs()}
<rect width="1000" height="{h + 150}" fill="{SAND}"/>
<rect x="0" y="0" width="1000" height="96" fill="{DGREEN}"/>
<text x="500" y="64" text-anchor="middle" font-family="C" font-size="42" fill="#fff">{title}</text>
<g transform="translate(0,110)">{body}</g>
<text x="500" y="{h + 135}" text-anchor="middle" font-family="N" font-size="22" fill="#6b6b6b">{note}</text>
</svg>'''


def compass(x=930, y=70):
    return (f'<g transform="translate({x},{y})"><circle r="38" fill="#fff" stroke="{INK}" stroke-width="2"/>'
            f'<path d="M0,-30 L10,6 L0,0 L-10,6 z" fill="{RED}"/><text y="26" text-anchor="middle" font-family="C" font-size="20" fill="{INK}">ش</text></g>')


# ١) المسجد الحرام والمطاف
def haram():
    cx, cy, k = 470, 470, 95  # مركز الكعبة ونصف قطرها
    b = []
    b.append(f'<rect x="40" y="20" width="740" height="860" rx="40" fill="#fffaf0" stroke="{GOLD}" stroke-width="4"/>')
    b.append(lab(410, 60, 'صحن المطاف', 28, '#8a6d2a'))
    b.append(f'<circle cx="{cx}" cy="{cy}" r="330" fill="#fff" stroke="#ddd" stroke-width="3" stroke-dasharray="10 10"/>')
    # سهم اتجاه الطواف: عكس عقارب الساعة والكعبة عن يسار الطائف
    b.append(f'<path d="M {cx + 300} {cy} A 300 300 0 0 0 {cx} {cy - 300}" fill="none" stroke="{GREEN}" stroke-width="10" marker-end="url(#ar)"/>')
    b.append(f'<path d="M {cx - 300} {cy} A 300 300 0 0 0 {cx} {cy + 300}" fill="none" stroke="{GREEN}" stroke-width="10" marker-end="url(#ar)"/>')
    # حِجر إسماعيل (الحطيم) على الوجه الشمالي الغربي
    b.append(f'<path d="M {cx - 8} {cy - k + 8} Q {cx - 150} {cy - 150} {cx - k + 8} {cy - 8}" fill="#efe3c4" stroke="#9b8a5a" stroke-width="14" stroke-linecap="round"/>')
    b.append(lab(cx - 165, cy - 175, 'حِجر إسماعيل', 22, '#6f5e2f', w='N'))
    b.append(lab(cx + 175, cy + 45, 'الحجر الأسود', 22, RED, w='N'))
    b.append(lab(cx, cy + k + 90, 'الركن اليماني', 22, INK, w='N'))
    b.append(lab(cx + 140, cy - 240, 'مقام إبراهيم', 22, '#7a5a12', w='N'))
    # الكعبة: مربع مائل، أركانها نحو الجهات الأربع تقريباً
    pts = f'{cx},{cy - k} {cx + k},{cy} {cx},{cy + k} {cx - k},{cy}'
    b.append(f'<polygon points="{pts}" fill="#111" stroke="{GOLD}" stroke-width="6"/>')
    b.append(f'<polygon points="{cx},{cy - k + 26} {cx + k - 26},{cy} {cx},{cy + k - 26} {cx - k + 26},{cy}" fill="none" stroke="{GOLD}" stroke-width="5"/>')
    b.append(f'<text x="{cx}" y="{cy + 12}" text-anchor="middle" font-family="C" font-size="34" fill="{GOLD}">الكعبة</text>')
    # الباب على الوجه الشمالي الشرقي قرب ركن الحجر الأسود
    b.append(f'<line x1="{cx + 52}" y1="{cy - 43}" x2="{cx + 72}" y2="{cy - 23}" stroke="{GOLD}" stroke-width="14"/>')
    # خط بداية الطواف من الحجر الأسود
    b.append(f'<line x1="{cx + k}" y1="{cy}" x2="{cx + 340}" y2="{cy}" stroke="{RED}" stroke-width="5" stroke-dasharray="14 8"/>')
    # مقام إبراهيم أمام الباب
    b.append(f'<rect x="{cx + 118}" y="{cy - 168}" width="44" height="44" rx="10" fill="{GOLD}" stroke="#7a5a12" stroke-width="3"/>')
    # المسعى شرق المسجد
    b.append(f'<rect x="820" y="80" width="130" height="760" rx="26" fill="#eaf4ee" stroke="{GREEN}" stroke-width="4"/>')
    b.append(lab(885, 60, 'المسعى', 30, DGREEN))
    b.append(f'<rect x="835" y="760" width="100" height="60" rx="14" fill="#c9b58c"/>' + lab(885, 800, 'الصفا', 28))
    b.append(f'<rect x="835" y="100" width="100" height="60" rx="14" fill="#c9b58c"/>' + lab(885, 140, 'المروة', 28))
    # الأرقام
    b += [num(cx + k + 30, cy + 30, 1), num(cx + 30, cy + k + 40, 2), num(cx - 105, cy - 105, 3), num(cx + 140, cy - 206, 4),
          num(cx + 115, cy - 75, 5), num(cx + 100, cy - 24, 6), num(cx + 330, cy - 40, 7), num(cx - 280, cy + 190, 8), num(885, 450, 9), num(150, 820, 10)]
    b.append(lab(150, 780, 'مشارب زمزم', 24, BLUE))
    b.append(compass(930, 900))
    return frame('المسجد الحرام والمطاف', ''.join(b), 960)


# ٢) السعي بين الصفا والمروة
def masa():
    b = [f'<rect x="330" y="40" width="340" height="820" rx="40" fill="#eaf4ee" stroke="{GREEN}" stroke-width="5"/>']
    b.append(f'<rect x="350" y="60" width="300" height="110" rx="26" fill="#c9b58c"/>' + lab(500, 128, 'المروة', 44))
    b.append(f'<rect x="350" y="730" width="300" height="110" rx="26" fill="#c9b58c"/>' + lab(500, 798, 'الصفا', 44))
    # العلمان الأخضران
    for y in (480, 600):
        b.append(f'<rect x="340" y="{y}" width="320" height="16" rx="6" fill="#19c15a"/>')
    b.append(f'<rect x="340" y="496" width="320" height="104" fill="#19c15a" opacity=".12"/>')
    # الأشواط
    b.append(f'<line x1="430" y1="720" x2="430" y2="185" stroke="{GREEN}" stroke-width="12" marker-end="url(#ar)"/>')
    b.append(f'<line x1="570" y1="185" x2="570" y2="720" stroke="{GOLD}" stroke-width="12" marker-end="url(#ag)"/>')
    b.append(f'<rect x="372" y="520" width="256" height="56" rx="12" fill="#fff"/>' + lab(500, 558, 'بين العلمين الأخضرين', 26, DGREEN))
    b.append(lab(250, 450, 'الذهاب: شوط', 30, GREEN) + lab(750, 450, 'الرجوع: شوط', 30, '#8a6d2a'))
    b += [num(290, 790, 1), num(290, 540, 2), num(290, 110, 3), num(710, 300, 4), num(710, 110, 5)]
    b.append(lab(500, 900, 'الكعبة إلى جهة الغرب ← تستقبلها على الصفا والمروة', 26, INK, w='N'))
    return frame('المسعى بين الصفا والمروة', ''.join(b), 920)


# ٣) المشاعر المقدّسة: مكة ومنى ومزدلفة وعرفات
def mashaer():
    b = []
    # مكة غرباً (يسار) وعرفات شرقاً (يمين)
    b.append(f'<ellipse cx="120" cy="470" rx="95" ry="120" fill="#efe6d2" stroke="{GOLD}" stroke-width="4"/>')
    b.append(f'<rect x="92" y="440" width="56" height="56" fill="#111" stroke="{GOLD}" stroke-width="4" transform="rotate(45 120 468)"/>')
    b.append(lab(120, 300, 'مكة', 36) + lab(120, 336, 'المسجد الحرام', 22, INK, w='N'))
    b.append(f'<rect x="250" y="360" width="210" height="220" rx="30" fill="#f3efe4" stroke="#999" stroke-width="3"/>')
    for i in range(5):
        for j in range(4):
            b.append(f'<path d="M{275 + i * 38},{420 + j * 40} l15,-20 l15,20 z" fill="#fff" stroke="#bbb"/>')
    b.append(lab(355, 345, 'مِنى', 36))
    for i, x in enumerate((262, 282, 302)):
        b.append(f'<circle cx="{x}" cy="600" r="9" fill="#555"/>')
    b.append(lab(345, 630, 'الجمرات', 22, INK, w='N'))
    b.append(f'<rect x="420" y="555" width="26" height="26" fill="{GREEN}"/>')
    # وادي محسّر بين منى ومزدلفة
    b.append(f'<path d="M485,330 Q505,470 485,620" fill="none" stroke="{BLUE}" stroke-width="10" stroke-dasharray="4 10" stroke-linecap="round"/>')
    b.append(lab(490, 660, 'وادي مُحَسِّر', 20, BLUE, w='N'))
    b.append(f'<rect x="530" y="380" width="170" height="190" rx="30" fill="#ece7f3" stroke="#8a7bb0" stroke-width="3"/>')
    b.append(lab(615, 360, 'مزدلفة', 34))
    b.append(f'<rect x="600" y="460" width="30" height="30" fill="{GREEN}"/>')
    b.append(f'<rect x="740" y="330" width="220" height="330" rx="40" fill="#eef5e6" stroke="{GREEN}" stroke-width="4" stroke-dasharray="12 8"/>')
    b.append(lab(850, 310, 'عرفات', 38))
    b.append(f'<path d="M840,520 l40,-70 l40,70 z" fill="#b39b74" stroke="#7a6240" stroke-width="3"/>')
    b.append(f'<rect x="748" y="420" width="34" height="34" fill="{GREEN}"/>')
    # مسار الحاج
    b.append(f'<path d="M210,440 C240,400 250,400 262,410" fill="none" stroke="{GREEN}" stroke-width="8" marker-end="url(#ar)"/>')
    b.append(f'<path d="M460,380 C560,240 700,240 770,320" fill="none" stroke="{GREEN}" stroke-width="8" marker-end="url(#ar)"/>')
    b.append(f'<path d="M760,600 C720,660 700,640 690,560" fill="none" stroke="{GOLD}" stroke-width="8" marker-end="url(#ag)"/>')
    b.append(f'<path d="M540,560 C520,660 480,660 455,580" fill="none" stroke="{GOLD}" stroke-width="8" marker-end="url(#ag)"/>')
    b.append(f'<path d="M280,610 C240,720 170,720 140,600" fill="none" stroke="{RED}" stroke-width="7" stroke-dasharray="14 8" marker-end="url(#ar)"/>')
    b.append(lab(600, 230, '٩ ذي الحجة: إلى عرفة', 24, GREEN, w='N'))
    b.append(lab(215, 530, '٨ ذي الحجة', 20, GREEN, w='N'))
    b.append(lab(760, 700, 'بعد الغروب: إلى مزدلفة', 22, '#8a6d2a', w='N'))
    b.append(lab(500, 740, '١٠ ذي الحجة: إلى منى', 22, '#8a6d2a', w='N'))
    b.append(lab(210, 760, 'طواف الإفاضة', 22, RED, w='N'))
    b += [num(120, 560, 1), num(420, 400, 2), num(200, 700, 3), num(433, 540, 4), num(485, 470, 5), num(655, 420, 6),
          num(615, 520, 7), num(900, 400, 8), num(880, 565, 9), num(765, 490, 10)]
    b.append(compass(930, 80))
    return frame('المشاعر المقدّسة: منى ومزدلفة وعرفات', ''.join(b), 820)


# ٤) الجمرات وترتيب الرمي
def jamarat():
    b = [f'<rect x="60" y="300" width="880" height="200" rx="30" fill="#efe9dc" stroke="#aaa" stroke-width="3"/>']
    xs = [(230, 'جمرة العقبة', 'الكبرى'), (500, 'الجمرة الوسطى', ''), (770, 'الجمرة الصغرى', 'الأولى')]
    for x, t, s in xs:
        b.append(f'<ellipse cx="{x}" cy="400" rx="90" ry="50" fill="#d9d2c2" stroke="#8d8674" stroke-width="3"/>')
        b.append(f'<rect x="{x - 60}" y="385" width="120" height="30" rx="8" fill="#5b5b5b"/>')
        b.append(lab(x, 285, t, 32) + (lab(x, 250, s, 22, '#777', w='N') if s else ''))
    b.append(lab(70, 630, '← إلى مكة', 28, INK, 'start', 'N') + lab(930, 630, 'إلى مسجد الخيف ومنى →', 28, INK, 'end', 'N'))
    # يوم النحر: العقبة وحدها
    b.append(f'<path d="M230,180 L230,230" stroke="{RED}" stroke-width="10" marker-end="url(#ar)"/>')
    b.append(lab(230, 160, 'يوم ١٠: العقبة وحدها', 24, RED, w='N'))
    # أيام التشريق: من الصغرى إلى العقبة
    b.append(f'<path d="M740,560 C650,620 560,620 530,560" fill="none" stroke="{GREEN}" stroke-width="9" marker-end="url(#ar)"/>')
    b.append(f'<path d="M470,560 C420,620 300,620 260,560" fill="none" stroke="{GREEN}" stroke-width="9" marker-end="url(#ar)"/>')
    b.append(lab(500, 700, 'أيام ١١ و١٢ و١٣: الصغرى ثم الوسطى ثم العقبة', 28, GREEN, w='N'))
    b += [num(770, 480, 1), num(500, 480, 2), num(230, 480, 3), num(860, 360, 4, GOLD), num(590, 360, 5, GOLD), num(140, 360, 6)]
    return frame('الجمرات وترتيب الرمي', ''.join(b), 760)


# ٥) المواقيت المكانية
def mawaqit():
    cx, cy = 500, 520
    b = [f'<circle cx="{cx}" cy="{cy}" r="330" fill="#f8f2e4" stroke="{GOLD}" stroke-width="3" stroke-dasharray="10 10"/>',
         f'<rect x="{cx - 30}" y="{cy - 30}" width="60" height="60" fill="#111" stroke="{GOLD}" stroke-width="4" transform="rotate(45 {cx} {cy})"/>',
         lab(cx, cy + 90, 'مكة المكرمة', 32)]
    m = [(500, 110, 'ذو الحليفة', 'أبيار علي', 'لأهل المدينة'),
         (170, 280, 'الجحفة', 'قرب رابغ', 'للشام ومصر والمغرب'),
         (810, 250, 'ذات عِرق', 'الضريبة', 'لأهل العراق'),
         (860, 560, 'قرن المنازل', 'السيل الكبير', 'لأهل نجد'),
         (430, 930, 'يلملم', 'السعدية', 'لأهل اليمن')]
    for i, (x, y, t, now, who) in enumerate(m, 1):
        b.append(f'<line x1="{cx}" y1="{cy}" x2="{x}" y2="{y}" stroke="{GREEN}" stroke-width="4" stroke-dasharray="6 8"/>')
        b.append(f'<circle cx="{x}" cy="{y}" r="16" fill="{GREEN}"/>')
        b.append(lab(x, y - 60, t, 32) + lab(x, y - 28, now, 22, '#666', w='N') + lab(x, y + 48, who, 22, DGREEN, w='N'))
        b.append(num(x + 52, y, i))
    b.append(compass(930, 80))
    return frame('المواقيت المكانية للإحرام', ''.join(b), 990)


# ٦) المسجد النبوي: الروضة والحجرة وطريق الزيارة (القبلة جهة الجنوب، أسفل الصورة)
def nabawi():
    b = [f'<rect x="120" y="60" width="700" height="760" rx="20" fill="#fffaf0" stroke="{GOLD}" stroke-width="5"/>']
    b.append(lab(470, 120, 'المسجد النبوي', 36, DGREEN))
    b.append(f'<line x1="120" y1="800" x2="820" y2="800" stroke="{GREEN}" stroke-width="10"/>')
    b.append(lab(470, 860, 'جدار القبلة (جهة الجنوب)', 26, GREEN, w='N'))
    # الروضة بين المنبر والحجرة
    b.append(f'<rect x="420" y="600" width="230" height="190" fill="#cfe9d6" stroke="{GREEN}" stroke-width="3"/>')
    b.append(lab(535, 700, 'الروضة', 32, DGREEN))
    b.append(f'<rect x="392" y="700" width="26" height="70" fill="#8a5a2b"/>')  # المنبر
    b.append(f'<path d="M520,800 a15,15 0 0 1 30,0" fill="#fff" stroke="{GREEN}" stroke-width="4"/>')  # المحراب
    # الحجرة النبوية في الجنوب الشرقي
    b.append(f'<rect x="660" y="600" width="140" height="190" rx="8" fill="#2d6b47" stroke="{GOLD}" stroke-width="5"/>')
    b.append(f'<path d="M730,570 a30,30 0 0 1 0,-1" />')
    b.append(f'<circle cx="730" cy="600" r="34" fill="#1f8a4c" stroke="{GOLD}" stroke-width="4"/>')
    b.append(lab(730, 705, 'الحجرة', 26, '#fff').replace('stroke="#fff"', 'stroke="#2d6b47"'))
    # الأبواب
    b.append(f'<rect x="108" y="640" width="24" height="90" fill="{RED}"/>' + lab(70, 600, 'باب السلام', 24, RED, 'start', 'N'))
    b.append(f'<rect x="808" y="470" width="24" height="90" fill="{BLUE}"/>' + lab(840, 450, 'باب جبريل', 22, BLUE, 'start', 'N'))
    b.append(f'<rect x="808" y="330" width="24" height="90" fill="{BLUE}"/>' + lab(840, 310, 'باب البقيع', 22, BLUE, 'start', 'N'))
    # البقيع شرق المسجد
    b.append(f'<rect x="870" y="560" width="120" height="240" rx="20" fill="#e9e4d8" stroke="#999" stroke-width="3"/>')
    b.append(lab(930, 690, 'البقيع', 28))
    # طريق الزيارة
    b.append(f'<path d="M140,685 L390,685" fill="none" stroke="{GREEN}" stroke-width="9" marker-end="url(#ar)"/>')
    b.append(f'<path d="M560,760 C600,770 630,770 650,760" fill="none" stroke="{GREEN}" stroke-width="9" marker-end="url(#ar)"/>')
    b.append(f'<path d="M730,590 C760,520 790,420 805,380" fill="none" stroke="{GREEN}" stroke-width="9" marker-end="url(#ar)"/>')
    b += [num(160, 740, 1), num(470, 640, 2), num(405, 660, 3), num(535, 760, 4), num(730, 760, 5), num(770, 440, 6), num(930, 620, 7)]
    b.append(compass(930, 80))
    return frame('المسجد النبوي: الروضة والحجرة وطريق الزيارة', ''.join(b), 880)


# ٧) معالم المدينة المنورة
def madinah():
    cx, cy = 500, 500
    b = [f'<circle cx="{cx}" cy="{cy}" r="420" fill="#f3efe4" stroke="#ddd" stroke-width="3"/>']
    # جبل أحد شمالاً
    b.append(f'<path d="M300,160 Q380,60 470,130 Q540,50 630,120 Q700,70 760,170 z" fill="#b9825a" stroke="#7a5535" stroke-width="3"/>')
    b.append(lab(530, 110, 'جبل أُحد', 34, '#fff').replace('stroke="#fff"', 'stroke="#7a5535"'))
    b.append(f'<ellipse cx="560" cy="235" rx="34" ry="20" fill="#c79b6f" stroke="#7a5535" stroke-width="2"/>')
    b.append(lab(660, 245, 'جبل الرماة', 22, INK, w='N'))
    b.append(f'<rect x="470" y="205" width="52" height="40" rx="6" fill="#e9e4d8" stroke="#777" stroke-width="2"/>')
    b.append(lab(420, 240, 'شهداء أُحد', 22, INK, w='N'))
    # جبل سلع والخندق شمال غرب المسجد
    b.append(f'<path d="M330,390 q40,-50 80,0 z" fill="#b39b74"/>' + lab(300, 420, 'جبل سَلْع', 22, INK, w='N'))
    b.append(f'<path d="M250,350 L450,300" stroke="#8d6b3a" stroke-width="8" stroke-dasharray="16 8"/>' + lab(330, 300, 'موضع الخندق', 22, '#8d6b3a', w='N'))
    # مسجد القبلتين شمال غرب
    b.append(f'<rect x="190" y="250" width="40" height="40" rx="6" fill="{GREEN}"/>' + lab(210, 235, 'مسجد القبلتين', 22, INK, w='N'))
    # وادي العقيق غرباً
    b.append(f'<path d="M150,160 C110,330 150,520 120,760" fill="none" stroke="{BLUE}" stroke-width="12" stroke-linecap="round" opacity=".7"/>')
    b.append(lab(90, 520, 'وادي العقيق', 22, BLUE, 'start', 'N'))
    # ذو الحليفة جنوب غرب
    b.append(f'<circle cx="190" cy="800" r="16" fill="{GREEN}"/>' + lab(250, 850, 'ذو الحليفة (أبيار علي)', 22, INK, w='N'))
    # المسجد النبوي في الوسط
    b.append(f'<rect x="{cx - 50}" y="{cy - 40}" width="100" height="80" rx="8" fill="{DGREEN}" stroke="{GOLD}" stroke-width="4"/>')
    b.append(f'<circle cx="{cx + 30}" cy="{cy + 20}" r="14" fill="#1f8a4c" stroke="{GOLD}" stroke-width="3"/>')
    b.append(lab(cx, cy - 60, 'المسجد النبوي', 30))
    # البقيع شرقاً
    b.append(f'<rect x="{cx + 75}" y="{cy - 25}" width="80" height="70" rx="10" fill="#e9e4d8" stroke="#888" stroke-width="2"/>' + lab(cx + 115, cy + 80, 'البقيع', 24))
    # قباء جنوباً
    b.append(f'<rect x="430" y="800" width="70" height="60" rx="8" fill="#fff" stroke="{GREEN}" stroke-width="4"/>' + lab(465, 900, 'مسجد قُباء', 28))
    b.append(f'<line x1="{cx}" y1="{cy + 40}" x2="470" y2="795" stroke="{GREEN}" stroke-width="5" stroke-dasharray="10 8"/>')
    b.append(f'<line x1="{cx}" y1="{cy - 40}" x2="520" y2="250" stroke="{GREEN}" stroke-width="5" stroke-dasharray="10 8"/>')
    b += [num(cx - 75, cy, 1), num(cx + 185, cy + 10, 2), num(535, 800, 3), num(640, 160, 4), num(495, 285, 5), num(590, 205, 6),
          num(210, 310, 7), num(440, 380, 8), num(140, 600, 9), num(190, 760, 10)]
    b.append(compass(930, 80))
    return frame('معالم المدينة المنورة', ''.join(b), 960)


MAPS = {'haram': haram, 'masa': masa, 'mashaer': mashaer, 'jamarat': jamarat, 'mawaqit': mawaqit, 'nabawi': nabawi, 'madinah': madinah}

if __name__ == '__main__':
    tmp = pathlib.Path('/tmp/hajj_maps'); tmp.mkdir(exist_ok=True)
    for k, f in MAPS.items():
        svg = f()
        h = int(svg.split('height="')[1].split('"')[0])
        page = f'''<html><head><style>@font-face{{font-family:C;src:url(file://{FONTS}/Cairo-Black.ttf)}}
@font-face{{font-family:N;src:url(file://{FONTS}/NotoNaskhArabic-Bold.ttf)}}body{{margin:0}}</style></head><body>{svg}</body></html>'''
        (tmp / f'{k}.html').write_text(page, encoding='utf-8')
        png = tmp / f'{k}.png'
        subprocess.run(['google-chrome', '--headless=new', '--no-sandbox', '--disable-gpu', '--hide-scrollbars',
                        f'--window-size=1080,{h}', f'--screenshot={png}', f'file://{tmp}/{k}.html'], capture_output=True)
        from PIL import Image
        Image.open(png).convert('RGB').save(OUT / f'{k}.jpg', quality=86, optimize=True)
        print(k, os.path.getsize(OUT / f'{k}.jpg'))
