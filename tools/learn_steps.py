# أمر المالك (٢ يناير ٢٠٢٧ ١:٥٦ م): صفحة مصوّرة لصفة العمرة، وأخرى لصفة الحج، وفي «تعلّم» صفحة مصوّرة للوضوء وأخرى للصلاة،
# كبيرة وواضحة والشرح عليها. رسوم مرسومة (ليست صوراً من الإنترنت)، والأشخاص رسوم رمزية بلا ملامح.
# التشغيل: python3 tools/learn_steps.py  ← assets/learn/steps/<name>.jpg
import pathlib, subprocess, html

ROOT = pathlib.Path(__file__).resolve().parent.parent
FONTS = ROOT / 'assets/fonts'
OUT = ROOT / 'assets/learn/steps'
OUT.mkdir(parents=True, exist_ok=True)
GREEN, DGREEN, GOLD, INK, SAND, BLUE, RED = '#1c7a45', '#0E5A32', '#C9962B', '#1D2A24', '#F6EEDC', '#2F8BD6', '#B3261E'
W, ROW = 1080, 300
SK = '#3b4a43'  # لون الشخص الرمزي


def e(t):
    return html.escape(t)


# ===== الشخص الرمزي: b = موضع القدمين، الوجه إلى اليسار (القبلة) =====
def _l(pts, c=SK, w=20):
    d = 'M' + ' L'.join(f'{x},{y}' for x, y in pts)
    return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'


def _h(x, y, c=SK, r=23):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{c}"/>'


def pose(p, cx, b, hl=None, col=SK):
    """p: stand, takbir, qiyam, ruku, itidal, sujud, sit, salam, front (أمامي للوضوء)"""
    s = []
    if p in ('stand', 'takbir', 'qiyam', 'itidal'):
        s.append(_l([(cx - 16, b), (cx, b - 95), (cx + 16, b)], col))
        s.append(_l([(cx, b - 95), (cx, b - 180)], col, 24))
        s.append(_h(cx, b - 212, col))
        if p == 'takbir':
            s.append(_l([(cx, b - 172), (cx - 22, b - 160), (cx - 26, b - 212)], col, 14))
        elif p == 'qiyam':
            s.append(_l([(cx, b - 172), (cx - 30, b - 138), (cx - 4, b - 140)], col, 14))
        else:
            s.append(_l([(cx, b - 172), (cx - 8, b - 125), (cx - 6, b - 92)], col, 14))
    elif p == 'ruku':
        s.append(_l([(cx + 40, b), (cx + 40, b - 105)], col))
        s.append(_l([(cx + 40, b - 105), (cx - 60, b - 110)], col, 24))
        s.append(_h(cx - 92, b - 112, col))
        s.append(_l([(cx - 50, b - 104), (cx + 30, b - 60)], col, 14))
    elif p == 'sujud':
        s.append(_l([(cx + 95, b), (cx + 40, b - 4), (cx + 60, b - 70)], col))
        s.append(_l([(cx + 60, b - 70), (cx - 30, b - 35)], col, 24))
        s.append(_h(cx - 60, b - 20, col))
        s.append(_l([(cx - 30, b - 35), (cx - 20, b - 4), (cx - 52, b - 4)], col, 14))
    elif p in ('sit', 'salam'):
        s.append(_l([(cx + 55, b - 6), (cx - 35, b - 8), (cx + 30, b - 40)], col))
        s.append(_l([(cx + 30, b - 40), (cx + 30, b - 125)], col, 24))
        s.append(_h(cx + 30, b - 157, col))
        s.append(_l([(cx + 30, b - 118), (cx + 5, b - 70), (cx - 25, b - 42)], col, 14))
        if p == 'salam':
            s.append(f'<path d="M{cx + 70},{b - 175} q30,-10 45,12" fill="none" stroke="{GOLD}" stroke-width="7" marker-end="url(#ag)"/>')
            s.append(f'<path d="M{cx - 10},{b - 175} q-30,-10 -45,12" fill="none" stroke="{GOLD}" stroke-width="7" marker-end="url(#ag)"/>')
    elif p == 'front':
        w = lambda part: BLUE if hl and part in hl else col
        s.append(_l([(cx - 18, b - 95), (cx - 24, b)], w('feet')))
        s.append(_l([(cx + 18, b - 95), (cx + 24, b)], w('feet')))
        if hl and 'feet' in hl:
            s.append(_l([(cx - 38, b), (cx - 18, b)], BLUE, 18) + _l([(cx + 18, b), (cx + 38, b)], BLUE, 18))
        s.append(f'<rect x="{cx - 30}" y="{b - 180}" width="60" height="95" rx="18" fill="{col}"/>')
        for sg in (-1, 1):
            s.append(_l([(cx + sg * 28, b - 172), (cx + sg * 52, b - 130)], w('arms')))
            s.append(_l([(cx + sg * 52, b - 130), (cx + sg * 66, b - 88)], w('arms'), 16))
            s.append(_h(cx + sg * 68, b - 80, w('hands'), 13))
        s.append(_h(cx, b - 215, w('face'), 30))
        if hl and 'head' in hl:
            s.append(f'<path d="M{cx - 30},{b - 220} a30,30 0 0 1 60,0" fill="none" stroke="{BLUE}" stroke-width="12"/>')
        if hl and 'ears' in hl:
            s.append(_h(cx - 31, b - 214, BLUE, 9) + _h(cx + 31, b - 214, BLUE, 9))
        if hl and 'mouth' in hl:
            s.append(f'<rect x="{cx - 12}" y="{b - 206}" width="24" height="9" rx="4" fill="{BLUE}" stroke="#fff" stroke-width="2"/>')
            s.append(_h(cx, b - 222, BLUE, 6))
        if hl:
            for i in range(3):  # قطرات ماء
                s.append(f'<path d="M{cx + 85 + i * 22},{b - 240 + i * 26} q-9,14 0,20 q9,-6 0,-20z" fill="{BLUE}" opacity=".8"/>')
    return ''.join(s)


# ===== أيقونات المناسك =====
def kaaba(x, y, s=1):
    return (f'<g transform="translate({x},{y}) scale({s})"><rect x="-55" y="-60" width="110" height="115" rx="6" fill="#111"/>'
            f'<rect x="-55" y="-38" width="110" height="14" fill="{GOLD}"/><rect x="18" y="-4" width="24" height="52" rx="3" fill="{GOLD}"/></g>')


def icon(k, x, y):
    if k == 'ihram':
        return (pose('stand', x, y + 110, col='#9aa5a0') +
                f'<path d="M{x - 34},{y - 60} L{x + 34},{y - 60} L{x + 30},{y + 40} L{x - 30},{y + 40}z" fill="#fff" stroke="#bbb" stroke-width="3"/>'
                f'<path d="M{x - 34},{y - 60} L{x + 30},{y + 5}" stroke="#ddd" stroke-width="10"/>')
    if k == 'mosque':
        return (f'<rect x="{x - 90}" y="{y - 20}" width="180" height="100" rx="8" fill="#e9dfc7" stroke="{GOLD}" stroke-width="4"/>'
                f'<path d="M{x - 50},{y - 20} a50,50 0 0 1 100,0z" fill="{GREEN}"/>'
                f'<rect x="{x + 100}" y="{y - 90}" width="22" height="170" fill="#e9dfc7" stroke="{GOLD}" stroke-width="3"/>'
                f'<rect x="{x - 24}" y="{y + 20}" width="48" height="60" rx="24" fill="{DGREEN}"/>')
    if k == 'tawaf':
        return (f'<circle cx="{x}" cy="{y}" r="105" fill="none" stroke="{GREEN}" stroke-width="10" stroke-dasharray="40 14" />'
                f'<path d="M{x + 60},{y - 86} a105,105 0 0 0 -120,0" fill="none" stroke="{GREEN}" stroke-width="10" marker-end="url(#ar)"/>' + kaaba(x, y, .8)
                + f'<text x="{x}" y="{y + 100}" font-family="C" font-size="30" fill="{DGREEN}" direction="rtl" text-anchor="middle">٧</text>')
    if k == 'maqam':
        return (kaaba(x - 50, y - 10, .65) + f'<rect x="{x + 30}" y="{y - 20}" width="50" height="60" rx="10" fill="{GOLD}" stroke="#8a6d2a" stroke-width="3"/>'
                + pose('sujud', x + 60, y + 105, col=SK).replace('stroke-width="20"', 'stroke-width="14"'))
    if k == 'zamzam':
        return (f'<path d="M{x},{y - 90} q-70,95 0,150 q70,-55 0,-150z" fill="{BLUE}"/>'
                f'<text x="{x}" y="{y + 100}" font-family="C" font-size="30" fill="{DGREEN}" direction="rtl" text-anchor="middle">زمزم</text>')
    if k == 'saee':
        return (f'<path d="M{x - 130},{y + 60} q30,-80 60,0z" fill="#c9b58c"/><path d="M{x + 70},{y + 60} q30,-80 60,0z" fill="#c9b58c"/>'
                f'<line x1="{x - 60}" y1="{y + 10}" x2="{x + 55}" y2="{y + 10}" stroke="{GREEN}" stroke-width="10" marker-end="url(#ar)" marker-start="url(#ar)"/>'
                f'<text x="{x + 100}" y="{y + 100}" font-family="N" font-size="24" direction="rtl" text-anchor="middle" fill="{INK}">الصفا</text>'
                f'<text x="{x - 100}" y="{y + 100}" font-family="N" font-size="24" direction="rtl" text-anchor="middle" fill="{INK}">المروة</text>'
                f'<text x="{x}" y="{y - 20}" font-family="C" font-size="30" fill="{DGREEN}" direction="rtl" text-anchor="middle">٧</text>')
    if k == 'halq':
        return (f'<g transform="translate({x},{y})"><circle cx="-35" cy="40" r="26" fill="none" stroke="{INK}" stroke-width="10"/>'
                f'<circle cx="35" cy="40" r="26" fill="none" stroke="{INK}" stroke-width="10"/>'
                f'<path d="M-20,20 L60,-90 M20,20 L-60,-90" stroke="#888" stroke-width="14" stroke-linecap="round"/></g>')
    if k == 'tents':
        return ''.join(f'<path d="M{x - 120 + i * 80},{y + 60} l40,-70 l40,70z" fill="#fff" stroke="#aaa" stroke-width="3"/>' for i in range(3)) + \
            ''.join(f'<path d="M{x - 80 + i * 80},{y - 10} l40,-70 l40,70z" fill="#fff" stroke="#aaa" stroke-width="3"/>' for i in range(2))
    if k == 'arafat':
        return (f'<path d="M{x - 120},{y + 70} L{x},{y - 80} L{x + 120},{y + 70}z" fill="#b39b74" stroke="#7a6240" stroke-width="4"/>'
                f'<circle cx="{x + 90}" cy="{y - 70}" r="26" fill="{GOLD}"/>'
                + _l([(x - 40, y + 60), (x - 44, y + 20)], SK, 12) + _h(x - 44, y + 5, SK, 12) + _l([(x - 44, y + 35), (x - 62, y + 10)], SK, 9))
    if k == 'night':
        return (f'<rect x="{x - 125}" y="{y - 90}" width="250" height="170" rx="20" fill="#24335c"/>'
                f'<path d="M{x + 60},{y - 60} a30,30 0 1 0 20,48 a24,24 0 1 1 -20,-48z" fill="#f5d77a"/>'
                + ''.join(f'<circle cx="{x - 90 + i * 35}" cy="{y - 50 + (i % 2) * 25}" r="4" fill="#fff"/>' for i in range(5))
                + ''.join(f'<circle cx="{x - 70 + i * 22}" cy="{y + 55}" r="8" fill="#aaa"/>' for i in range(7)))
    if k == 'jamarat':
        return (''.join(f'<rect x="{x - 120 + i * 90}" y="{y - 60}" width="60" height="110" rx="10" fill="#d9d2c2" stroke="#8a806c" stroke-width="3"/>' for i in range(3))
                + ''.join(f'<circle cx="{x - 110 + i * 16}" cy="{y + 75}" r="7" fill="#777"/>' for i in range(7)))
    if k == 'aqaba':
        return (f'<rect x="{x - 35}" y="{y - 80}" width="70" height="130" rx="10" fill="#d9d2c2" stroke="#8a806c" stroke-width="3"/>'
                + ''.join(f'<circle cx="{x - 60 + i * 20}" cy="{y + 80}" r="8" fill="#777"/>' for i in range(7))
                + f'<text x="{x}" y="{y - 10}" font-family="C" font-size="24" direction="rtl" text-anchor="middle" fill="{INK}">العقبة</text>')
    if k == 'hady':
        return (f'<ellipse cx="{x}" cy="{y}" rx="90" ry="55" fill="#f1ede4" stroke="#999" stroke-width="4"/>'
                f'<circle cx="{x - 95}" cy="{y - 35}" r="30" fill="#f1ede4" stroke="#999" stroke-width="4"/>'
                + ''.join(f'<rect x="{x - 60 + i * 35}" y="{y + 45}" width="14" height="45" fill="#999"/>' for i in range(4)))
    if k == 'wada':
        return kaaba(x, y - 10, .9) + f'<path d="M{x + 90},{y + 80} q40,-60 0,-130" fill="none" stroke="{GOLD}" stroke-width="10" marker-end="url(#ag)"/>'
    if k == 'niyyah':
        return (f'<circle cx="{x}" cy="{y}" r="85" fill="#eaf4ee" stroke="{GREEN}" stroke-width="5"/>'
                f'<text x="{x}" y="{y - 5}" font-family="A" font-size="40" direction="rtl" text-anchor="middle" fill="{DGREEN}">بِسْمِ</text>'
                f'<text x="{x}" y="{y + 42}" font-family="A" font-size="40" direction="rtl" text-anchor="middle" fill="{DGREEN}">اللَّهِ</text>')
    if k == 'dua':
        return (f'<circle cx="{x}" cy="{y}" r="85" fill="#fffbef" stroke="{GOLD}" stroke-width="5"/>'
                + _l([(x - 30, y + 40), (x - 45, y - 30)], SK, 16) + _l([(x + 30, y + 40), (x + 45, y - 30)], SK, 16)
                + _h(x - 47, y - 40, SK, 15) + _h(x + 47, y - 40, SK, 15))
    return ''


DEFS = ('<defs><marker id="ar" viewBox="0 0 10 10" refX="6" refY="5" markerWidth="4" markerHeight="4" orient="auto-start-reverse">'
        f'<path d="M0,0 L10,5 L0,10 z" fill="{GREEN}"/></marker>'
        '<marker id="ag" viewBox="0 0 10 10" refX="6" refY="5" markerWidth="4" markerHeight="4" orient="auto-start-reverse">'
        f'<path d="M0,0 L10,5 L0,10 z" fill="{GOLD}"/></marker></defs>')


def wrap(t, n):
    """تقسيم السطر العربي على عرض تقريبي (عدد حروف)"""
    import re
    L = lambda x: len(re.sub('[\u064B-\u0652\u0670\u0640]', '', x))
    out, cur = [], ''
    for w in t.split(' '):
        if L(cur) + L(w) + 1 > n and cur:
            out.append(cur)
            cur = w
        else:
            cur = (cur + ' ' + w).strip()
    if cur:
        out.append(cur)
    return out


def page(title, sub, steps, foot):
    """steps: (رقم، عنوان، شرح، رسم(cx, cy)، وسم مثل «٨ ذي الحجة» أو '')"""
    rows = []
    y = 250
    for i, (n, t, d, draw, tag) in enumerate(steps):
        lines = wrap(d, 38)
        h = max(ROW, (175 if tag else 140) + len(lines) * 50 + 20)
        bg = '#ffffff' if i % 2 == 0 else '#fbf7ee'
        rows.append(f'<rect x="30" y="{y}" width="{W - 60}" height="{h - 20}" rx="30" fill="{bg}" stroke="#e3d6b6" stroke-width="3"/>')
        # الرسم في جهة اليسار
        rows.append(f'<rect x="50" y="{y + 20}" width="300" height="{h - 60}" rx="24" fill="#f3efe4"/>')
        rows.append(draw(200, y + (h - 20) / 2))
        # الرقم والعنوان والشرح في جهة اليمين
        rows.append(f'<circle cx="{W - 90}" cy="{y + 70}" r="40" fill="{RED}" stroke="#fff" stroke-width="5"/>'
                    f'<text x="{W - 90}" y="{y + 84}" font-family="C" font-size="42" direction="rtl" text-anchor="middle" fill="#fff">{n}</text>')
        rows.append(f'<text x="{W - 150}" y="{y + 86}" font-family="C" font-size="44" direction="rtl" text-anchor="start" fill="{DGREEN}">{e(t)}</text>')
        if tag:
            rows.append(f'<text x="{W - 150}" y="{y + 130}" font-family="C" font-size="28" direction="rtl" text-anchor="start" fill="{GOLD}">{e(tag)}</text>')
        ty = y + (175 if tag else 140)
        for j, ln in enumerate(lines):
            rows.append(f'<text x="{W - 70}" y="{ty + j * 50}" font-family="N" font-size="33" direction="rtl" text-anchor="start" fill="{INK}">{e(ln)}</text>')
        if i < len(steps) - 1:
            rows.append(f'<path d="M200,{y + h - 30} l0,30" stroke="{GOLD}" stroke-width="8" marker-end="url(#ag)"/>')
        y += h
    fl = wrap(foot, 52)
    for j, ln in enumerate(fl):
        rows.append(f'<text x="{W / 2}" y="{y + 40 + j * 40}" font-family="N" font-size="26" direction="rtl" text-anchor="middle" fill="#6b5a35">{e(ln)}</text>')
    H = y + 60 + len(fl) * 40
    head = (f'<rect width="{W}" height="{H}" fill="{SAND}"/><rect width="{W}" height="200" fill="{DGREEN}"/>'
            f'<text x="{W / 2}" y="105" font-family="C" font-size="64" direction="rtl" text-anchor="middle" fill="#fff">{e(title)}</text>'
            f'<text x="{W / 2}" y="165" font-family="N" font-size="32" direction="rtl" text-anchor="middle" fill="#f3d98a">{e(sub)}</text>')
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">{DEFS}{head}{"".join(rows)}</svg>', H


def I(k):
    return lambda x, y: icon(k, x, y)


def P(p, hl=None, dy=110):
    return lambda x, y: pose(p, x + (20 if p in ('ruku', 'sujud') else 0), y + dy, hl)


UMRAH = ('صفة العمرة', 'خطوة بخطوة', [
    ('١', 'الإحرام من الميقات', 'يغتسل ويتطيّب ويلبس الإزار والرداء، وينوي العمرة ويقول: «لبيك عمرة»، ثم يلبّي حتى يصل إلى المسجد الحرام.', I('ihram'), 'عند الميقات'),
    ('٢', 'دخول المسجد الحرام', 'يقدّم رجله اليمنى ويقول: «اللهم افتح لي أبواب رحمتك».', I('mosque'), ''),
    ('٣', 'الطواف سبعة أشواط', 'يبدأ من الحجر الأسود والكعبة عن يساره، ويقول بين الركن اليماني والحجر الأسود: «ربنا آتنا في الدنيا حسنة وفي الآخرة حسنة وقنا عذاب النار».', I('tawaf'), 'يبدأ من الحجر الأسود'),
    ('٤', 'ركعتان خلف المقام', 'يصلي ركعتين خلف مقام إبراهيم إن تيسّر، وإلا ففي أي مكان من المسجد.', I('maqam'), ''),
    ('٥', 'الشرب من زمزم', 'يشرب من ماء زمزم ويدعو بما شاء.', I('zamzam'), ''),
    ('٦', 'السعي سبعة أشواط', 'يبدأ بالصفا وينتهي بالمروة، من الصفا إلى المروة شوط ومن المروة إلى الصفا شوط، ويسرع الرجال بين العلمين الأخضرين.', I('saee'), 'يبدأ بالصفا'),
    ('٧', 'الحلق أو التقصير', 'يحلق الرجل رأسه أو يقصّره، والحلق أفضل، وتقصّر المرأة قدر أنملة. وبذلك تمت العمرة.', I('halq'), 'تمت العمرة'),
], 'الأدعية منقولة بنصها: «اللهم افتح لي أبواب رحمتك» رواه مسلم (٧١٣)، و«ربنا آتنا في الدنيا حسنة…» رواه أبو داود (١٨٩٢). وتُراجع اللجنة العلمية الشرح.')

HAJJ = ('صفة الحج', 'حج التمتع: عمرة ثم حج — من ٨ إلى ١٣ ذي الحجة', [
    ('١', 'الإحرام بالحج', 'يُحرم المتمتع من مكانه بمكة ضحى يوم التروية ويقول: «لبيك حجاً»، ثم يتوجه إلى منى.', I('ihram'), '٨ ذي الحجة — يوم التروية'),
    ('٢', 'المبيت بمنى', 'يصلي بمنى الظهر والعصر والمغرب والعشاء والفجر، كل صلاة في وقتها، ويقصر الرباعية.', I('tents'), '٨ ذي الحجة'),
    ('٣', 'الوقوف بعرفة', 'بعد طلوع الشمس يسير إلى عرفة، ويصلي الظهر والعصر جمعاً وقصراً، ويكثر من الدعاء حتى غروب الشمس.', I('arafat'), '٩ ذي الحجة — يوم عرفة'),
    ('٤', 'المبيت بمزدلفة', 'بعد الغروب يدفع إلى مزدلفة، فيصلي المغرب والعشاء جمعاً، ويبيت بها حتى يصلي الفجر.', I('night'), 'ليلة ١٠ ذي الحجة'),
    ('٥', 'رمي جمرة العقبة', 'يرمي جمرة العقبة بسبع حصيات، يكبّر مع كل حصاة.', I('aqaba'), '١٠ ذي الحجة — يوم النحر'),
    ('٦', 'ذبح الهدي', 'يذبح المتمتع والقارن هديه.', I('hady'), '١٠ ذي الحجة'),
    ('٧', 'الحلق أو التقصير', 'يحلق الرجل رأسه أو يقصّره، وتقصّر المرأة قدر أنملة، فيتحلّل التحلل الأول.', I('halq'), '١٠ ذي الحجة'),
    ('٨', 'طواف الإفاضة والسعي', 'يطوف بالبيت سبعة أشواط، ويسعى المتمتع بين الصفا والمروة.', I('tawaf'), 'يوم النحر أو بعده'),
    ('٩', 'أيام التشريق بمنى', 'يبيت بمنى، ويرمي الجمرات الثلاث كل يوم بعد الزوال: الصغرى ثم الوسطى ثم العقبة، كل واحدة بسبع حصيات.', I('jamarat'), '١١ و١٢ و١٣ ذي الحجة'),
    ('١٠', 'طواف الوداع', 'إذا أراد السفر طاف بالبيت سبعة أشواط، ويكون آخر عهده بالبيت.', I('wada'), 'عند السفر'),
], 'التكبير مع كل حصاة رواه البخاري (١٧٥١). وخير الدعاء دعاء يوم عرفة، رواه الترمذي (٣٥٨٥). وتُراجع اللجنة العلمية الشرح.')

WUDU = ('صفة الوضوء', 'كما توضّأ النبي ﷺ', [
    ('١', 'النية والتسمية', 'ينوي بقلبه الوضوء، ويقول: «بسم الله».', I('niyyah'), ''),
    ('٢', 'غسل الكفين', 'يغسل كفيه ثلاث مرات.', P('front', {'hands'}), 'ثلاثاً'),
    ('٣', 'المضمضة والاستنشاق', 'يتمضمض ويستنشق ويستنثر ثلاث مرات.', P('front', {'mouth'}), 'ثلاثاً'),
    ('٤', 'غسل الوجه', 'يغسل وجهه من منابت شعر الرأس إلى أسفل اللحية، ومن الأذن إلى الأذن.', P('front', {'face'}), 'ثلاثاً'),
    ('٥', 'غسل اليدين إلى المرفقين', 'يغسل يده اليمنى إلى المرفق ثم اليسرى.', P('front', {'arms', 'hands'}), 'ثلاثاً'),
    ('٦', 'مسح الرأس', 'يمسح رأسه بيديه، يبدأ من مقدّمه إلى قفاه ثم يردّهما إلى المكان الذي بدأ منه.', P('front', {'head'}), 'مرة واحدة'),
    ('٧', 'مسح الأذنين', 'يمسح أذنيه: ظاهرهما وباطنهما.', P('front', {'ears'}), 'مرة واحدة'),
    ('٨', 'غسل الرجلين إلى الكعبين', 'يغسل رجله اليمنى إلى الكعبين ثم اليسرى.', P('front', {'feet'}), 'ثلاثاً'),
    ('٩', 'الدعاء بعد الوضوء', '«أشهد أن لا إله إلا الله وحده لا شريك له، وأشهد أن محمداً عبده ورسوله».', I('dua'), ''),
], 'صفة الوضوء من حديث عثمان رضي الله عنه: رواه البخاري (١٥٩) ومسلم (٢٢٦)، ومسح الرأس من حديث عبد الله بن زيد رواه البخاري (١٨٥)، والدعاء رواه مسلم (٢٣٤).')

SALAH = ('صفة الصلاة', 'كما صلّى النبي ﷺ', [
    ('١', 'استقبال القبلة والنية', 'يقف متجهاً إلى القبلة، وينوي الصلاة بقلبه.', P('stand'), ''),
    ('٢', 'تكبيرة الإحرام', 'يرفع يديه حذو منكبيه ويقول: «الله أكبر».', P('takbir'), ''),
    ('٣', 'القيام والقراءة', 'يضع يده اليمنى على اليسرى على صدره، ويقرأ الفاتحة وما تيسّر من القرآن.', P('qiyam'), ''),
    ('٤', 'الركوع', 'يكبّر ويركع، ويجعل ظهره مستوياً ويديه على ركبتيه ويقول: «سبحان ربي العظيم».', P('ruku'), ''),
    ('٥', 'الرفع من الركوع', 'يرفع ويقول: «سمع الله لمن حمده»، فإذا استوى قائماً قال: «ربنا ولك الحمد».', P('itidal'), ''),
    ('٦', 'السجود', 'يكبّر ويسجد على جبهته وأنفه وكفيه وركبتيه وأطراف قدميه ويقول: «سبحان ربي الأعلى».', P('sujud'), ''),
    ('٧', 'الجلوس بين السجدتين', 'يكبّر ويجلس مطمئناً ويقول: «رب اغفر لي».', P('sit'), ''),
    ('٨', 'السجدة الثانية', 'يكبّر ويسجد كالسجدة الأولى، ثم يقوم للركعة التالية ويصنع فيها مثل ذلك.', P('sujud'), ''),
    ('٩', 'التشهد', 'يجلس بعد كل ركعتين ويقرأ التشهد، وفي التشهد الأخير يصلي على النبي ﷺ.', P('sit'), ''),
    ('١٠', 'التسليم', 'يلتفت عن يمينه ويقول: «السلام عليكم ورحمة الله»، ثم عن يساره كذلك.', P('salam'), ''),
], 'من حديث المسيء صلاته رواه البخاري (٧٥٧)، والتسبيح في الركوع والسجود رواه مسلم (٧٧٢)، و«رب اغفر لي» رواه أبو داود (٨٧٤). وتُراجع اللجنة العلمية الشرح.')

PAGES = {'umrah': UMRAH, 'hajj': HAJJ, 'wudu': WUDU, 'salah': SALAH}

if __name__ == '__main__':
    from PIL import Image
    tmp = pathlib.Path('/tmp/learn_steps'); tmp.mkdir(exist_ok=True)
    for k, (t, sub, steps, foot) in PAGES.items():
        svg, H = page(t, sub, steps, foot)
        (tmp / f'{k}.html').write_text(f'''<html><head><meta charset="utf-8"><style>@font-face{{font-family:C;src:url(file://{FONTS}/Cairo-Black.ttf)}}
@font-face{{font-family:N;src:url(file://{FONTS}/NotoNaskhArabic-Bold.ttf)}}@font-face{{font-family:A;src:url(file://{FONTS}/Amiri-Bold.ttf)}}
body{{margin:0}}</style></head><body>{svg}</body></html>''', encoding='utf-8')
        png = tmp / f'{k}.png'
        subprocess.run(['google-chrome', '--headless=new', '--no-sandbox', '--disable-gpu', '--hide-scrollbars',
                        f'--window-size={W},{H}', f'--screenshot={png}', f'file://{tmp}/{k}.html'], capture_output=True)
        Image.open(png).convert('RGB').save(OUT / f'{k}.jpg', quality=85, optimize=True)
        print(k, H)


# ===== أمر المالك (٢ يناير ٢٠٢٧ ٢:٠٤ م): «اضف ادعية الحج والعمرة وادعية مأثورة عن النبي ﷺ في العمرة والحج» =====
# النصوص منقولة بحروفها من الصحيحين والسنن والقرآن، ومع كل دعاء مصدره. لا يُؤلَّف شيء.
DUAS = [
    ('عند الخروج للسفر', 'اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ، سُبْحَانَ الَّذِي سَخَّرَ لَنَا هَذَا وَمَا كُنَّا لَهُ مُقْرِنِينَ، وَإِنَّا إِلَى رَبِّنَا لَمُنْقَلِبُونَ، اللَّهُمَّ إِنَّا نَسْأَلُكَ فِي سَفَرِنَا هَذَا الْبِرَّ وَالتَّقْوَى، وَمِنَ الْعَمَلِ مَا تَرْضَى', 'رواه مسلم (١٣٤٢)'),
    ('التلبية بعد الإحرام', 'لَبَّيْكَ اللَّهُمَّ لَبَّيْكَ، لَبَّيْكَ لَا شَرِيكَ لَكَ لَبَّيْكَ، إِنَّ الْحَمْدَ وَالنِّعْمَةَ لَكَ وَالْمُلْكَ، لَا شَرِيكَ لَكَ', 'رواه البخاري (١٥٤٩) ومسلم (١١٨٤)'),
    ('الاشتراط لمن خاف ألّا يُتمّ', 'اللَّهُمَّ مَحِلِّي حَيْثُ حَبَسْتَنِي', 'رواه البخاري (٥٠٨٩) ومسلم (١٢٠٧)'),
    ('عند دخول المسجد الحرام', 'اللَّهُمَّ افْتَحْ لِي أَبْوَابَ رَحْمَتِكَ', 'رواه مسلم (٧١٣)'),
    ('عند الحجر الأسود في كل شوط', 'اللَّهُ أَكْبَرُ', 'رواه البخاري (١٦١٣)'),
    ('بين الركن اليماني والحجر الأسود', 'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ', 'رواه أبو داود (١٨٩٢)'),
    ('عند مقام إبراهيم', '﴿وَاتَّخِذُوا مِن مَّقَامِ إِبْرَاهِيمَ مُصَلًّى﴾ ويقرأ في الركعتين: ﴿قُلْ يَا أَيُّهَا الْكَافِرُونَ﴾ و﴿قُلْ هُوَ اللَّهُ أَحَدٌ﴾', 'رواه مسلم (١٢١٨)'),
    ('عند الصعود على الصفا', '﴿إِنَّ الصَّفَا وَالْمَرْوَةَ مِن شَعَائِرِ اللَّهِ﴾ أَبْدَأُ بِمَا بَدَأَ اللَّهُ بِهِ', 'رواه مسلم (١٢١٨)'),
    ('على الصفا وعلى المروة', 'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ، أَنْجَزَ وَعْدَهُ، وَنَصَرَ عَبْدَهُ، وَهَزَمَ الْأَحْزَابَ وَحْدَهُ', 'رواه مسلم (١٢١٨) — يقوله ثلاث مرات ويدعو بينها'),
    ('يوم عرفة', 'خَيْرُ الدُّعَاءِ دُعَاءُ يَوْمِ عَرَفَةَ، وَخَيْرُ مَا قُلْتُ أَنَا وَالنَّبِيُّونَ مِنْ قَبْلِي: لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ', 'رواه الترمذي (٣٥٨٥)'),
    ('عند المشعر الحرام بمزدلفة', '﴿فَإِذَا أَفَضْتُم مِّنْ عَرَفَاتٍ فَاذْكُرُوا اللَّهَ عِندَ الْمَشْعَرِ الْحَرَامِ﴾', 'البقرة: ١٩٨ — وفي صحيح مسلم (١٢١٨): استقبل القبلة فدعاه وكبّره وهلّله ووحّده'),
    ('عند رمي الجمرات', 'اللَّهُ أَكْبَرُ — مع كل حصاة', 'رواه البخاري (١٧٥١) — ويقف بعد الصغرى والوسطى مستقبل القبلة رافعاً يديه يدعو طويلاً'),
    ('عند ذبح الهدي', 'بِسْمِ اللَّهِ وَاللَّهُ أَكْبَرُ', 'رواه مسلم (١٩٦٦)'),
    ('دعاء إبراهيم عليه السلام عند البيت', '﴿رَبَّنَا تَقَبَّلْ مِنَّا إِنَّكَ أَنتَ السَّمِيعُ الْعَلِيمُ﴾', 'البقرة: ١٢٧'),
    ('عند الرجوع من الحج أو العمرة', 'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ، آيِبُونَ تَائِبُونَ عَابِدُونَ سَاجِدُونَ لِرَبِّنَا حَامِدُونَ، صَدَقَ اللَّهُ وَعْدَهُ، وَنَصَرَ عَبْدَهُ، وَهَزَمَ الْأَحْزَابَ وَحْدَهُ', 'رواه البخاري (١٧٩٧) — يكبّر على كل مرتفع ثلاثاً ثم يقوله'),
]


def duas_page():
    rows, y = [], 250
    for i, (h, t, src) in enumerate(DUAS):
        lines = wrap(t, 36)
        sl = wrap(src, 48)
        hh = 110 + len(lines) * 62 + len(sl) * 38 + 30
        rows.append(f'<rect x="30" y="{y}" width="{W - 60}" height="{hh - 20}" rx="30" fill="#fffbef" stroke="{GOLD}" stroke-width="4"/>')
        rows.append(f'<circle cx="{W - 85}" cy="{y + 55}" r="32" fill="{RED}" stroke="#fff" stroke-width="4"/>'
                    f'<text x="{W - 85}" y="{y + 67}" font-family="C" font-size="32" direction="rtl" text-anchor="middle" fill="#fff">{"٠١٢٣٤٥٦٧٨٩"[(i + 1) // 10] if i >= 9 else ""}{"٠١٢٣٤٥٦٧٨٩"[(i + 1) % 10]}</text>')
        rows.append(f'<text x="{W - 135}" y="{y + 70}" font-family="C" font-size="38" direction="rtl" text-anchor="start" fill="{DGREEN}">{e(h)}</text>')
        for j, ln in enumerate(lines):
            rows.append(f'<text x="{W - 70}" y="{y + 140 + j * 62}" font-family="A" font-size="44" direction="rtl" text-anchor="start" fill="{INK}">{e(ln)}</text>')
        for j, ln in enumerate(sl):
            rows.append(f'<text x="{W - 70}" y="{y + 140 + len(lines) * 62 + j * 38}" font-family="N" font-size="27" direction="rtl" text-anchor="start" fill="#8a6d2a">{e(ln)}</text>')
        y += hh
    rows.append(f'<text x="{W / 2}" y="{y + 40}" font-family="N" font-size="26" direction="rtl" text-anchor="middle" fill="#6b5a35">الأدعية منقولة بنصها من مصادرها، وتُراجعها اللجنة العلمية.</text>')
    H = y + 80
    head = (f'<rect width="{W}" height="{H}" fill="{SAND}"/><rect width="{W}" height="200" fill="{DGREEN}"/>'
            f'<text x="{W / 2}" y="105" font-family="C" font-size="60" direction="rtl" text-anchor="middle" fill="#fff">أدعية الحج والعمرة</text>'
            f'<text x="{W / 2}" y="165" font-family="N" font-size="32" direction="rtl" text-anchor="middle" fill="#f3d98a">المأثورة عن النبي ﷺ في مواضعها</text>')
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">{head}{"".join(rows)}</svg>', H


if __name__ == '__main__':
    from PIL import Image
    tmp = pathlib.Path('/tmp/learn_steps')
    svg, H = duas_page()
    (tmp / 'duas.html').write_text(f'''<html><head><meta charset="utf-8"><style>@font-face{{font-family:C;src:url(file://{FONTS}/Cairo-Black.ttf)}}
@font-face{{font-family:N;src:url(file://{FONTS}/NotoNaskhArabic-Bold.ttf)}}@font-face{{font-family:A;src:url(file://{FONTS}/Amiri-Bold.ttf)}}
body{{margin:0}}</style></head><body>{svg}</body></html>''', encoding='utf-8')
    subprocess.run(['google-chrome', '--headless=new', '--no-sandbox', '--disable-gpu', '--hide-scrollbars',
                    f'--window-size={W},{H}', f'--screenshot={tmp}/duas.png', f'file://{tmp}/duas.html'], capture_output=True)
    Image.open(tmp / 'duas.png').convert('RGB').save(ROOT / 'assets/learn/posters/hajj_duas.jpg', quality=85, optimize=True)
    print('duas', H)
