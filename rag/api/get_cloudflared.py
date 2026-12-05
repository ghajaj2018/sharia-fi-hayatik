"""تنزيل برنامج النفق cloudflared عند بناء الخادم.
نجرّب نسخاً مستقرة أقدم أولاً (قبل إضافة «الفحص المسبق» الذي علِق عندنا)، ثم الأحدث إن لم تتوفر."""
import os
import stat
import sys
import urllib.request

VERSIONS = ['2026.3.0', '2026.2.0', '2026.1.2', '2025.11.1', '2025.8.1', '2025.7.0', '2025.4.0', 'latest']
DEST = '/usr/local/bin/cloudflared'

for v in VERSIONS:
    url = ('https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64' if v == 'latest'
           else f'https://github.com/cloudflare/cloudflared/releases/download/{v}/cloudflared-linux-amd64')
    try:
        with urllib.request.urlopen(url, timeout=120) as r, open(DEST, 'wb') as f:
            f.write(r.read())
        if os.path.getsize(DEST) < 1_000_000:
            raise RuntimeError('ملف ناقص')
        os.chmod(DEST, os.stat(DEST).st_mode | stat.S_IEXEC | stat.S_IXGRP | stat.S_IXOTH)
        open('/usr/local/bin/cloudflared.version', 'w').write(v)
        print(f'cloudflared {v} OK')
        sys.exit(0)
    except Exception as e:
        print(f'cloudflared {v}: {e}')
sys.exit('تعذّر تنزيل cloudflared')
