import numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageFilter
src=Image.open('assets/channels/fatawa_banner.jpg').convert('RGB')
a=np.asarray(src).astype(float)
x0,x1,y0,y1=468,822,10,56
# ملء منطقة العنوان: مزج خطي بين الصف فوقها والصف تحتها لكل عمود
top=a[y0-4:y0,x0:x1].mean(0);bot=a[y1:y1+4,x0:x1].mean(0)
for y in range(y0,y1):
    t=(y-y0)/(y1-y0); a[y,x0:x1]=top*(1-t)+bot*t
base=Image.fromarray(a.clip(0,255).astype('uint8')).filter(ImageFilter.GaussianBlur(0))
font=ImageFont.truetype('assets/fonts/Cairo-Black.ttf',34)
names={'youtube':'على يوتيوب','site':'الموقع الرسمي','facebook':'على فيسبوك','telegram':'على تليجرام','twitter':'على تويتر (إكس)','instagram':'على انستجرام','soundcloud':'على ساوند كلاود'}
for k,v in names.items():
    im=base.copy();d=ImageDraw.Draw(im)
    text=v if k=='site' else 'القناة الرسمية '+v
    fs=34
    while True:
        font=ImageFont.truetype('assets/fonts/Cairo-Black.ttf',fs)
        w=d.textlength(text,font=font,direction='rtl',language='ar')
        if w<=340 or fs<=20: break
        fs-=1
    cx,cy=645,33
    # ظل خفيف ثم ذهبي كما في الأصل
    d.text((cx+1.5,cy+1.5),text,font=font,fill=(20,20,20),anchor='mm',direction='rtl',language='ar')
    d.text((cx,cy),text,font=font,fill=(243,200,110),anchor='mm',direction='rtl',language='ar')
    im.save(f'assets/channels/{k}_banner.jpg',quality=92)
print('ok')
