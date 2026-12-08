"""أمر المالك (٨ ديسمبر، ط): صفحة مصحف المدينة تملأ الشاشة كاملة، والصورة كما هي.
لكل صفحة نحسب «خطوط القصّ» بين الأسطر الخمسة عشر: كل مكوّن من الكتابة (حرف، تشكيل، دائرة آية)
يُنسب إلى سطره، ثم نجد بين كل سطرين مساراً متدرّجاً يمرّ في الفراغ بينهما ولا يقطع شيئاً من الكتابة.
التطبيق يقصّ الصورة على هذه المسارات ويباعد الأسطر حتى تملأ طول الشاشة، فلا يتغيّر بكسل من الكتابة.
الناتج: assets/mushaf/spread.json  —  التشغيل: python3 tools/mushaf_spread.py"""
import json, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STEP = 4  # عرض كل درجة من مسار القصّ بالبكسل


def analyse(page, box):
    im = Image.open(os.path.join(ROOT, f'assets/mushaf/pages/page{page:03d}.{box.get("ext", "jpg")}')).convert('RGB')
    W, H = im.size
    a = np.asarray(im).astype(np.int16)
    rows = box['rows']
    y_top, y_bot = int(rows[0][0] * H), int(rows[-1][1] * H)
    mid = int((rows[0][2] + rows[0][3]) / 2 * W)
    box_px = a[y_top:y_bot, int(rows[0][2] * W):int(rows[0][3] * W)].reshape(-1, 3)
    bright = box_px[box_px.sum(axis=1) > 600]
    bg = np.median(bright, axis=0).astype(np.int16)  # لون أرضية النص: الأغلب بين البكسلات الفاتحة
    # حدود أرضية النص داخل الإطار
    xl, xr = mid, mid
    for y in range(y_top, y_bot, 3):
        x = mid
        while x > 0 and np.abs(a[y, x - 1] - bg).sum() < 60: x -= 1
        if x < mid - 100: xl = min(xl, x)
        x = mid
        while x < W - 1 and np.abs(a[y, x + 1] - bg).sum() < 60: x += 1
        if x > mid + 100: xr = max(xr, x)
    L, R = xl, xr + 1
    region = a[y_top:y_bot, L:R]
    ink = np.abs(region - bg).sum(axis=2) > 90
    lab, n = ndimage.label(ink, structure=np.ones((3, 3)))
    objs = ndimage.find_objects(lab)
    rh = (y_bot - y_top) / 15
    # مراكز الأسطر: الأسطر في مصحف المدينة على شبكة ثابتة، فنأخذ أكثف صفّ حبر قرب موضع كل سطر
    prof = ndimage.uniform_filter1d(ink.sum(axis=1).astype(float), int(rh * .25))
    peaks = []
    for i in range(15):
        lo, hi = int((i + .5 - .3) * rh), int((i + .5 + .3) * rh)
        peaks.append(lo + int(np.argmax(prof[lo:hi])))
    bands = [(q - rh * .18, q + rh * .18) for q in peaks]
    line_of = np.zeros(n + 1, dtype=np.int32)
    for i, sl in enumerate(objs, 1):
        t, b = sl[0].start, sl[0].stop
        c = (t + b) / 2  # التداخل مع قلب السطر (سالب = بُعد)، وعند التساوي الأقرب مركزاً (كإطار اسم السورة)
        def score(bd): return min(b, bd[1]) - max(t, bd[0]) - .01 * abs(c - (bd[0] + bd[1]) / 2)
        line_of[i] = int(np.argmax([score(bd) for bd in bands]))
    # أسطر عناوين السور (إطار مزخرف عريض): كل ما داخل الإطار له، والقصّ حوله مستقيم.
    # ولا يُثخَّن حبرها في خيار «سميك»
    hd, hband = 0, {}
    for i, sl in enumerate(objs, 1):
        if (sl[1].stop - sl[1].start) > .5 * (R - L) and (sl[0].stop - sl[0].start) > rh * .5:
            k = int(line_of[i]); hd |= 1 << k
            t0, b0 = hband.get(k, (10 ** 6, -1))
            hband[k] = (min(t0, sl[0].start), max(b0, sl[0].stop))
    for i, sl in enumerate(objs, 1):
        for k, (t0, b0) in hband.items():
            if sl[0].start >= t0 - 2 and sl[0].stop <= b0 + 2:
                line_of[i] = k
    lines = line_of[lab]; lines[lab == 0] = -1
    wid = R - L
    cuts, conflicts = [], 0
    for k in range(14):
        ys = []
        for x0 in range(0, wid, STEP):
            seg = lines[:, x0:x0 + STEP]
            up = np.nonzero((seg == k).any(axis=1))[0]
            dn = np.nonzero((seg == k + 1).any(axis=1))[0]
            lb = int(up.max()) + 1 if len(up) else int(bands[k][1])
            ub = int(dn.min()) if len(dn) else int(bands[k + 1][0])
            if k + 1 in hband: ub = min(ub, hband[k + 1][0])
            if k in hband: lb = max(lb, hband[k][1])
            if lb > ub:
                conflicts += 1
                ys.append(lb)
            elif k + 1 in hband:
                ys.append(ub - 1)  # فوق إطار العنوان مباشرة: يبقى الإطار كاملاً
            elif k in hband:
                ys.append(lb + 1)
            else:
                ys.append((lb + ub) // 2)
        cuts.append([y + y_top for y in ys])
    # المسارات لا تتقاطع: كل مسار تحت الذي قبله
    for k in range(14):
        lo = cuts[k - 1] if k else [y_top] * len(cuts[0])
        cuts[k] = [max(y, l + 1) for y, l in zip(cuts[k], lo)]
    # الإطار الجانبي يتكرر زخرفه كل P بكسل تقريباً: نكرّره عند تمديد الصفحة بدل مطّه
    g = np.asarray(im.convert('L')).astype(float)
    crop = box.get('crop', [0, 0, 1, 1])
    cl, cr = int(crop[0] * W), int(crop[2] * W)
    def period(x0, x1):
        st = g[y_top:y_bot, x0:x1]; st = st - st.mean(0)
        best = max((float((st[:-P] * st[P:]).sum() / np.sqrt((st[:-P] ** 2).sum() * (st[P:] ** 2).sum() + 1e-9)), P) for P in range(60, 300))
        return best[1] if best[0] > .5 else 0
    # الهامش خارج الإطار (فيه علامة الحزب أحياناً): حدّه، وسطر العلامة إن وُجدت
    white = (a[y_top:y_bot].min(axis=2) > 240).mean(axis=0)  # أبيض الورق خارج الإطار
    def margin(x, d, edge):
        while 0 <= x < W and (x - edge) * d < 0 and white[x] < .85: x += d
        lo, hi = (edge, x) if d < 0 else (x, edge)
        if (hi - lo) < 3: return [x, -1]
        rows_ink = np.nonzero((a[y_top:y_bot, lo:hi].min(axis=2) < 200).sum(axis=1) > 2)[0]
        if len(rows_ink) < 10: return [x, -1]
        return [x, int(min(14, (rows_ink.mean()) // rh))]
    mL = margin(L - 1, -1, cl); mR = margin(R, 1, cr)
    P = period(mL[0] + 1, L) or period(R, mR[0]) or 173
    return {'t': [L, R, y_top, y_bot], 'bg': [int(v) for v in bg], 'step': STEP, 'P': P, 'm': mL + mR, 'hd': hd, 'cuts': cuts}, conflicts


def write_bin(out, path):
    """ملف ثنائي صغير يقرؤه التطبيق (lib/logic/mushaf_spread.dart):
    'SPR1'، عدد الصفحات، ثم فهرس (رقم الصفحة، موضعها)، ثم لكل صفحة:
    L R أعلى أسفل، لون الأرضية، عرض الدرجة، الدورة P، الهامشان [حد، سطر]، أسطر العناوين (بتات)، عدد الأعمدة، ثم ١٤ مسار قصّ (أصغر قيمة ثم بايت لكل عمود فوقها)."""
    import struct
    pages = sorted(out, key=int)
    recs = []
    for k in pages:
        r = out[k]
        b = struct.pack('<4H3B B H hb hb H H', *r['t'], *r['bg'], r['step'], r['P'], r['m'][0], r['m'][1], r['m'][2], r['m'][3], r['hd'], len(r['cuts'][0]))
        for c in r['cuts']:
            lo = min(c)
            assert max(c) - lo < 256, (k, max(c) - lo)
            b += struct.pack('<H', lo) + bytes(v - lo for v in c)
        recs.append(b)
    head = b'SPR1' + struct.pack('<H', len(pages))
    off = len(head) + 6 * len(pages)
    idx = b''
    for k, b in zip(pages, recs):
        idx += struct.pack('<HI', int(k), off); off += len(b)
    open(path, 'wb').write(head + idx + b''.join(recs))


def main():
    boxes = json.load(open(os.path.join(ROOT, 'assets/mushaf/ayah_boxes.json')))
    out, bad = {}, []
    pages = [int(p) for p in sys.argv[1:]] or sorted(int(k) for k in boxes)
    for p in pages:
        if p <= 2:
            continue  # الفاتحة وأول البقرة: صفحتان مزخرفتان تبقيان كما هما
        r, info = analyse(p, boxes[str(p)])
        if r is None or info > 20:
            bad.append((p, info))
            continue
        out[str(p)] = r
    write_bin(out, os.path.join(ROOT, 'assets/mushaf/spread.bin'))
    print('pages', len(out), 'skipped', bad)


if __name__ == '__main__':
    main()
