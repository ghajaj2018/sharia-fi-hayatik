"""يستخرج أسطر كل صفحة من ملفات «منار العاملين» مع الخط والحجم، إلى ملفات JSON (واحد لكل سورة)."""
import sys, os, json, re, unicodedata, collections, pdfplumber
from multiprocessing import Pool
sys.path.insert(0, os.path.dirname(__file__))
MIRROR = str.maketrans({'(': ')', ')': '(', '[': ']', ']': '[', '{': '}', '}': '{'})
SRC = '/home/claude/rushd/manar/pdf'; OUT = '/home/claude/rushd/manar/lines'

def is_mark(t): return t != '' and all(unicodedata.category(c) == 'Mn' for c in t)

def lines_of(pg):
    chars = [c for c in pg.chars if c['text'] != '']
    for c in chars:  # حرف شكله سليم لكن نصّه في الملف «حركة+مسافة»: نعلّمه لنعرف حقيقته لاحقاً
        if re.fullmatch(r'[\u064b-\u0655\u0670]+ ', c['text']) or (
                re.fullmatch(r'[\u064b-\u0655\u0670]+', c['text']) and c['x1'] - c['x0'] > 0.15 * c['size'] and 'Naskh' in c['fontname']):
            fb = 'B' if 'Bold' in c['fontname'] else 'R'
            c['text'] = '⟨%s%04X%d⟩' % (fb, ord(c['text'][0]), round(c['x1'] - c['x0']))
        elif c['text'] == ' ' and c['x1'] - c['x0'] > 0.3 * c['size'] and 'Naskh' in c['fontname']:
            fb = 'B' if 'Bold' in c['fontname'] else 'R'
            c['text'] = '⟨%s%04X%d⟩' % (fb, 32, round((c['x1'] - c['x0']) * 13 / c['size']))
    bases = [c for c in chars if not is_mark(c['text'])]
    marks = [c for c in chars if is_mark(c['text'])]
    bases.sort(key=lambda c: c['bottom'])
    lines = []
    for c in bases:
        if lines and abs(lines[-1]['y'] - c['bottom']) < 3.5 and abs(lines[-1]['size'] - c['size']) < 6:
            lines[-1]['ch'].append(c)
        else:
            lines.append({'y': c['bottom'], 'size': c['size'], 'ch': [c]})
    for L in lines:
        solid = [c for c in L['ch'] if c['text'].strip() and c['x1'] - c['x0'] > 0.5]
        L['ch'] = [c for c in L['ch'] if c['text'] != ' ' or not any(min(c['x1'], d['x1']) - max(c['x0'], d['x0']) > 1.0 for d in solid)]
        L['ch'].sort(key=lambda c: -(c['x0'] + c['x1']) / 2)
        for c in L['ch']: c['m'] = ''
    for m in marks:
        cand = [L for L in lines if -3 <= m['bottom'] - L['y'] + 0 <= 12 or abs(L['y'] - m['bottom']) < 8]
        if not cand: cand = lines
        cx = (m['x0'] + m['x1']) / 2
        best = None; bd = 1e9
        for L in cand:
            for c in L['ch']:
                if c['text'].strip() == '': continue
                inside = c['x0'] - 0.8 <= cx <= c['x1'] + 0.8
                d = (0 if inside else 50) + abs((c['x0'] + c['x1']) / 2 - cx) + abs(L['y'] - m['bottom']) * 0.6
                if d < bd: bd, best = d, c
        if best is not None: best['m'] += m['text']
    out = []
    for L in lines:
        s = []; prev = None
        for c in L['ch']:
            if prev is not None and prev['x0'] - c['x1'] > 4.5 and c['text'] != ' ' and prev['text'] != ' ':
                s.append(' ')
            s.append(c['text'] + c['m']); prev = c
        t = ''.join(s).translate(MIRROR)
        t = re.sub(r'[0-9٠-٩A-Za-z.\-–/:]*[0-9٠-٩A-Za-z][0-9٠-٩A-Za-z.\-–/:]*', lambda m: m.group(0)[::-1], t)
        t = re.sub(r' +', ' ', t).strip()
        fonts = collections.Counter(c['fontname'].split('+')[-1] for c in L['ch'] if c['text'].strip())
        out.append({'y': round(L['y'], 1), 'size': round(L['size'], 1), 'font': fonts.most_common(1)[0][0] if fonts else '',
                    'xr': round(max(c['x1'] for c in L['ch']), 1), 'xl': round(min(c['x0'] for c in L['ch']), 1), 't': t})
    return out

def do(f):
    o = os.path.join(OUT, f[:-4] + '.json')
    if os.path.exists(o): return f
    pages = []
    with pdfplumber.open(os.path.join(SRC, f)) as p:
        for pg in p.pages:
            rects = [(round(r['x0']), round(r['top']), round(r['x1']), round(r['bottom']), str(r.get('non_stroking_color'))) for r in pg.rects]
            pages.append({'lines': lines_of(pg), 'rects': rects, 'w': pg.width})
            pg.flush_cache()
    json.dump(pages, open(o + '.tmp', 'w'), ensure_ascii=False); os.replace(o + '.tmp', o)
    return f

if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    fs = sorted(os.listdir(SRC)) if len(sys.argv) < 2 else sys.argv[1:]
    fs.sort(key=lambda f: -os.path.getsize(os.path.join(SRC, f)))
    with Pool(2) as p:
        for f in p.imap_unordered(do, fs): print('done', f, flush=True)
