"""
صفحات المصحف الحقيقية + مواضع الآيات لمؤشر القراءة.

المدخل: ملف PDF لمصحف المدينة (طبعة مجمع الملك فهد) أو مجلد صور صفحاته.
المخرج:
  out/pages/page001.jpg … page604.jpg  صور الصفحات كما هي بايتاً ببايت (تُستخرج من PDF بـ pdfimages -j بلا إعادة ترميز)
  out/ayah_boxes.json                   لكل صفحة: أسطرها، ودوائر أرقام الآيات بالترتيب، وأسطر أسماء السور
التطبيق يطابق الدائرة رقم n في الصفحة مع الآية رقم n في قائمة آيات الصفحة، ويرسم المؤشر طبقةً شفافة فوق الصورة.
بداية الآية الأولى من كل سورة تُحسب من ترتيب طبعة المدينة الثابت: بعد آخر آية من السورة السابقة
سطر اسم السورة ثم سطر البسملة (إلا التوبة) ثم الآية.

الاستعمال:
  python3 mushaf_pages.py <ملف.pdf أو مجلد صور> <مجلد المخرج> --template marker.png [--offset 3]
  --offset: عدد صفحات PDF قبل صفحة المصحف ١ (الغلاف والمقدمة).
"""
import glob, json, os, shutil, subprocess, sys
import cv2, numpy as np

LINES = 15
THR = 0.41          # عتبة مطابقة الدائرة (جُرّبت: تعطي ٦٢٣٦ دائرة في المصحف كله)
SPECIAL = {1: .75, 2: .75}  # الفاتحة وأول البقرة: دوائر أصغر داخل الدائرة الوسطى

def extract_pdf(pdf, dst, offset):
    """يستخرج صور الصفحات المضمّنة في PDF كما هي (JPEG الأصلي) دون أي إعادة ترميز."""
    tmp = os.path.join(dst, '_raw')
    os.makedirs(tmp, exist_ok=True)
    subprocess.run(['pdfimages', '-j', '-f', str(offset + 1), '-l', str(offset + 604), pdf, os.path.join(tmp, 'x')], check=True)
    files = sorted(glob.glob(os.path.join(tmp, 'x-*')))
    if len(files) != 604:
        raise SystemExit(f'expected 604 page images, got {len(files)}')
    return files

def ring_mask(t):
    h, w = t.shape
    yy, xx = np.mgrid[:h, :w]
    rr = np.hypot(yy - (h - 1) / 2, xx - (w - 1) / 2)
    R = (min(h, w) - 1) / 2
    return ((rr >= R * .53) & (rr <= R)).astype(np.float32)  # الحلقة فقط: الأرقام داخلها تختلف

def text_box(gray):
    h, w = gray.shape
    dark = (gray < 110).astype(np.uint8)
    rows = dark[:, int(w * .18):int(w * .82)].sum(1)
    ys = np.where(rows > rows.max() * .08)[0]
    ys = ys[(ys > h * .10) & (ys < h * .93)]
    cols = dark[int(h * .2):int(h * .8), :].sum(0)
    xs = np.where(cols > cols.max() * .10)[0]
    xs = xs[(xs > w * .12) & (xs < w * .97)]
    return int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())

def find_markers(gray, tpl, region, thr):
    m = ring_mask(tpl)
    th, tw = tpl.shape
    res = np.nan_to_num(cv2.matchTemplate(gray.astype(np.float32), tpl, cv2.TM_CCOEFF_NORMED, mask=m), nan=0, posinf=0, neginf=0)
    x0, y0, x1, y1 = region
    pts = []
    while True:
        _, mv, _, ml = cv2.minMaxLoc(res)
        if mv < thr:
            break
        cx, cy = ml[0] + tw // 2, ml[1] + th // 2
        cv2.rectangle(res, (ml[0] - tw, ml[1] - th), (ml[0] + tw, ml[1] + th), -1, -1)
        if x0 - tw <= cx <= x1 + tw and y0 - th <= cy <= y1 + th:
            pts.append((cx, cy, float(mv)))
    return pts, tw / 2

def grid_rows(gray, box, marks):
    """الأسطر الخمسة عشر: الخطوة من كثافة الحبر، ثم ضبطها لتقع الدوائر في منتصف أسطرها."""
    x0, y0, x1, y1 = box
    H = gray.shape[0]
    prof = np.convolve((gray[:, x0:x1] < 110).sum(1).astype(float), np.ones(5) / 5, mode='same')
    best = (-1, y0, (y1 - y0) / LINES)
    for b in np.arange(H * .03, H * .07, .25):
        for a in np.arange(y0 - b, y0 + b, .5):
            idx = (a + (np.arange(LINES) + .5) * b).astype(int)
            if idx[-1] < H and idx[0] >= 0:
                sc = prof[idx].sum()
                if sc > best[0]:
                    best = (sc, a, b)
    a, b = best[1], best[2]
    if marks:
        ys = np.array([m[1] for m in marks], float)
        bestm = (1e18, a, b)
        for bb in np.arange(b * .94, b * 1.06, b * .005):
            for aa in np.arange(a - bb, a + bb, .5):
                if aa + LINES * bb > y1 + bb * 1.5 or aa < y0 - bb * 1.5:
                    continue
                r = (ys - aa) / bb - .5
                err = (((r - np.clip(np.round(r), 0, LINES - 1)) * bb) ** 2).sum()
                if err < bestm[0]:
                    bestm = (err, aa, bb)
        a, b = bestm[1], bestm[2]
        while a - b >= y0 - b * .6:
            a -= b
    return [(a + L * b, a + (L + 1) * b, x0, x1) for L in range(LINES)]

def band_rows(img, region, marks):
    """أسطر الصفحتين الأوليين داخل الدائرة الوسطى: حبر أسود فقط (الإطار أزرق مشبع)،
    والخطوة من مواضع الدوائر نفسها."""
    x0, y0, x1, y1 = region
    hsv = cv2.cvtColor(img, cv2.COLOR_BGR2HSV)
    ink = (hsv[:, :, 2] < 110) & (hsv[:, :, 1] < 90)
    prof = np.convolve(ink[y0:y1, x0:x1].sum(1).astype(float), np.ones(5) / 5, mode='same')
    ys = sorted(m[1] for m in marks)
    lines = []
    for y in ys:  # مراكز الأسطر التي فيها دوائر
        if not lines or y - lines[-1][-1] > 12:
            lines.append([y])
        else:
            lines[-1].append(y)
    centers = [float(np.mean(l)) for l in lines]
    pitch = float(np.median(np.diff(centers))) if len(centers) > 1 else 34.0
    full = [centers[0]]
    for c in centers[1:]:
        while c - full[-1] > pitch * 1.5:
            full.append(full[-1] + pitch)
        full.append(c)
    rows = []
    for c in full:
        t, b = int(c - pitch / 2), int(c + pitch / 2)
        # عرض السطر: الخلفية الفاتحة للدائرة الوسطى حول المركز (وتر الدائرة عند هذا السطر)
        cy = int(c)
        band = hsv[max(0, cy - 3):cy + 4]
        light = (((band[:, :, 1] < 60) & (band[:, :, 2] > 190)) | ((band[:, :, 2] < 110) & (band[:, :, 1] < 90))).any(0)
        mid = (x0 + x1) // 2
        l = mid
        while l > x0 and light[l - 1:l + 1].any():
            l -= 1
        r = mid
        while r < x1 and light[r:r + 2].any():
            r += 1
        rows.append((t, b, l, r))
    return rows

def banner_rows(img, rows):
    """أسطر أسماء السور (الإطار الأزرق المزخرف): نسبة اللون الأزرق المشبع عالية."""
    hsv = cv2.cvtColor(img, cv2.COLOR_BGR2HSV)
    sat = (hsv[:, :, 1] > 110) & (hsv[:, :, 2] > 60)
    out = []
    for i, (t, b, l, r) in enumerate(rows):
        if sat[int(t):int(b), int(l):int(r)].mean() > .15 and (not out or out[-1] != i - 1):
            out.append(i)
    return out

def global_grid(pages):
    """شبكة واحدة لكل صفحات الطبعة (كلها بالتخطيط نفسه): الخطوة والبداية من وسيط الصفحات،
    ثم تُختار البداية التي تقع فيها كل الدوائر داخل الأسطر ٠–١٤."""
    tops, steps = [], []
    for gray, box, pts in pages:
        rows = grid_rows(gray, box, pts)
        tops.append(rows[0][0])
        steps.append(rows[1][0] - rows[0][0])
    b = float(np.median(steps))
    a0 = float(np.median(tops))
    ys = np.array([y for _, _, pts in pages for _, y, _ in pts], float)
    best = None
    for k in range(-2, 3):
        a = a0 + k * b
        r = (ys - a) / b - .5
        L = np.round(r)
        ok = ((L >= 0) & (L <= LINES - 1)).mean()
        err = np.abs(r - L).mean()
        if best is None or (ok, -err) > (best[0], -best[1]):
            best = (ok, err, a)
    return best[2], b

def process(src, dst, template, offset=3):
    os.makedirs(os.path.join(dst, 'pages'), exist_ok=True)
    files = extract_pdf(src, dst, offset) if src.lower().endswith('.pdf') else sorted(glob.glob(os.path.join(src, '*.*')))
    tpl0 = cv2.imread(template, cv2.IMREAD_GRAYSCALE).astype(np.float32)
    info, regular = {}, []
    for i, f in enumerate(files, 1):
        ext = os.path.splitext(f)[1].lower().lstrip('.')
        shutil.copyfile(f, os.path.join(dst, 'pages', f'page{i:03d}.{ext}'))  # الصفحة كما هي بايتاً ببايت
        img = cv2.imread(f)
        gray = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
        H, W = gray.shape
        if i in SPECIAL:
            region = (int(W * .25), int(H * .33), int(W * .75), int(H * .68))
            tpl = cv2.resize(tpl0, None, fx=SPECIAL[i], fy=SPECIAL[i])
            pts, r = find_markers(gray, tpl, region, .6)
            info[i] = (W, H, ext, r, pts, band_rows(img, region, pts))
        else:
            box = text_box(gray)
            pts, r = find_markers(gray, tpl0, box, THR)
            info[i] = (W, H, ext, r, pts, box)
            regular.append((gray, box, pts))
    a, b = global_grid(regular)
    out = {}
    for i, (W, H, ext, r, pts, extra) in info.items():
        if i in SPECIAL:
            rows = extra
        else:
            x0, x1 = extra[0], extra[2]
            rows = [(a + L * b, a + (L + 1) * b, x0, x1) for L in range(LINES)]
        def row_of(y):
            return int(np.argmin([abs((t + bb) / 2 - y) for t, bb, _, _ in rows]))
        marks = sorted(((row_of(y), -x, x, y) for x, y, _ in pts))
        out[i] = {
            'w': W, 'h': H, 'ext': ext, 'r': round(r / W, 4),
            'rows': [[round(t / H, 4), round(bb / H, 4), round(l / W, 4), round(rr / W, 4)] for t, bb, l, rr in rows],
            'markers': [[round(x / W, 4), round(y / H, 4), L] for L, _, x, y in marks],
        }
    if src.lower().endswith('.pdf'):
        shutil.rmtree(os.path.join(dst, '_raw'), ignore_errors=True)
    with open(os.path.join(dst, 'ayah_boxes.json'), 'w') as fh:
        json.dump(out, fh, separators=(',', ':'))
    print('grid: top', round(a, 1), 'line', round(b, 2))
    return out

if __name__ == '__main__':
    a = sys.argv[1:]
    tp = a[a.index('--template') + 1]
    off = int(a[a.index('--offset') + 1]) if '--offset' in a else 3
    r = process(a[0], a[1], tp, off)
    print(len(r), 'pages;', sum(len(p['markers']) for p in r.values()), 'markers (expected 6236)')
