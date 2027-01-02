# أمر المالك (٢ يناير ٢٠٢٧ ٣:٣٣ م «تمام اكمل»): ملصقات مصوّرة بأسلوب عيّنة العمرة — الحج، الوضوء، الصلاة، زيارة المدينة.
# كلها رسم متجهي مرسوم هنا (لا صور من الإنترنت)، والأشخاص بلا ملامح. الناتج: assets/learn/posters/<name>.jpg
# التشغيل: python3 tools/posters.py
import math, pathlib, subprocess, sys
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from umrah_poster import kaaba, pilgrim, tile, wrap, DG, G, GOLD, CREAM, INK, SKIN, STEPS as UMRAH_STEPS, scene as umrah_scene

ROOT = pathlib.Path(__file__).resolve().parent.parent
F = ROOT / 'assets/fonts'
OUT = ROOT / 'assets/learn/posters'
OUT.mkdir(parents=True, exist_ok=True)
W = 1080
BLUE, TEAL = '#2f8bd6', '#1f8f8a'
AR = '٠١٢٣٤٥٦٧٨٩'


def an(n):
    return ''.join(AR[int(c)] for c in str(n))


def sky(x, y, w, h, night=False):
    top = '#24335c' if night else 'url(#sky)'
    return (f'<rect x="{x}" y="{y}" width="{w}" height="{h * .58}" fill="{top}"/>'
            f'<rect x="{x}" y="{y + h * .58}" width="{w}" height="{h * .42}" fill="{"#3a4470" if night else "#efe4cc"}"/>')


# ---------- الحج ----------
def tent(x, y, s=1):
    return f'<path d="M{x - 40 * s},{y} L{x},{y - 50 * s} L{x + 40 * s},{y}Z" fill="#fff" stroke="#c9c2b1" stroke-width="3"/><path d="M{x},{y - 50 * s} L{x},{y}" stroke="#ddd" stroke-width="2"/>'


def hands_up(x, y, s=1):
    return (pilgrim(x, y, s).replace(f'<path d="M-22,-30 L-30,20 M22,-30 L30,20" stroke="{SKIN}"', f'<path d="M-22,-34 L-34,-80 M22,-34 L34,-80" stroke="{SKIN}"'))


def hajj_scene(k, x, y, w, h):
    cx, cy = x + w / 2, y + h / 2
    if k == 1:
        return umrah_scene(1, x, y, w, h)
    if k == 2:
        t = ''.join(tent(x + 30 + (i % 5) * 60 + (30 if i // 5 % 2 else 0), y + 120 + (i // 5) * 45, .9) for i in range(15))
        return sky(x, y, w, h) + f'<path d="M{x},{y + 110} Q{x + 80},{y + 40} {x + 160},{y + 100} Q{x + 230},{y + 30} {x + w},{y + 95} L{x + w},{y + 130} L{x},{y + 130}Z" fill="#b99b72"/>' + t
    if k == 3:
        return (sky(x, y, w, h) + f'<circle cx="{x + w - 50}" cy="{y + 45}" r="24" fill="#f5c24a"/>'
                f'<path d="M{cx - 110},{cy + 40} L{cx - 10},{cy - 70} L{cx + 90},{cy + 40}Z" fill="#b08d62"/>'
                f'<rect x="{cx - 16}" y="{cy - 92}" width="12" height="34" fill="#fff"/>' + hands_up(cx - 60, cy + 60, .7) + hands_up(cx + 60, cy + 70, .7))
    if k == 4:
        st = ''.join(f'<circle cx="{x + 20 + (i * 53) % (w - 40)}" cy="{y + 15 + (i * 29) % 90}" r="2.5" fill="#fff"/>' for i in range(18))
        pb = ''.join(f'<circle cx="{cx - 60 + i * 20}" cy="{cy + 85}" r="8" fill="#9a958a"/>' for i in range(7))
        return (sky(x, y, w, h, True) + st + f'<path d="M{x + w - 80},{y + 40} a28,28 0 1 0 18,46 a22,22 0 1 1 -18,-46z" fill="#f5d77a"/>'
                + pilgrim(cx - 40, cy + 35, .8) + pb)
    if k in (5, 9):
        cols = [cx] if k == 5 else [cx - 80, cx, cx + 80]
        p = ''.join(f'<rect x="{c - 22}" y="{cy - 60}" width="44" height="120" rx="10" fill="#d9d2c2" stroke="#8a806c" stroke-width="3"/>'
                    f'<ellipse cx="{c}" cy="{cy + 62}" rx="48" ry="14" fill="#cfc6b2"/>' for c in cols)
        thrower = pilgrim(cx + (100 if k == 5 else 0), cy + 60, .6).replace(f'M22,-30 L30,20', 'M22,-30 L40,-70')
        arc = f'<path d="M{cx + 80},{cy - 20} q-30,-40 -60,-10" fill="none" stroke="{GOLD}" stroke-width="4" stroke-dasharray="6 6"/>' if k == 5 else ''
        return sky(x, y, w, h) + p + (thrower if k == 5 else '') + arc + (f'<text x="{cx}" y="{y + 40}" font-family="C" font-size="17" text-anchor="middle" direction="rtl" fill="{DG}">الصغرى ← الوسطى ← العقبة</text>' if k == 9 else '')
    if k == 6:
        return (sky(x, y, w, h) + f'<g transform="translate({cx},{cy + 20})"><ellipse cx="0" cy="0" rx="85" ry="52" fill="#f4f1ea" stroke="#bdb6a6" stroke-width="4"/>'
                + ''.join(f'<circle cx="{-60 + (i % 6) * 24}" cy="{-30 + (i // 6) * 22}" r="12" fill="#fff"/>' for i in range(18))
                + '<ellipse cx="-92" cy="-30" rx="26" ry="20" fill="#3b3b3b"/><ellipse cx="-100" cy="-44" rx="10" ry="5" fill="#3b3b3b"/>'
                + ''.join(f'<rect x="{-55 + i * 32}" y="40" width="11" height="48" fill="#3b3b3b"/>' for i in range(4)) + '</g>')
    if k == 7:
        return umrah_scene(5, x, y, w, h)
    if k == 8:
        return umrah_scene(2, x, y, w, h)
    if k == 10:
        bag = f'<rect x="{cx + 70}" y="{cy + 20}" width="50" height="70" rx="8" fill="#8a5a3a"/><rect x="{cx + 85}" y="{cy + 5}" width="20" height="16" rx="4" fill="none" stroke="#8a5a3a" stroke-width="5"/>'
        return sky(x, y, w, h) + kaaba(cx - 50, cy - 5, .6) + pilgrim(cx + 40, cy + 40, .7, back=True) + bag
    return ''


HAJJ = [
    (1, 'الإحرام بالحج', 'يُحرم المتمتع من مكانه بمكة ويقول: «لبيك حجاً» ثم يتوجه إلى منى', '٨ ذي الحجة'),
    (2, 'المبيت بمنى', 'يصلي الظهر والعصر والمغرب والعشاء والفجر، كل صلاة في وقتها قصراً', 'يوم التروية'),
    (3, 'الوقوف بعرفة', 'يجمع الظهر والعصر قصراً، ويكثر الدعاء حتى غروب الشمس', '٩ ذي الحجة'),
    (4, 'المبيت بمزدلفة', 'يجمع المغرب والعشاء، ويبيت حتى يصلي الفجر، ويذكر الله', 'ليلة العاشر'),
    (5, 'رمي جمرة العقبة', 'سبع حصيات يكبّر مع كل حصاة', '١٠ ذي الحجة'),
    (6, 'ذبح الهدي', 'يذبح المتمتع والقارن هديه ويقول: «بسم الله والله أكبر»', 'يوم النحر'),
    (7, 'الحلق أو التقصير', 'يحلق الرجل أو يقصّر، وتقصّر المرأة قدر أنملة، فيتحلل التحلل الأول', 'يوم النحر'),
    (8, 'طواف الإفاضة والسعي', 'يطوف بالبيت سبعاً، ويسعى المتمتع بين الصفا والمروة', 'يوم النحر أو بعده'),
    (9, 'رمي الجمرات الثلاث', 'يبيت بمنى ويرمي كل يوم بعد الزوال: الصغرى ثم الوسطى ثم العقبة', '١١ و١٢ و١٣'),
    (10, 'طواف الوداع', 'إذا أراد السفر طاف بالبيت سبعاً، ليكون آخر عهده بالبيت', 'عند السفر'),
]


# ---------- الوضوء: نصف شخص أمامي بلا ملامح ----------
def bust(cx, cy, hl=(), act=''):
    c = lambda p: BLUE if p in hl else '#2f3d37'
    s = [f'<path d="M{cx - 80},{cy + 130} Q{cx - 80},{cy + 30} {cx},{cy + 25} Q{cx + 80},{cy + 30} {cx + 80},{cy + 130}Z" fill="#fff" stroke="#cfd8d4" stroke-width="3"/>',
         f'<circle cx="{cx}" cy="{cy - 25}" r="42" fill="{BLUE if "face" in hl else SKIN}"/>',
         f'<path d="M{cx - 42},{cy - 30} Q{cx},{cy - 90} {cx + 42},{cy - 30} Q{cx + 30},{cy - 62} {cx},{cy - 64} Q{cx - 30},{cy - 62} {cx - 42},{cy - 30}Z" fill="{BLUE if "head" in hl else "#3a2a1e"}"/>']
    if 'ears' in hl:
        s.append(f'<circle cx="{cx - 43}" cy="{cy - 22}" r="11" fill="{BLUE}"/><circle cx="{cx + 43}" cy="{cy - 22}" r="11" fill="{BLUE}"/>')
    if 'mouth' in hl:
        s.append(f'<rect x="{cx - 14}" y="{cy - 10}" width="28" height="10" rx="5" fill="{BLUE}" stroke="#fff" stroke-width="2"/><circle cx="{cx}" cy="{cy - 25}" r="6" fill="{BLUE}"/>')
    # الذراعان حسب الحركة
    arm = {'hands': [(-60, 60, -30, 110), (60, 60, 30, 110)], 'arms': [(-70, 60, -100, 110), (70, 60, 40, 60)],
           'face': [(-60, 60, -30, -20), (60, 60, 30, -20)], 'head': [(-60, 60, -25, -70), (60, 60, 25, -70)],
           'ears': [(-60, 60, -46, -20), (60, 60, 46, -20)], 'mouth': [(-60, 60, -10, 5), (60, 60, 50, 120)]}.get(act, [(-60, 60, -70, 125), (60, 60, 70, 125)])
    for ax, ay, hx, hy in arm:
        col = BLUE if ('arms' in hl or 'hands' in hl) and act in ('hands', 'arms') else SKIN
        s.append(f'<path d="M{cx + ax},{cy + ay} L{cx + hx},{cy + hy}" stroke="{col}" stroke-width="22" stroke-linecap="round"/>')
        s.append(f'<circle cx="{cx + hx}" cy="{cy + hy}" r="15" fill="{BLUE if "hands" in hl else SKIN}"/>')
    return ''.join(s)


def drops(x, y, n=4):
    return ''.join(f'<path d="M{x + i * 20},{y + (i % 2) * 22} q-8,13 0,18 q8,-5 0,-18z" fill="{BLUE}" opacity=".85"/>' for i in range(n))


def tap(x, y):
    return f'<rect x="{x - 60}" y="{y}" width="70" height="18" rx="8" fill="#a9b4b8"/><rect x="{x - 8}" y="{y}" width="18" height="40" rx="6" fill="#a9b4b8"/><path d="M{x + 1},{y + 40} L{x + 1},{y + 150}" stroke="{BLUE}" stroke-width="8" opacity=".55"/>'


def wudu_scene(k, x, y, w, h):
    cx, cy = x + w / 2, y + h / 2 + 10
    bg = f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#dff1ee"/><circle cx="{cx}" cy="{cy}" r="115" fill="#c4e6e1"/>'
    if k == 1:
        return bg + f'<text x="{cx}" y="{cy + 5}" font-family="A" font-size="64" text-anchor="middle" direction="rtl" fill="{DG}">بِسْمِ اللَّهِ</text>'
    if k == 9:
        return bg + bust(cx, cy + 10).replace(f'L{cx + 70},{cy + 10 + 125}', f'L{cx + 55},{cy + 10 - 60}') + f'<circle cx="{cx + 55}" cy="{cy - 50}" r="15" fill="{SKIN}"/><rect x="{cx + 50}" y="{cy - 95}" width="10" height="40" rx="5" fill="{SKIN}"/>'
    m = {2: ({'hands'}, 'hands'), 3: ({'mouth'}, 'mouth'), 4: ({'face'}, 'face'), 5: ({'arms', 'hands'}, 'arms'), 6: ({'head'}, 'head'), 7: ({'ears'}, 'ears')}
    if k in m:
        hl, act = m[k]
        extra = tap(cx - 20, y + 10) if k == 2 else ''
        return bg + extra + bust(cx, cy + 10, hl, act) + drops(x + w - 80, y + 30)
    if k == 8:
        foot = f'<path d="M{cx - 90},{cy + 40} L{cx + 40},{cy + 40} Q{cx + 95},{cy + 45} {cx + 90},{cy + 80} L{cx - 90},{cy + 80}Z" fill="{SKIN}"/><path d="M{cx - 90},{cy - 60} L{cx - 90},{cy + 45} L{cx - 45},{cy + 45} L{cx - 45},{cy - 60}Z" fill="{SKIN}"/>'
        return bg + tap(cx + 40, y + 5) + foot + f'<path d="M{cx - 100},{cy + 80} L{cx + 95},{cy + 80} L{cx + 95},{cy + 30} L{cx - 45},{cy + 30} L{cx - 45},{cy + 5} L{cx - 100},{cy + 5}Z" fill="{BLUE}" opacity=".45"/>' + drops(x + 30, y + 40)
    return bg


WUDU = [
    (1, 'النية والتسمية', 'ينوي بقلبه ويقول: «بسم الله»', 'النية في القلب'),
    (2, 'غسل الكفين', 'يغسل كفيه ويخلّل أصابعه', 'ثلاثاً'),
    (3, 'المضمضة والاستنشاق', 'يتمضمض ويستنشق ويستنثر من كفّ واحدة', 'ثلاثاً'),
    (4, 'غسل الوجه', 'من منابت الشعر إلى أسفل اللحية، ومن الأذن إلى الأذن', 'ثلاثاً'),
    (5, 'غسل اليدين', 'إلى المرفقين، يبدأ باليمنى ثم اليسرى', 'ثلاثاً'),
    (6, 'مسح الرأس', 'يبدأ بمقدّمه إلى قفاه ثم يردّ يديه إلى حيث بدأ', 'مرة واحدة'),
    (7, 'مسح الأذنين', 'ظاهرهما وباطنهما', 'مرة واحدة'),
    (8, 'غسل الرجلين', 'إلى الكعبين، يبدأ باليمنى ثم اليسرى', 'ثلاثاً'),
    (9, 'الدعاء بعده', '«أشهد أن لا إله إلا الله وحده لا شريك له، وأشهد أن محمداً عبده ورسوله»', 'مسلم ٢٣٤'),
]


# ---------- الصلاة: مصلٍّ بثوب أبيض على سجادة ----------
def L(pts, w, c):
    d = 'M' + ' L'.join(f'{a},{b}' for a, b in pts)
    return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'


def body(segs, head, hands=()):
    """كل قطعة تُرسم بحدّ رمادي ثم أبيض (ثوب)، والرأس بلون البشرة مع طاقية بيضاء"""
    out = ''.join(L(p, w + 7, '#b9b2a2') for p, w in segs) + ''.join(L(p, w, '#fff') for p, w in segs)
    hx, hy = head
    out += f'<circle cx="{hx}" cy="{hy}" r="24" fill="{SKIN}"/><path d="M{hx - 24},{hy - 4} a24,24 0 0 1 48,0z" fill="#fff" stroke="#b9b2a2" stroke-width="2"/>'
    out += ''.join(f'<circle cx="{a}" cy="{b}" r="10" fill="{SKIN}"/>' for a, b in hands)
    return out


def prayer(p, cx, b):
    if p in ('stand', 'takbir', 'qiyam', 'itidal'):
        segs = [([(cx, b - 10), (cx, b - 175)], 46)]
        head = (cx, b - 205)
        if p == 'takbir':
            segs += [([(cx - 8, b - 160), (cx - 30, b - 150), (cx - 28, b - 200)], 14)]; hands = [(cx - 28, b - 204)]
        elif p == 'qiyam':
            segs += [([(cx - 6, b - 160), (cx - 30, b - 125), (cx - 8, b - 122)], 14)]; hands = [(cx - 8, b - 122)]
        else:
            segs += [([(cx - 6, b - 160), (cx - 12, b - 90)], 14)]; hands = [(cx - 12, b - 86)]
        return body(segs, head, hands) + f'<rect x="{cx - 14}" y="{b - 12}" width="32" height="10" rx="5" fill="{SKIN}"/>'
    if p == 'ruku':
        return body([([(cx + 40, b - 5), (cx + 40, b - 100)], 34), ([(cx + 40, b - 100), (cx - 60, b - 108)], 40), ([(cx - 45, b - 100), (cx + 30, b - 60)], 13)],
                    (cx - 90, b - 110), [(cx + 30, b - 58)])
    if p == 'sujud':
        return body([([(cx + 90, b - 8), (cx + 35, b - 10), (cx + 55, b - 70)], 30), ([(cx + 55, b - 70), (cx - 30, b - 35)], 40), ([(cx - 30, b - 35), (cx - 40, b - 10)], 13)],
                    (cx - 62, b - 24), [(cx - 44, b - 8)])
    if p in ('sit', 'salam'):
        out = body([([(cx + 60, b - 10), (cx - 35, b - 12), (cx + 30, b - 40)], 30), ([(cx + 30, b - 40), (cx + 30, b - 130)], 42), ([(cx + 30, b - 110), (cx - 20, b - 45)], 13)],
                   (cx + 30, b - 162), [(cx - 22, b - 44)])
        if p == 'salam':
            out += f'<path d="M{cx + 70},{b - 190} q30,-12 45,12" fill="none" stroke="{GOLD}" stroke-width="6" marker-end="url(#ar)"/><path d="M{cx - 10},{b - 190} q-30,-12 -45,12" fill="none" stroke="{GOLD}" stroke-width="6" marker-end="url(#ar)"/>'
        return out
    return ''


def salah_scene(k, x, y, w, h):
    cx, b = x + w / 2, y + h - 30
    bg = (f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#f1e9d6"/><path d="M{x},{y + 40} L{x + w},{y + 40}" stroke="#e2d6bb" stroke-width="3"/>'
          f'<rect x="{x + 20}" y="{b - 12}" width="{w - 40}" height="34" rx="6" fill="#1f7a48"/><rect x="{x + 28}" y="{b - 6}" width="{w - 56}" height="22" rx="4" fill="none" stroke="{GOLD}" stroke-width="3"/>'
          f'<path d="M{x + 20},{y + 60} l30,-10 l0,20z" fill="{GOLD}"/><text x="{x + 60}" y="{y + 68}" font-family="N" font-size="18" direction="rtl" text-anchor="end" fill="#8a6d2a">القبلة</text>')
    p = {1: 'stand', 2: 'takbir', 3: 'qiyam', 4: 'ruku', 5: 'itidal', 6: 'sujud', 7: 'sit', 8: 'sujud', 9: 'sit', 10: 'salam'}[k]
    return bg + prayer(p, cx + (20 if p in ('ruku', 'sujud') else 0), b - 2)


SALAH = [
    (1, 'استقبال القبلة', 'يقف متجهاً إلى القبلة وينوي الصلاة بقلبه', 'النية'),
    (2, 'تكبيرة الإحرام', 'يرفع يديه حذو منكبيه ويقول: «الله أكبر»', 'الله أكبر'),
    (3, 'القيام والقراءة', 'يضع اليمنى على اليسرى، ويقرأ الفاتحة وما تيسّر', 'الفاتحة'),
    (4, 'الركوع', 'ظهره مستوٍ ويداه على ركبتيه: «سبحان ربي العظيم»', 'مسلم ٧٧٢'),
    (5, 'الرفع من الركوع', '«سمع الله لمن حمده»، ثم: «ربنا ولك الحمد»', 'الاعتدال'),
    (6, 'السجود', 'على الجبهة والأنف والكفين والركبتين والقدمين: «سبحان ربي الأعلى»', 'مسلم ٧٧٢'),
    (7, 'الجلوس بين السجدتين', 'يجلس مطمئناً ويقول: «رب اغفر لي»', 'أبو داود ٨٧٤'),
    (8, 'السجدة الثانية', 'يسجد كالأولى، ثم يقوم للركعة التالية', 'ثم يقوم'),
    (9, 'التشهد', 'يجلس بعد كل ركعتين ويتشهد، ويصلي على النبي ﷺ في الأخير', 'التشهد'),
    (10, 'التسليم', '«السلام عليكم ورحمة الله» عن يمينه ثم عن يساره', 'البخاري ٧٥٧'),
]


# ---------- المدينة ----------
def green_dome(cx, cy, s=1):
    return (f'<g transform="translate({cx},{cy}) scale({s})"><rect x="-120" y="0" width="240" height="70" fill="#f1e6cf"/>'
            + ''.join(f'<path d="M{-110 + i * 44},70 v-30 a18,18 0 0 1 36,0 v30" fill="#e3d3b1"/>' for i in range(5))
            + '<rect x="-34" y="-20" width="68" height="22" fill="#e9dcc0"/><path d="M-38,-20 a38,48 0 0 1 76,0z" fill="#1f9a55"/><rect x="-2" y="-84" width="4" height="18" fill="#c9962b"/>'
            + '<rect x="130" y="-90" width="20" height="160" fill="#f1e6cf"/><path d="M128,-90 l12,-34 l12,34z" fill="#c9962b"/></g>')


def madinah_scene(k, x, y, w, h):
    cx, cy = x + w / 2, y + h / 2
    if k == 1:
        return sky(x, y, w, h) + green_dome(cx - 20, cy, .9) + ''.join(f'<circle cx="{x + 20 + i * 28}" cy="{y + h - 22}" r="6" fill="#fff" stroke="#d6cfbf"/>' for i in range(10))
    if k == 2:
        cols = ''.join(f'<rect x="{x + 30 + i * 60}" y="{y + 20}" width="20" height="{h - 60}" fill="#fff" stroke="#d8c7a0"/><rect x="{x + 26 + i * 60}" y="{y + 60}" width="28" height="12" fill="{GOLD}"/>' for i in range(5))
        return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#f3ead4"/>' + cols + f'<rect x="{x}" y="{y + h - 50}" width="{w}" height="50" fill="#2a8a52"/>' + \
            ''.join(f'<path d="M{x + 10 + i * 40},{y + h - 40} q15,-18 30,0" fill="none" stroke="#9fd4b3" stroke-width="3"/>' for i in range(7))
    if k == 3:
        grille = ''.join(f'<circle cx="{cx - 100 + (i % 9) * 25}" cy="{y + 50 + (i // 9) * 25}" r="9" fill="none" stroke="{GOLD}" stroke-width="3"/>' for i in range(45))
        return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#f3ead4"/><rect x="{cx - 120}" y="{y + 30}" width="240" height="140" fill="#1f7a48"/>' + grille + pilgrim(cx, y + h - 30, .6, back=True).replace('#f7f7f2', '#fff')
    if k == 4:
        graves = ''.join(f'<ellipse cx="{x + 30 + (i % 6) * 48}" cy="{y + 140 + (i // 6) * 30}" rx="16" ry="6" fill="#cdbf9f"/><rect x="{x + 27 + (i % 6) * 48}" y="{y + 126 + (i // 6) * 30}" width="6" height="14" fill="#a99a78"/>' for i in range(18))
        palm = f'<path d="M{x + w - 50},{y + h} L{x + w - 45},{y + 70}" stroke="#7a5a3a" stroke-width="10"/>' + ''.join(f'<path d="M{x + w - 45},{y + 70} q{a},{-20} {a * 2},10" fill="none" stroke="#2e7d46" stroke-width="8"/>' for a in (-30, -15, 15, 30))
        return sky(x, y, w, h) + f'<rect x="{x}" y="{y + 110}" width="{w}" height="6" fill="#c9b58c"/>' + graves + palm
    if k == 5:
        m = ''.join(f'<rect x="{cx + dx}" y="{cy - 80}" width="16" height="130" fill="#fff" stroke="#d8c7a0"/><path d="M{cx + dx - 2},{cy - 80} l10,-26 l10,26z" fill="#fff" stroke="#d8c7a0"/>' for dx in (-118, 102))
        d = ''.join(f'<path d="M{cx + dx - 26},{cy} a26,30 0 0 1 52,0z" fill="#fff" stroke="#d8c7a0" stroke-width="2"/>' for dx in (-50, 0, 50))
        return sky(x, y, w, h) + m + f'<rect x="{cx - 100}" y="{cy}" width="200" height="60" fill="#fff" stroke="#d8c7a0" stroke-width="2"/>' + d + \
            ''.join(f'<path d="M{cx - 85 + i * 34},{cy + 60} v-28 a10,10 0 0 1 20,0 v28" fill="#e3d3b1"/>' for i in range(6))
    if k == 6:
        return (sky(x, y, w, h) + f'<path d="M{x},{cy + 20} Q{x + 50},{y + 20} {x + 120},{cy - 30} Q{cx},{y + 10} {x + w - 60},{cy - 20} Q{x + w - 20},{cy} {x + w},{cy + 10} L{x + w},{cy + 40} L{x},{cy + 40}Z" fill="#a8644a"/>'
                f'<ellipse cx="{cx + 20}" cy="{cy + 50}" rx="40" ry="18" fill="#b99b72"/><rect x="{x + 30}" y="{cy + 60}" width="120" height="40" fill="none" stroke="#8a806c" stroke-width="4"/>'
                + ''.join(f'<rect x="{x + 40 + i * 20}" y="{cy + 75}" width="8" height="18" fill="#a99a78"/>' for i in range(5)))
    if k == 7:
        d = ''.join(f'<path d="M{cx + dx - 30},{cy} a30,34 0 0 1 60,0z" fill="#fff" stroke="#d8c7a0" stroke-width="2"/>' for dx in (-45, 45))
        return sky(x, y, w, h) + f'<rect x="{cx - 110}" y="{cy}" width="220" height="70" fill="#fff" stroke="#d8c7a0" stroke-width="2"/>' + d + \
            ''.join(f'<rect x="{cx + dx}" y="{cy - 70}" width="14" height="140" fill="#fff" stroke="#d8c7a0"/>' for dx in (-130, 116))
    return ''


MADINAH = [
    (1, 'المسجد النبوي', 'الصلاة فيه خير من ألف صلاة فيما سواه إلا المسجد الحرام. يقدّم رجله اليمنى ويقول: «اللهم افتح لي أبواب رحمتك»', 'البخاري ١١٩٠'),
    (2, 'الروضة الشريفة', 'ما بين بيت النبي ﷺ ومنبره روضة من رياض الجنة، يصلي فيها إن تيسّر', 'البخاري ١١٩٦'),
    (3, 'السلام على النبي ﷺ', 'يقف بأدب وخفض صوت ويقول: «السلام عليك يا رسول الله»، ثم يسلّم على أبي بكر وعمر رضي الله عنهما', 'بأدب وسكينة'),
    (4, 'بقيع الغرقد', 'مقبرة أهل المدينة، دُفن فيها كثير من الصحابة. يقول: «السلام عليكم أهل الديار من المؤمنين والمسلمين…»', 'مسلم ٩٧٥'),
    (5, 'مسجد قباء', 'أول مسجد أُسس على التقوى، من تطهّر في بيته ثم صلى فيه صلاة كان له كأجر عمرة', 'ابن ماجه ١٤١٢'),
    (6, 'جبل أُحد والشهداء', 'قال ﷺ: «هذا جبل يحبنا ونحبه»، وعنده قبور شهداء أحد وفيهم حمزة رضي الله عنه', 'البخاري ٤٤٢٢'),
    (7, 'مسجد القبلتين', 'المسجد الذي صُلّي فيه إلى بيت المقدس ثم تحوّل المصلّون إلى الكعبة', 'معلم تاريخي'),
]


def card(n, t, d, tag, x, y, scene, w=320, h=560):
    pw = min(280, max(170, 15 * len(tag) + 50))
    s = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="30" fill="#fff" stroke="#e3d6b6" stroke-width="3"/>',
         tile(x + 14, y + 14, w - 28, 250, scene(n, x + 14, y + 14, w - 28, 250)),
         f'<circle cx="{x + w / 2}" cy="{y + 268}" r="30" fill="{DG}" stroke="#fff" stroke-width="5"/>'
         f'<text x="{x + w / 2}" y="{y + 280}" font-family="C" font-size="30" text-anchor="middle" direction="rtl" fill="#fff">{an(n)}</text>',
         f'<text x="{x + w / 2}" y="{y + 343}" font-family="C" font-size="{34 if len(t) < 14 else (29 if len(t) < 17 else 26)}" text-anchor="middle" direction="rtl" fill="{DG}">{t}</text>']
    lines = wrap(d, 27)
    fs = 25 if len(lines) <= 4 else 22
    for i, ln in enumerate(lines[:6]):
        s.append(f'<text x="{x + w / 2}" y="{y + 390 + i * (fs + 11)}" font-family="N" font-size="{fs}" text-anchor="middle" direction="rtl" fill="{INK}">{ln}</text>')
    s.append(f'<rect x="{x + w / 2 - pw / 2}" y="{y + h - 60}" width="{pw}" height="42" rx="21" fill="{DG}"/>'
             f'<text x="{x + w / 2}" y="{y + h - 31}" font-family="C" font-size="21" text-anchor="middle" direction="rtl" fill="#fff">{tag}</text>')
    return ''.join(s)


def header(kind):
    if kind == 'hajj':
        art = (sky(0, 0, W, 520) + f'<path d="M0,330 Q200,170 380,300 Q560,120 760,290 Q930,190 1080,280 L1080,520 L0,520Z" fill="#b99b72"/>'
               + ''.join(tent(60 + (i % 12) * 85 + (40 if i // 12 % 2 else 0), 400 + (i // 12) * 50, 1.1) for i in range(36))
               + f'<path d="M480,300 L540,220 L600,300Z" fill="#9c7b55"/><rect x="534" y="200" width="12" height="28" fill="#fff"/>')
    elif kind == 'wudu':
        art = f'<rect width="{W}" height="520" fill="#dff1ee"/>' + ''.join(f'<circle cx="{100 + i * 110}" cy="{120 + (i % 3) * 40}" r="{30 + (i % 4) * 8}" fill="#c4e6e1"/>' for i in range(10)) + \
            tap(560, 60) + bust(540, 330, {'hands'}, 'hands') + drops(700, 140, 6)
    elif kind == 'salah':
        rows = ''.join(prayer(p, 160 + i * 190, 470) for i, p in enumerate(['stand', 'takbir', 'ruku', 'sujud', 'sit']))
        art = (f'<rect width="{W}" height="520" fill="#f3ead4"/>' + ''.join(f'<path d="M{40 + i * 200},260 v-120 a80,80 0 0 1 160,0 v120" fill="none" stroke="#e2d2ac" stroke-width="6"/>' for i in range(5))
               + f'<rect y="460" width="{W}" height="60" fill="#1f7a48"/>' + rows)
    else:
        art = sky(0, 0, W, 520) + f'<path d="M0,260 Q250,120 520,240 Q760,150 1080,230 L1080,520 L0,520Z" fill="#c9a98a" opacity=".6"/>' + green_dome(520, 330, 1.7)
    return art + f'<rect y="505" width="{W}" height="15" fill="{GOLD}"/>'


def poster(kind, title, sub, steps, scene, foot):
    rows = (len(steps) + 2) // 3
    ch = max(560, max(390 + len(wrap(st[2], 27)) * 33 + 90 for st in steps))
    H = 760 + rows * (ch + 20) + 110
    s = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">',
         f'''<defs><linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#bfe0f2"/><stop offset="1" stop-color="#f4efe2"/></linearGradient>
<marker id="ar" viewBox="0 0 10 10" refX="6" refY="5" markerWidth="4" markerHeight="4" orient="auto-start-reverse"><path d="M0,0 L10,5 L0,10z" fill="{G}"/></marker></defs>''',
         f'<rect width="{W}" height="{H}" fill="{CREAM}"/>', header(kind),
         f'<rect x="170" y="540" width="740" height="120" rx="30" fill="{DG}"/>'
         f'<text x="540" y="620" font-family="C" font-size="{62 if len(title) < 14 else 50}" text-anchor="middle" direction="rtl" fill="#fff">{title}</text>',
         f'<text x="540" y="715" font-family="C" font-size="34" text-anchor="middle" direction="rtl" fill="{GOLD}">{sub}</text>']
    for i, st in enumerate(steps):
        r, c = divmod(i, 3)
        left = len(steps) - r * 3
        n_in_row = min(3, left)
        off = (3 - n_in_row) * 172
        s.append(card(*st, W - 30 - 320 - c * 345 - off, 750 + r * (ch + 20), scene, h=ch))
    for j, ln in enumerate(wrap(foot, 60)):
        s.append(f'<text x="540" y="{H - 70 + j * 34}" font-family="N" font-size="24" text-anchor="middle" direction="rtl" fill="#6b5a35">{ln}</text>')
    s.append('</svg>')
    return ''.join(s), H


POSTERS = {
    'umrah': ('umrah', 'مناسك العمرة', 'خطوة بخطوة', UMRAH_STEPS, umrah_scene, 'الأدعية في صفحة «أدعية الحج والعمرة» مع مصادرها. وتُراجع اللجنة العلمية الشرح.'),
    'hajj': ('hajj', 'مناسك الحج', 'حج التمتع بالأيام: من ٨ إلى ١٣ ذي الحجة', HAJJ, hajj_scene, 'التكبير مع كل حصاة: البخاري (١٧٥١). خير الدعاء دعاء يوم عرفة: الترمذي (٣٥٨٥). وتُراجع اللجنة العلمية الشرح.'),
    'madinah': ('madinah', 'زيارة المدينة المنورة', 'المسجد النبوي ومعالم المدينة', MADINAH, madinah_scene, 'زيارة المسجد النبوي سنّة في أي وقت، وليست من أعمال الحج أو العمرة. وتُراجع اللجنة العلمية الشرح.'),
    'wudu': ('wudu', 'صفة الوضوء', 'كما توضّأ النبي ﷺ', WUDU, wudu_scene, 'من حديث عثمان رضي الله عنه: البخاري (١٥٩) ومسلم (٢٢٦)، ومسح الرأس: البخاري (١٨٥)، والدعاء: مسلم (٢٣٤).'),
    'salah': ('salah', 'صفة الصلاة', 'كما صلّى النبي ﷺ', SALAH, salah_scene, 'حديث المسيء صلاته: البخاري (٧٥٧)، والتسبيح: مسلم (٧٧٢)، و«رب اغفر لي»: أبو داود (٨٧٤).'),
}

if __name__ == '__main__':
    from PIL import Image
    t = pathlib.Path('/tmp/posters'); t.mkdir(exist_ok=True)
    only = sys.argv[1:] or list(POSTERS)
    for k in only:
        svg, H = poster(*POSTERS[k])
        (t / f'{k}.html').write_text(f'''<html><head><meta charset="utf-8"><style>@font-face{{font-family:C;src:url(file://{F}/Cairo-Black.ttf)}}
@font-face{{font-family:N;src:url(file://{F}/NotoNaskhArabic-Bold.ttf)}}@font-face{{font-family:A;src:url(file://{F}/Amiri-Bold.ttf)}}body{{margin:0}}</style></head><body>{svg}</body></html>''', encoding='utf-8')
        subprocess.run(['google-chrome', '--headless=new', '--no-sandbox', '--disable-gpu', '--hide-scrollbars', f'--window-size={W},{H}',
                        f'--screenshot={t}/{k}.png', f'file://{t}/{k}.html'], capture_output=True)
        Image.open(t / f'{k}.png').convert('RGB').save(OUT / f'{k}.jpg', quality=84, optimize=True)
        print(k, H)
