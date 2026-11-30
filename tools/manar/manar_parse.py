"""يحوّل أسطر «منار العاملين» إلى تفسير منظّم لكل آية: خلاصة التفسير، ونداء «يا عبد الله»، والتطبيقات."""
import json, os, re, sys, collections
LINES = '/home/claude/rushd/manar/lines'
UNMIRROR = str.maketrans({'(': ')', ')': '(', '[': ']', ']': '['})
DIG = str.maketrans('٠١٢٣٤٥٦٧٨٩', '0123456789')
MARKS = 'ً-ْٰٓ-ٕ'
def plain(t): return re.sub(f'[{MARKS}ـ ]', '', t)

def fix(t):
    t = t.translate(UNMIRROR)
    t = re.sub(f'([^\\w{MARKS}\\s])([{MARKS}]+)', r'\2\1', t)  # حركة بعد علامة ترقيم ← قبلها
    return t

def parse(fn):
    pages = json.load(open(os.path.join(LINES, fn)))
    units = []; cur = None; sec = None; probs = []; probs_fixed = []
    for pi, pg in enumerate(pages):
        for L in pg['lines']:
            t, f, sz = L['t'], L['font'], L['size']
            if not t or f in ('SegoeUISymbol', '') : continue
            if sz <= 10.5: continue  # رأس الصفحة
            if f.startswith('SakkalMajalla') and sz == 14.5:
                t = re.sub(f'[{MARKS}]', '', t)
                m = re.fullmatch(r'\)\s*([0-9٠-٩]+)\s*(?:[-–]\s*([0-9٠-٩]+))?\s*\(', t)
                if not m: probs.append((pi + 1, 'رقم', t)); continue
                a = int(m.group(1).translate(DIG)); b = int((m.group(2) or m.group(1)).translate(DIG))
                exp = (units[-1]['to'] + 1) if units else 1
                if a != exp and sorted(m.group(1).translate(DIG)) == sorted(str(exp)): probs_fixed.append((a, exp)); a = b = exp
                if sec == 'verse' and cur is not None and not cur['tafsir'] and a == cur['to'] + 1:
                    cur['to'] = b; continue
                cur = {'from': min(a, b), 'to': max(a, b), 'tafsir': [], 'message': [], 'applications': [], 'page': pi + 1}
                units.append(cur); sec = 'verse'; continue
            if f.startswith('ArabicTypesetting'): continue
            p = plain(t)
            if p.startswith('أولا:خلاصةالتفسير') or p.startswith('اولا:خلاصةالتفسير'): sec = 'tafsir'; continue
            if p.startswith('ثانيا:كيفنطبق'): sec = 'app'; continue
            if p.startswith('تمتسورة'): sec = None; continue
            if p.startswith('خاتمةالتفسير'): return finish(units, probs), doc_blocks(pages, pi, L)
            if cur is None: continue
            if sec == 'tafsir':
                if sz == 12.5 or (p.startswith('ياعبدالله') and sz < 13): sec = 'message'
                else: cur['tafsir'].append(fix(t)); continue
            if sec == 'message': cur['message'].append(fix(t)); continue
            if sec == 'app':
                m = re.match(r'\)\s*([0-9٠-٩]+)\s*\(\s*', t)
                if m: cur['applications'].append([fix(t[m.end():])])
                elif cur['applications']: cur['applications'][-1].append(fix(t))
                else: probs.append((pi + 1, 'تطبيق بلا رقم', t))
                continue
            if sec == 'verse': probs.append((pi + 1, 'نص قبل العنوان', t)); continue
            probs.append((pi + 1, 'غير مصنف', f'{f} {sz} {t}'))
    return finish(units, probs), None

j = lambda xs: re.sub(r'\s+', ' ', ' '.join(xs)).strip()
def finish(units, probs):
    out = [{'from': u['from'], 'to': u['to'], 'page': u['page'], 'tafsir': j(u['tafsir']), 'message': j(u['message']),
            'applications': [j(a) for a in u['applications']]} for u in units]
    return out, probs

REFS = {'ص: ٢٩': 'ص: ٢٩', 'صٓ: ٢9': 'ص: ٢٩', 'الشُّعَرَاءِ: 89–88': 'الشعراء: ٨٨–٨٩'}
SAD29 = '﴿كِتَابٌ أَنْزَلْنَاهُ إِلَيْكَ مُبَارَكٌ لِيَدَّبَّرُوا آيَاتِهِ وَلِيَتَذَكَّرَ أُولُو الْأَلْبَابِ﴾'
def doc_blocks(pages, start_page, start_line):
    blocks = []; para = None; started = False; pending = None
    for pi in range(start_page, len(pages)):
        for L in pages[pi]['lines']:
            if not started:
                if L is start_line: started = True; blocks.append({'h': fix(L['t']).replace('التَّفْسِير:ِ', 'التَّفْسِيرِ:')})
                continue
            t, f, sz = L['t'], L['font'], L['size']
            if not t or f in ('SegoeUISymbol', '') or sz <= 11: continue
            if f.startswith('SakkalMajalla'):
                r = re.sub(r'[\[\]]', '', fix(t)).strip()
                if r in REFS: pending = REFS[r]
                continue
            if f.startswith('ArabicTypesetting'):
                blocks.append({'p': SAD29 + ' [ص: ٢٩]'}); para = None; pending = None; continue
            if pending and '﴾' in t:
                t = t.replace('﴾', '﴾ [' + pending + ']', 1); pending = None
            m = re.match(r'\)\s*([0-9٠-٩]+)\s*\(\s*', t)
            if 'Bold' in f and sz >= 14 and not m:
                blocks.append({'h': fix(t).replace(':ِ', 'ِ:')}); para = None; continue
            if m:
                para = {'item': [fix(t[m.end():])]}; blocks.append(para); continue
            if para is not None and ('item' in para or abs(para['sz'] - sz) < 0.3) and not para.get('end'):
                para.setdefault('item', para.get('p')).append(fix(t)) if 'item' in para else para['p'].append(fix(t))
            else:
                para = {'p': [fix(t)], 'sz': sz}; blocks.append(para)
            if L['xl'] > 100 and 'item' not in para and sz != 12.5: para['end'] = True
            if L['xl'] > 100 and 'item' in para: para = None
    out = []
    for b in blocks:
        if 'h' in b: out.append({'type': 'heading', 'text': j([b['h']])})
        elif 'item' in b: out.append({'type': 'item', 'text': j(b['item'])})
        else:
            x = {'type': 'box' if b.get('sz') == 12.5 else 'para', 'text': b['p'] if isinstance(b['p'], str) else j(b['p'])}
            if b.get('ref'): x['ref'] = b['ref']
            out.append(x)
    return out

def intro():
    pages = json.load(open(os.path.join(LINES, '000-مقدمة-الكتاب.json')))
    for L in pages[1]['lines']:
        if plain(L['t']) == 'مقدمةالكتاب': return doc_blocks(pages, 1, L)

if __name__ == '__main__':
    counts = {s['number']: s['ayahCount'] for s in json.load(open('/home/claude/rushd/flutter/sharia_fi_hayatik/assets/data/surahs.json'))}
    allp = 0
    for fn in sorted(os.listdir(LINES)):
        n = int(fn[:3])
        if n == 0:
            json.dump({'surah': 0, 'intro': intro()}, open('/home/claude/rushd/manar/json/000.json', 'w'), ensure_ascii=False, indent=1); continue
        (units, probs), concl = parse(fn)
        cov = collections.Counter()
        for u in units:
            for a in range(u['from'], u['to'] + 1): cov[a] += 1
        missing = [a for a in range(1, counts[n] + 1) if cov[a] == 0]
        dup = [a for a, c in cov.items() if c > 1]
        extra = [a for a in cov if a > counts[n]]
        empty = [u['from'] for u in units if not u['tafsir'] or not u['message'] or not u['applications']]
        if missing or dup or extra or empty or probs:
            print(n, 'ناقص', missing[:10], 'مكرر', dup[:10], 'زائد', extra, 'فارغ', empty[:10], 'مشاكل', len(probs), probs[:3])
        allp += len(probs)
        json.dump({'surah': n, 'units': units, **({'conclusion': concl} if concl else {})}, open(f'/home/claude/rushd/manar/json/{n:03d}.json', 'w'), ensure_ascii=False, indent=0)
    print('مجموع المشاكل', allp)
