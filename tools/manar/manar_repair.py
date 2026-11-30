"""إصلاح أخطاء النقل في «منار العاملين»:
1) حروف سليمة الشكل نصُّها في الملف خطأ (مُعلَّمة ⟨…⟩): نعرف الحرف الحقيقي لكل شكل بالتصويت من كلمات الكتاب كله.
2) حركة وقعت على غير حرفها (حرفان من الحركات على حرف واحد): نأخذ الترتيب الأكثر وروداً للكلمة نفسها."""
import json, glob, re, collections, sys
M = 'ً-ْٰٓ-ٕ'
LET = 'ابتثجحخدذرزسشصضطظعغفقكلمنهويءأإآؤئىة'
TOK = re.compile(f'[{LET}ـ{M}]+')
def plain(t): return re.sub(f'[{M}ـ]', '', t)
def marks(t): return ''.join(sorted(re.findall(f'[{M}]', t)))

files = sorted(glob.glob('/home/claude/rushd/manar/json/*.json'))
data = {f: json.load(open(f)) for f in files}
def texts(d):
    for u in d.get('units', []):
        yield u['tafsir']; yield u['message']; yield from u['applications']
    for b in d.get('intro', []) + d.get('conclusion', []): yield b['text']
T = '\n'.join(t for d in data.values() for t in texts(d))
T = re.sub('⟨([0-9A-F]+[RB])([^⟩]*)⟩', r'⟨\1⟩\2', T)  # الحركة خارج العلامة
G = re.compile(f'([{LET}ـ{M}]*)⟨([^⟩]*)⟩([{LET}ـ{M}]*)')
clean = re.sub(f'[{LET}ـ{M}]*⟨[^⟩]*⟩[{LET}ـ{M}]*', ' ', T)
dia = collections.Counter(TOK.findall(clean)); pl = collections.Counter()
for w, c in dia.items(): pl[plain(w)] += c

# 1) التصويت: لكل شكل مُعلَّم، أي حرف يجعل الكلمات أكثر وروداً في الكتاب
votes = collections.defaultdict(collections.Counter)
for m in G.finditer(T):
    a, k, b = m.groups()
    if '⟨' in b: continue
    sc = {L: (dia[a + L + b], pl[plain(a) + L + plain(b)]) for L in LET}
    best = max(sc, key=sc.get)
    sc = {L: v[0] * 1000 + v[1] for L, v in sc.items()}
    if sc[best] > 0: votes[k][best] += 1
glyph = {}
for k, v in votes.items():
    L, c = v.most_common(1)[0]
    glyph[k] = L
    if c < 0.6 * sum(v.values()): print('تصويت ضعيف', k, v.most_common(3))
print('أشكال معروفة:', len(glyph), 'من', len(set(re.findall('⟨([^⟩]*)⟩', T))))

# 2) ترتيب الحركات: حرف عليه حركتان متعارضتان علامة خطأ
BAD = re.compile('[ًٌٍَُِْ][ًٌٍَُِْ]')
groups = collections.defaultdict(list)
for w, c in dia.items():
    if not BAD.search(w.replace('ّ', '')): groups[(plain(w), marks(w))].append((c, w))
log = collections.Counter()
V = set('\u064e\u064f\u0650\u0652\u064b\u064c\u064d')
def split(w):
    out = []
    for ch in w:
        if re.match(f'[{M}]', ch) and out: out[-1][1].append(ch)
        else: out.append([ch, []])
    return out
def join(sp): return ''.join(c + ''.join(ms) for c, ms in sp)
def bad(w): return bool(BAD.search(w.replace('\u0651', '')))
def moves(w):
    sp = split(w); res = []
    for i, (c, ms) in enumerate(sp):
        vs = [m for m in ms if m in V]
        if len(vs) < 2: continue
        for m in set(vs):
            for j in (i - 1, i + 1):
                if 0 <= j < len(sp) and not any(x in V for x in sp[j][1]) and sp[j][0] in LET:
                    s2 = [[x, list(y)] for x, y in sp]; s2[i][1].remove(m); s2[j][1].append(m)
                    if '\u0651' in s2[j][1]: s2[j][1] = ['\u0651'] + [x for x in s2[j][1] if x != '\u0651']
                    res.append((join(s2), 'prev' if j < i else 'next', vs.index(m)))
            s2 = [[x, list(y)] for x, y in sp]; s2[i][1].remove(m); res.append((join(s2), 'drop', vs.index(m)))
    return res
ABOVE = set('\u064e\u064f\u0652\u064b\u064c')
def rule(w):
    """قواعد ثابتة لأخطاء متكررة في الملفات."""
    sp = split(w)
    for i, (c, ms) in enumerate(sp):
        vs = [m for m in ms if m in V]
        if len(vs) < 2: continue
        # «لِْإ»: كسرة الهمزة وقعت على اللام
        if i + 1 < len(sp) and sp[i + 1][0] == 'إ' and '\u0650' in vs and not any(x in V for x in sp[i + 1][1]):
            ms.remove('\u0650'); sp[i + 1][1].append('\u0650'); return join(sp)
        # حركة الكاف تقع على الحرف بعدها
        if i > 0 and sp[i - 1][0] == 'ك' and not any(x in V for x in sp[i - 1][1]):
            nons = [m for m in vs if m != '\u0652']
            if '\u0650' in vs and any(m in ABOVE for m in vs if m != '\u0650'):
                k = next(m for m in vs if m in ABOVE)
            elif plain(w).lstrip('وفبل').startswith('كل') and '\u064f' in vs: k = '\u064f'
            elif '\u0652' in vs and re.sub('^(?:[وف]?(?:بال|لل|ال|[بل])?)', '', plain(join(sp[:i - 1]))) != '': k = '\u0652'
            elif '\u064e' in nons: k = '\u064e'
            else: k = nons[0] if nons else vs[0]
            alts = []
            for kk in dict.fromkeys(vs):
                s2 = [[x, list(y)] for x, y in sp]; s2[i][1].remove(kk); s2[i - 1][1].append(kk); alts.append(join(s2))
            ev = max(alts, key=lambda a: dia[a])
            if dia[ev] >= 3: return ev
            ms.remove(k); sp[i - 1][1].append(k); return join(sp)
    return None
def alif(w):
    # الألف لا تحمل حركة: حركة على «ا» وقعت من الحرف قبلها
    sp = split(w); ch = False
    for i, (c, ms) in enumerate(sp):
        if c == 'ا' and i > 0 and any(m in V for m in ms) and not any(m in V for m in sp[i - 1][1]):
            for m in [m for m in ms if m in V]: ms.remove(m); sp[i - 1][1].append(m)
            ch = True
    return join(sp) if ch else w
def fix_word(w, depth=0):
    if not bad(w) or depth > 3: return w
    r = rule(w)
    if r: return fix_word(r, depth + 1)
    cands = moves(w)
    if not cands: return w
    good = [(dia[c] if not bad(c) else 0, c) for c, _, _ in cands]
    sc, best = max(good)
    if sc > 0: return fix_word(best, depth + 1)
    for c, kind, idx in cands:  # بلا شاهد: الكسرة إلى الحرف السابق، ثم المكرر يُحذف
        if kind == 'prev' and '\u0650' in split(w)[[i for i,(x,ms) in enumerate(split(w)) if len([m for m in ms if m in V])>1][0]][1] and c.count('\u0650') == w.count('\u0650') and c != w:
            pass
    sp = split(w); i = next(i for i, (x, ms) in enumerate(sp) if len([m for m in ms if m in V]) > 1)
    vs = [m for m in sp[i][1] if m in V]
    if len(set(vs)) < len(vs) or '\u0652' in vs and len(vs) == 2 and i + 1 < len(sp) and any(x in V for x in sp[i + 1][1]) and (i == 0 or any(x in V for x in sp[i - 1][1])):
        m = '\u0652' if '\u0652' in vs else vs[0]; sp[i][1].remove(m); return fix_word(join(sp), depth + 1)
    if i > 0 and not any(x in V for x in sp[i - 1][1]):
        m = '\u0650' if '\u0650' in vs else vs[0]
        sp[i][1].remove(m); sp[i - 1][1].append(m); return fix_word(join(sp), depth + 1)
    if i + 1 < len(sp) and not any(x in V for x in sp[i + 1][1]):
        m = vs[-1]; sp[i][1].remove(m); sp[i + 1][1].append(m); return fix_word(join(sp), depth + 1)
    sp[i][1].remove(vs[-1]); return fix_word(join(sp), depth + 1)
_cache = {}
def fix_order(m):
    w = alif(m.group(0))
    if not bad(w): return w
    if w not in _cache: _cache[w] = alif(fix_word(w))
    n = _cache[w]; log['order' if not bad(n) else 'order-left'] += 1
    return n

def fill(m):
    a, k, b = m.groups()
    cands = list(votes[k]) or list(LET)
    b2 = re.sub('⟨[^⟩]*⟩', '', b)
    sc = {L: dia[a + L + b2] * 1000 + pl[plain(a) + L + plain(b2)] for L in cands}
    best = max(sc, key=lambda L: (sc[L], votes[k][L]))
    if sc[best] == 0: best = glyph.get(k)
    if not best: log['glyph-left'] += 1; return m.group(0)
    log['glyph'] += 1
    return a + best + b

def repair(t):
    t = re.sub('⟨([0-9A-F]+[RB])([^⟩]*)⟩', r'⟨\1⟩\2', t)
    for _ in range(3): t = G.sub(fill, t)
    return TOK.sub(fix_order, t)

samples = []
for f, d in data.items():
    for u in d.get('units', []):
        for k in ('tafsir', 'message'):
            n = repair(u[k])
            if n != u[k] and len(samples) < 400: samples.append((u[k], n))
            u[k] = n
        u['applications'] = [repair(a) for a in u['applications']]
    for b in d.get('intro', []) + d.get('conclusion', []): b['text'] = repair(b['text'])
    if '--write' in sys.argv:
        json.dump(d, open(f.replace('/json/', '/clean/'), 'w'), ensure_ascii=False, indent=0)
print(dict(log))
import difflib, random
random.seed(1)
for a, b in random.sample(samples, 30):
    sa, sb = a.split(), b.split()
    for op in difflib.SequenceMatcher(None, sa, sb).get_opcodes():
        if op[0] != 'equal': print(' '.join(sa[op[1]:op[2]]), '→', ' '.join(sb[op[3]:op[4]]))
