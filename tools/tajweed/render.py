import sys, subprocess, html
sys.path.insert(0,'/tmp/tb')
from content import BOARDS
from PIL import Image
AR='٠١٢٣٤٥٦٧٨٩'
def ar(n): return ''.join(AR[int(c)] for c in str(n))
NAMES={10.5:'العاشر',1:'الأول',2:'الثاني',3:'الثالث',4:'الرابع',5:'الخامس',6:'السادس',7:'السابع',8:'الثامن',9:'التاسع',10:'العاشر',11:'الحادي عشر',12:'الثاني عشر'}
CSS='''@font-face{font-family:C;src:url(Cairo-Black.ttf)}@font-face{font-family:N;src:url(NotoNaskhArabic-Bold.ttf)}
html{background:#010203;overflow:hidden}body{margin:0;width:1254px;font-family:N;overflow:hidden}.grid>*{min-width:0}li span{min-width:0;overflow-wrap:anywhere}
.wrap{background:linear-gradient(#3f9a3f,#2f8a3a 40%,#3a9a45);border-left:10px solid #c9a84a;border-right:10px solid #c9a84a;box-sizing:border-box;padding:6px 22px 14px}
.head{position:relative;height:200px;background:url(head.png) no-repeat}
.ttl{position:absolute;left:232px;top:46px;width:796px;height:118px;border-radius:40px;background:radial-gradient(#13702f,#0b4f20);display:flex;flex-direction:column;align-items:center;justify-content:center}
.ttl small{font-family:C;color:#fff;font-size:24px;line-height:1.1}.ttl b{font-family:C;color:#ffe066;font-size:52px;line-height:1.25;text-shadow:0 2px 0 #0006}
.sub{text-align:center;margin:2px auto 12px;width:max-content;background:#fff7d6;border:3px solid #c9a84a;border-radius:24px;padding:2px 30px;font-family:C;font-size:26px;color:#0b4f20}
.grid{display:grid;grid-template-columns:1fr 1fr;gap:16px}
.card{background:#fffdf4;border:4px solid;border-radius:22px;padding:0 16px 14px;box-shadow:0 3px 6px #0003}
.card.w{grid-column:1/3}
.h{margin:12px auto 8px;width:max-content;max-width:96%;color:#fff;font-family:C;font-size:26px;line-height:1.35;padding:4px 22px;border-radius:18px;text-align:center;box-shadow:0 2px 0 #0004}
.d{font-size:25px;line-height:1.7;color:#1b1b1b;text-align:center}
ul{list-style:none;margin:6px 0 0;padding:0;display:flex;flex-direction:column;gap:7px}
li{border-radius:14px;padding:4px 12px;font-size:24px;line-height:1.6;color:#1b1b1b;display:flex;gap:10px;align-items:baseline}
li i{font-style:normal;flex:none;width:34px;height:34px;border-radius:50%;color:#fff;font-family:C;font-size:20px;display:flex;align-items:center;justify-content:center}
.big{margin:10px auto 2px;text-align:center;font-family:N;font-size:38px;color:#b3261e;background:#fff;border:2px dashed;border-radius:16px;padding:4px 10px;line-height:1.6}
.sec{grid-column:1/3;text-align:center;font-family:C;font-size:27px;color:#fff;background:#0b4f20;border:3px solid #c9a84a;border-radius:20px;padding:4px 12px}
.foot{position:relative;height:129px;background:url(foot.png) no-repeat;margin:0 -32px -14px}
.ft{position:absolute;left:272px;top:30px;width:722px;height:62px;border-radius:20px;background:#0d5a2b;display:flex;align-items:center;justify-content:center;font-family:C;color:#fff;font-size:22px}
'''
def light(c):
    c=c.lstrip('#'); r,g,b=int(c[0:2],16),int(c[2:4],16),int(c[4:6],16)
    return '#%02x%02x%02x'%tuple(int(v+(255-v)*.86) for v in (r,g,b))
def card(x):
    c=x['c']; o=[f'<div class="card{" w" if x.get("w") else ""}" style="border-color:{c}"><div class="h" style="background:{c}">{html.escape(x["t"])}</div>']
    if x.get('d'): o.append(f'<div class="d">{html.escape(x["d"])}</div>')
    if x.get('l'):
        o.append('<ul>'+''.join(f'<li style="background:{light(c)}"><i style="background:{c}">{ar(i+1)}</i><span>{html.escape(t)}</span></li>' for i,t in enumerate(x['l']))+'</ul>')
    if x.get('d2'): o.append(f'<div class="d">{html.escape(x["d2"])}</div>')
    if x.get('big'): o.append(f'<div class="big" style="border-color:{c}">{html.escape(x["big"])}</div>')
    o.append('</div>'); return ''.join(o)
for b in BOARDS:
    n,t,sub,cards=b[:4]; sec=b[4] if len(b)>4 else None
    # بطاقة وحيدة قبل بطاقة عريضة أو في الآخر تُعرض عريضة، فلا يبقى فراغ
    run=0
    for i,x in enumerate(cards):
        nxt_wide = i+1>=len(cards) or cards[i+1].get('w') or (sec and ((n==4 and i+1==1) or (n==7 and cards[i+1]['t'].startswith('٨.'))))
        if x.get('w'): run=0; continue
        run+=1
        if nxt_wide and run%2==1: x['w']=1; run=0
    body=[]
    for i,x in enumerate(cards):
        if sec and ((n==4 and i==1) or (n==7 and x['t'].startswith('٨.'))): body.append(f'<div class="sec">{html.escape(sec)}</div>')
        body.append(card(x))
    h=f'''<!DOCTYPE html><html lang="ar" dir="rtl"><head><meta charset="utf-8"><style>{CSS}</style></head><body><div class="wrap" style="padding-top:0">
<div class="head" style="margin:0 -32px"><div class="ttl"><small>الباب {NAMES[n]}</small><b>{t}</b></div></div>
<div class="sub">{sub}</div><div class="grid">{''.join(body)}</div>
<div class="foot"><div class="ft">من كتاب «البداية في علم التجويد» · بتقديم الشيخ وحيد بالي</div></div></div></body></html>'''
    nm=('%02d'%n) if n==int(n) else '10b'
    p=f'/tmp/tb/b{nm}.html'; open(p,'w').write(h)
    out=f'/tmp/tb/b{nm}.png'
    subprocess.run(['google-chrome','--headless','--no-sandbox','--disable-gpu','--hide-scrollbars','--allow-file-access-from-files','--window-size=1254,6000',f'--screenshot={out}','file://'+p],stderr=subprocess.DEVNULL,stdout=subprocess.DEVNULL)
    im=Image.open(out).convert('RGB'); px=im.load(); H=im.height
    y=H-1
    while y>0 and px[600,y]==(1,2,3): y-=1
    im.crop((0,0,1254,y+1)).save(out)
    print(n, y+1)
