"""نشر عنوان الخادم للتطبيق: يقرأ العنوان المؤقت من Cloudflare Tunnel، وكلما تغيّر كتبه في
فرع server-url من المستودع (ملف server.json) بمفتاح GitHub يضعه المالك في ملف .env.
لا يرسل شيئاً آخر، ولا يعمل إن لم يوجد المفتاح."""
import base64
import json
import os
import threading
import time

import httpx

TOKEN = os.environ.get('GITHUB_TOKEN', '').strip()
REPO = os.environ.get('GITHUB_REPO', 'ghajaj2018/sharia-fi-hayatik')
METRICS = os.environ.get('TUNNEL_METRICS', 'http://tunnel:2000')
state = {'url': None, 'published': None, 'error': None}


def _publish(url: str):
    api = f'https://api.github.com/repos/{REPO}/contents/server.json'
    h = {'Authorization': f'Bearer {TOKEN}', 'Accept': 'application/vnd.github+json'}
    with httpx.Client(timeout=30) as c:
        cur = c.get(api, params={'ref': 'server-url'}, headers=h)
        sha = cur.json().get('sha') if cur.status_code == 200 else None
        body = json.dumps({'url': url, 'updated': int(time.time())}, ensure_ascii=False)
        r = c.put(api, headers=h, json={'message': 'عنوان خادم البحث الذكي', 'branch': 'server-url',
                                        'content': base64.b64encode(body.encode()).decode(), **({'sha': sha} if sha else {})})
        r.raise_for_status()


def _loop():
    while True:
        try:
            host = httpx.get(f'{METRICS}/quicktunnel', timeout=10).json().get('hostname')
            if host:
                url = f'https://{host}'
                state['url'] = url
                if url != state['published']:
                    _publish(url)
                    state['published'] = url
                    state['error'] = None
                    print(f'نُشر عنوان الخادم: {url}', flush=True)
        except Exception as e:
            state['error'] = str(e)[:200]
        time.sleep(60)


def start():
    if TOKEN:
        threading.Thread(target=_loop, daemon=True).start()
