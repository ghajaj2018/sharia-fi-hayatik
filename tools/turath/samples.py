"""نماذج المرحلة التجريبية لقاف (الضابط السادس من ضوابط الشيخ وحيد): يسأل خادم اللابتوب ١٥ سؤالاً متنوعاً
بترويسة المرحلة التجريبية، ويحفظ النتائج وقائمة الكتب المعتمدة كما طابقها فهرس قاف في ملف JSON للمراجعة."""
import json
import sys
import time
import urllib.request

QUESTIONS = [
    ('العقيدة', 'معنى توحيد الألوهية'),
    ('العقيدة', 'رؤية المؤمنين ربهم يوم القيامة'),
    ('العقيدة', 'الإيمان يزيد وينقص'),
    ('العقيدة', 'حكم التوسل بالأموات'),
    ('الفقه', 'صفة الوضوء'),
    ('الفقه', 'حكم صلاة الجماعة'),
    ('الفقه', 'نصاب زكاة الذهب والفضة'),
    ('الفقه', 'الفطر في السفر في رمضان'),
    ('التفسير', 'تفسير آية الكرسي'),
    ('التفسير', 'تفسير إياك نعبد وإياك نستعين'),
    ('التفسير', 'تفسير فإن مع العسر يسرا'),
    ('الحديث', 'شرح حديث إنما الأعمال بالنيات'),
    ('الحديث', 'شرح حديث الدين النصيحة'),
    ('الحديث', 'شرح حديث من حسن إسلام المرء تركه ما لا يعنيه'),
    ('الرقائق', 'علاج قسوة القلب'),
]


def call(url, body=None, pilot='1'):
    req = urllib.request.Request(url, data=json.dumps(body, ensure_ascii=False).encode() if body else None,
                                 headers={'Content-Type': 'application/json', 'X-Turath-Pilot': pilot})
    try:
        with urllib.request.urlopen(req, timeout=90) as r:
            return r.status, json.loads(r.read().decode())
    except urllib.error.HTTPError as e:
        return e.code, json.loads(e.read().decode() or '{}')


def main(out):
    with urllib.request.urlopen('https://raw.githubusercontent.com/ghajaj2018/sharia-fi-hayatik/server-url/server.json', timeout=20) as r:
        base = json.loads(r.read().decode())['url'].rstrip('/')
    res = {'server': base, 'at': int(time.time())}
    res['status'] = call(base + '/turath/status')[1]
    st, wl = call(base + '/turath/whitelist', pilot='refresh')
    res['whitelist'] = wl.get('items') if st == 200 else {'error': st, 'detail': wl}
    res['closed_check'] = call(base + '/turath', {'q': 'الصبر', 'limit': 1}, pilot='')[0]
    res['samples'] = []
    for cat, q in QUESTIONS:
        st, body = call(base + '/turath', {'q': q, 'limit': 4})
        res['samples'].append({'category': cat, 'q': q, 'status': st, 'results': body.get('results'), 'detail': body.get('detail')})
        time.sleep(2)
    json.dump(res, open(out, 'w'), ensure_ascii=False, indent=1)
    ok = sum(1 for s in res['samples'] if s['results'])
    print(f'samples with results: {ok}/{len(QUESTIONS)}')


if __name__ == '__main__':
    main(sys.argv[1])
