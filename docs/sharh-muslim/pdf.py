import sys
from playwright.sync_api import sync_playwright
src,out=sys.argv[1],sys.argv[2]
hdr='''<div style="width:100%;font-family:'Noto Sans Arabic';font-size:8.5pt;direction:rtl;display:flex;justify-content:space-between;padding:0 16mm;color:#0f4a3a"><b>الشرح الإيماني لصحيح الإمام مسلم رحمه الله</b><span style="color:#777">نموذج للعرض والمراجعة</span></div>'''
ftr='''<div style="width:100%;font-family:'Noto Sans Arabic';font-size:8.5pt;direction:rtl;display:flex;justify-content:space-between;padding:0 16mm;color:#777"><span>مشروع الشرح الإيماني لصحيح مسلم بن الحجاج رحمه الله</span><b style="color:#0f4a3a">صفحة <span class="pageNumber"></span> من <span class="totalPages"></span></b></div>'''
with sync_playwright() as p:
    b=p.chromium.launch(executable_path='/usr/bin/google-chrome',args=['--no-sandbox'])
    pg=b.new_page(); pg.goto('file://'+src); pg.wait_for_timeout(500)
    pg.pdf(path=out,format='A4',print_background=True,display_header_footer=True,header_template=hdr,footer_template=ftr,prefer_css_page_size=True)
    b.close()
