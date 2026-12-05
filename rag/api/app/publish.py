"""النفق ونشر عنوان الخادم للتطبيق.
يشغّل الخادم برنامج النفق cloudflared بنفسه، ويلتقط العنوان المؤقت (trycloudflare.com) من سطوره،
ثم يكتبه في فرع server-url من المستودع (ملف server.json) بمفتاح GitHub الذي يضعه المالك في ملف .env.
ويراقب النفق: إن لم يُعطِ عنواناً خلال دقيقتين، أو قال إن النفق غير موجود (بعد نوم الجهاز أو انقطاع الإنترنت)،
أو توقف العنوان عن الرد، أعاد تشغيله فيأخذ عنواناً جديداً ويُنشر تلقائياً. لا يرسل شيئاً غير العنوان."""
import base64
import json
import os
import re
import shutil
import subprocess
import threading
import time

import httpx

TOKEN = os.environ.get('GITHUB_TOKEN', '').strip()
REPO = os.environ.get('GITHUB_REPO', 'ghajaj2018/sharia-fi-hayatik')
TUNNEL = os.environ.get('TUNNEL', 'on').strip().lower() not in ('off', '0', 'no', '')
URL_RE = re.compile(r'https://[a-z0-9-]+\.trycloudflare\.com')
DEAD = ('Tunnel not found', 'failed to request quick Tunnel', 'failed to unmarshal quick Tunnel')
state = {'url': None, 'published': None, 'error': None, 'tunnel': 'off', 'restarts': 0}
_lock = threading.Lock()


def _publish(url: str):
    api = f'https://api.github.com/repos/{REPO}/contents/server.json'
    h = {'Authorization': f'Bearer {TOKEN}', 'Accept': 'application/vnd.github+json'}
    with httpx.Client(timeout=30) as c:
        cur = c.get(api, params={'ref': 'server-url'}, headers=h)
        sha = cur.json().get('sha') if cur.status_code == 200 else None
        body = json.dumps({'url': url, 'updated': int(time.time())}, ensure_ascii=False)
        r = c.put(api, headers=h, json={'message': 'عنوان خادم البحث الذكي', 'branch': 'server-url',
                                        'content': base64.b64encode(body.encode()).decode(), **({'sha': sha} if sha else {})})
        if r.status_code >= 400:
            raise RuntimeError(f'GitHub {r.status_code}: {r.text[:150]}')


def _publisher():
    """ينشر العنوان كلما تغيّر، ويعيد المحاولة كل دقيقة إن فشل."""
    while True:
        url = state['url']
        if url and url != state['published'] and TOKEN:
            try:
                _publish(url)
                state['published'] = url
                state['error'] = None
                print(f'نُشر عنوان الخادم: {url}', flush=True)
            except Exception as e:
                state['error'] = str(e)[:200]
        elif not TOKEN:
            state['error'] = 'لا يوجد GITHUB_TOKEN في ملف .env'
        time.sleep(20 if url != state['published'] else 60)


def _run_once():
    """يشغّل النفق مرة واحدة ويعود حين يجب إعادة تشغيله."""
    proc = subprocess.Popen(['cloudflared', 'tunnel', '--no-autoupdate', '--url', 'http://127.0.0.1:8000'],
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, bufsize=1)
    state['tunnel'] = 'starting'
    started = time.time()
    reason = {'why': None}

    def reader():
        for line in proc.stdout:
            m = URL_RE.search(line)
            if m and 'api.trycloudflare.com' not in m.group(0):
                with _lock:
                    state['url'] = m.group(0)
                    state['tunnel'] = 'up'
            if any(d in line for d in DEAD):
                reason['why'] = line.strip()[-160:]
        reason['why'] = reason['why'] or 'توقف برنامج النفق'

    threading.Thread(target=reader, daemon=True).start()
    fails = 0
    while True:
        time.sleep(15)
        if proc.poll() is not None or (reason['why'] and 'Tunnel not found' in reason['why']):
            break
        if state['tunnel'] != 'up':
            if time.time() - started > 120:
                reason['why'] = 'لم يُعطِ النفق عنواناً خلال دقيقتين'
                break
            continue
        # فحص كل ثلاث دقائق تقريباً أن العنوان العام يرد فعلاً
        if int(time.time() - started) % 180 < 15:
            try:
                ok = httpx.get(f"{state['url']}/health", timeout=20).status_code == 200
            except Exception:
                ok = False
            fails = 0 if ok else fails + 1
            if fails >= 3:
                reason['why'] = 'العنوان العام لا يرد'
                break
    try:
        proc.kill()
    except Exception:
        pass
    state['tunnel'] = 'restarting'
    state['url'] = None
    state['error'] = f"إعادة تشغيل النفق: {reason['why']}"
    print(state['error'], flush=True)


def _tunnel_loop():
    while True:
        try:
            _run_once()
        except Exception as e:
            state['error'] = f'النفق: {str(e)[:150]}'
        state['restarts'] += 1
        time.sleep(10)


def start():
    if not TUNNEL or not shutil.which('cloudflared'):
        state['tunnel'] = 'off'
        return
    threading.Thread(target=_tunnel_loop, daemon=True).start()
    threading.Thread(target=_publisher, daemon=True).start()
