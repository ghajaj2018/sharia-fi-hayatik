"""أمر الشيخ وحيد بالي (٦ ديسمبر): تكبير صفحة المصحف لتملأ المساحة البيضاء.
الصورة نفسها لا تُمسّ: نحسب لكل صفحة حدود إطارها المزخرف (مع زخارف الهامش) داخل الصورة،
ونكتبها في ayah_boxes.json باسم crop [يسار، أعلى، يمين، أسفل] نسبياً، فيعرض التطبيق هذا الجزء
مكبّراً ليملأ عرض الشاشة. التشغيل: python3 tools/mushaf_crop.py"""
import glob, json, os
from PIL import Image, ImageOps

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
J = os.path.join(ROOT, 'assets/mushaf/ayah_boxes.json')
PAD = 4  # بكسلات حول الإطار
d = json.load(open(J))
n = 0
for f in sorted(glob.glob(os.path.join(ROOT, 'assets/mushaf/pages/page*.*'))):
    p = str(int(os.path.basename(f)[4:7]))
    if p not in d:
        continue
    im = Image.open(f).convert('L')
    W, H = im.size
    b = ImageOps.invert(im).point(lambda v: 255 if v > 25 else 0).getbbox()
    if not b:
        continue
    l, t, r, btm = max(0, b[0] - PAD), max(0, b[1] - PAD), min(W, b[2] + PAD), min(H, b[3] + PAD)
    d[p]['crop'] = [round(l / W, 4), round(t / H, 4), round(r / W, 4), round(btm / H, 4)]
    n += 1
json.dump(d, open(J, 'w'), ensure_ascii=False, separators=(',', ':'))
print('crop for', n, 'pages')
