"""يحوّل ملفات Word لموسوعة الشرح الإيماني لصحيح البخاري (الشيخ وحيد بالي) إلى ملفات التطبيق،
دون تغيير حرف من النص: تُحفظ كل فقرة بأجزائها وتنسيقها (غامق، وأزرق العناوين، وأحمر، وأخضر المتن).
الاستعمال: python3 build_bukhari.py <مجلد ملفات Word> <مجلد المستودع>"""
import docx,glob,re,os,json,gzip,sys,hashlib
src,repo=sys.argv[1],sys.argv[2]
D=str.maketrans('٠١٢٣٤٥٦٧٨٩','0123456789')
NUM=re.compile(r'^[‎‏‪-‮\s]*([٠-٩0-9]+) [-–] ')
# توحيد النص كدالة normalizeArabic في التطبيق (lib/util/arabic.dart)
DIAC=re.compile('[\u0610-\u061a\u064b-\u065f\u0670\u06d6-\u06ed\u0640]')
def norm(s):
  s=DIAC.sub('',s)
  s=re.sub('[أإآٱ]','ا',s).replace('ى','ي').replace('ة','ه')
  s=re.sub('[ؤئ]','ء',s)
  return re.sub(r'\s+',' ',s).strip().lower()
COL={'1B365D':'n','7A1C24':'r','0F3D2E':'g'}
def runs(p):
  out=[]
  for r in p.runs:
    if not r.text: continue
    c=str(r.font.color.rgb) if r.font.color and r.font.color.type else ''
    k=('b' if r.bold else '')+COL.get(c,'')
    if out and out[-1][1]==k: out[-1][0]+=r.text
    else: out.append([r.text,k])
  # تنظيف أطراف الفقرة من المسافات فقط (كما يظهر في Word)
  while out and not out[0][0].strip(): out.pop(0)
  while out and not out[-1][0].strip(): out.pop()
  if out: out[0][0]=out[0][0].lstrip(); out[-1][0]=out[-1][0].rstrip()
  return out[0][0] if len(out)==1 and out[0][1]=='' else out
def text(p): return p if isinstance(p,str) else ''.join(x[0] for x in p)
def isbold(p): return not isinstance(p,str) and any('b' in x[1] for x in p if x[0].strip())
OUT=sys.argv[3] if len(sys.argv)>3 else f'{repo}/data/bukhari'
os.makedirs(OUT,exist_ok=True)
heads=[]
index={'title':'موسوعة الشرح الإيماني لصحيح البخاري','by':'فضيلة الشيخ وحيد عبد السلام بالي','books':[]}
report=[]
for f in sorted(glob.glob(f'{src}/*.docx')):
  n=int(os.path.basename(f).split(' ')[0])
  ps=[p for p in docx.Document(f).paragraphs if p.text.strip()]
  src_text=[p.text.strip() for p in ps]
  title=src_text[0]
  paras=[runs(p) for p in ps]
  units=[];cur=[];mode='head'
  for p in paras[1:]:
    t=text(p)
    if t.startswith('❖'):
      mode='sharh'; units.append({'h':cur,'m':p,'s':[]}); cur=[]; continue
    if mode=='sharh' and len(units[-1]['s'])>3 and (NUM.match(t) or (t.startswith('بَاب') and isbold(p) and 'سَابِعًا' not in t)):
      mode='head'
    if mode=='sharh': units[-1]['s'].append(p)
    else: cur.append(p)
  if cur:  # ما بعد آخر شرح يُلحق بآخر وحدة حتى لا يضيع حرف
    if units: units[-1]['s']+=cur
    else: units.append({'h':cur,'s':[]})
  # المطابقة: كل نص الملف موجود بترتيبه دون نقص ولا زيادة
  out=[title]+[text(p) for u in units for p in u['h']+([u['m']] if 'm' in u else [])+u['s']]
  assert out==src_text, (f, len(out), len(src_text))
  rows=[]
  for u in units:
    bab='';nums=[];snip=''
    for p in u['h']:
      t=text(p)
      if NUM.match(t):
        m=re.match(r'^[‎‏‪-‮\s]*((?:[٠-٩0-9]+ ?[-–] *)+)',t)
        nums+=[int(x.translate(D)) for x in re.findall(r'[٠-٩0-9]+',m.group(1))]
        if not snip:
          q=re.search(r'«([^»]+)',t); snip=(q.group(1) if q else t[m.end():])
      elif not bab and t.startswith('بَاب') and isbold(p): bab=t
    if not nums and not bab: bab=text(u['h'][0]) if u['h'] else ''
    snip=re.sub(r'\s+',' ',snip).strip()
    rows.append([bab[:160], nums, snip[:90]])
  for ui,u in enumerate(units): heads.append(f"{n}\t{ui}\t{norm(' '.join(text(p) for p in u['h']))}")
  body=json.dumps({'n':n,'t':title,'u':units},ensure_ascii=False,separators=(',',':')).encode()
  gz=gzip.compress(body,9,mtime=0)
  open(f'{OUT}/{n:02d}.json.gz','wb').write(gz)
  index['books'].append({'n':n,'t':title.strip('۞ ').strip(),'u':rows,'size':len(gz),'sha':hashlib.sha1(body).hexdigest()[:12]})
  report.append((n,len(units),sum(1 for r in rows if r[1]),len(gz)))
open(f'{repo}/assets/data/bukhari_heads.txt','w').write('\n'.join(heads)+'\n')
json.dump(index,open(f'{repo}/assets/data/bukhari_index.json','w'),ensure_ascii=False,separators=(',',':'))
alln=[x for b in index['books'] for r in b['u'] for x in r[1]]
print('books',len(report),'units',sum(r[1] for r in report),'hadith-units',sum(r[2] for r in report),'nums',len(alln),'unique',len(set(alln)),'gz MB',sum(r[3] for r in report)/1e6,'index KB',os.path.getsize(f'{repo}/assets/data/bukhari_index.json')//1024)
