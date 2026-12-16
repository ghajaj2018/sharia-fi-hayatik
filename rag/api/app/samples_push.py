"""نماذج قاف للشيخ وحيد من اللابتوب نفسه (بديل عن تشغيلها من GitHub إذا لم تعمل هناك).
يُشغَّل بالملف «٨-نماذج-قاف.bat»: يسأل الخادم المحلي الأسئلة الخمسة عشر بترويسة المرحلة التجريبية،
ثم يرفع النتائج (samples.json) إلى فرع turath-samples-out بمفتاح GitHub الموجود في ملف .env.
لا يرفع أي مفتاح: النتائج نصوص الكتب وقائمة الكتب المعتمدة فقط."""
import base64
import json
import os
import time

import httpx

from .publish import REPO, TOKEN

BASE = 'http://127.0.0.1:8000'
QUESTIONS = [
    ('العقيدة', 'معنى توحيد الألوهية'), ('العقيدة', 'إثبات صفة الاستواء على العرش'), ('العقيدة', 'الإيمان يزيد وينقص'),
    ('التفسير', 'تفسير آية الكرسي'), ('التفسير', 'تفسير إياك نعبد وإياك نستعين'), ('علوم القرآن', 'أسباب نزول آية الحجاب'),
    ('الحديث', 'شرح حديث إنما الأعمال بالنيات'), ('الحديث', 'شرح حديث الدين النصيحة'), ('الفقه', 'صفة الوضوء'),
    ('الفقه', 'حكم صلاة الجماعة'), ('الفقه', 'الفطر في السفر في رمضان'), ('السيرة', 'غزوة بدر'),
    ('الصحابة والتراجم', 'فضائل أبي بكر الصديق'), ('التاريخ', 'فتح القسطنطينية'), ('الرقائق', 'علاج قسوة القلب'),
]


def call(c, path, body=None, pilot='1'):
    h = {'X-Turath-Pilot': pilot} if pilot else {}
    r = c.post(BASE + path, json=body, headers=h) if body is not None else c.get(BASE + path, headers=h)
    try:
        return r.status_code, r.json()
    except Exception:
        return r.status_code, {}


def main():
    res = {'server': 'laptop', 'at': int(time.time())}
    with httpx.Client(timeout=600) as c:
        res['status'] = call(c, '/turath/status')[1]
        st, wl = call(c, '/turath/whitelist', pilot='refresh')
        res['whitelist'] = wl.get('items') if st == 200 else {'error': st, 'detail': wl}
        print('Whitelist ready. Waiting one minute (Qaf limit: 60 requests per minute)...', flush=True)
        time.sleep(65)
        res['closed_check'] = call(c, '/turath', {'q': 'الصبر', 'limit': 1}, pilot='')[0]
        res['samples'] = []
        for i, (cat, q) in enumerate(QUESTIONS, 1):
            st, body = call(c, '/turath', {'q': q, 'limit': 4})
            res['samples'].append({'category': cat, 'q': q, 'status': st, 'results': body.get('results'), 'detail': body.get('detail')})
            print(f'{i}/15  status {st}', flush=True)
            time.sleep(5)  # كل سؤال حتى ٥ طلبات إلى قاف
    ok = sum(1 for s in res['samples'] if s['results'])
    print(f'samples with results: {ok}/15', flush=True)
    if not TOKEN:
        print('[!] No GITHUB_TOKEN in .env - cannot upload.', flush=True)
        return
    api = f'https://api.github.com/repos/{REPO}/contents/samples.json'
    h = {'Authorization': f'Bearer {TOKEN}', 'Accept': 'application/vnd.github+json'}
    data = json.dumps(res, ensure_ascii=False, indent=1).encode()
    with httpx.Client(timeout=60) as c:
        cur = c.get(api, params={'ref': 'turath-samples-out'}, headers=h)
        sha = cur.json().get('sha') if cur.status_code == 200 else None
        r = c.put(api, headers=h, json={'message': 'نماذج قاف من اللابتوب [skip ci]', 'branch': 'turath-samples-out',
                                        'content': base64.b64encode(data).decode(), **({'sha': sha} if sha else {})})
    print('UPLOADED OK' if r.status_code < 300 else f'[!] Upload failed: GitHub {r.status_code}', flush=True)


if __name__ == '__main__':
    main()
