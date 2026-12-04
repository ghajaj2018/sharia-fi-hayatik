"""إدخال مكتبة التطبيق في المنظومة (مرة واحدة، أو بعد تحديث الكتب):
  - القرآن الكريم مع «التفسير الإيماني العملي» للشيخ وحيد بالي ود. إبراهيم متولي (خلاصة التفسير، ورسالة الآية، والتطبيق العملي)
  - الكتب الستة: نص الحديث وتخريجه ودرجته (يُعلَّم المقبول: الصحيحان، وما صحّحه الألباني أو حسّنه)
  - أبواب «صحيح الآداب الإسلامية» و«بداية المتفقه» بصفحاتها، ودروس «تعلّم»
تُحفظ النصوص بمراجعها في PostgreSQL، وتمثيلاتها الدلالية في Qdrant.
التشغيل: python -m app.ingest   (أو: python -m app.ingest --hadith-limit 3000 للتجربة السريعة)"""
import argparse
import glob
import json
import os
import re
import sys
import time

import psycopg
from psycopg.types.json import Jsonb
from qdrant_client import QdrantClient
from qdrant_client.models import Distance, PointStruct, VectorParams

from .common import COLLECTION, LIBRARY, PG_DSN, QDRANT_URL, embed_passages, embedder

BOOK = {'bukhari': 'صحيح البخاري', 'muslim': 'صحيح مسلم', 'abudawud': 'سنن أبي داود', 'tirmidhi': 'جامع الترمذي', 'nasai': 'سنن النسائي', 'ibnmajah': 'سنن ابن ماجه'}
TAFSIR_SOURCE = 'التفسير الإيماني العملي للقرآن – الشيخ وحيد بالي ود. إبراهيم متولي'


def load(path):
    with open(os.path.join(LIBRARY, path), encoding='utf-8') as f:
        return json.load(f)


def grade(book, grades):
    """(نص الدرجة بالعربية، مقبول؟)"""
    if book in ('bukhari', 'muslim'):
        return 'صحيح (في الصحيحين)', True
    alb = [g.split(':', 1)[1].strip() for g in grades if g.startswith('Al-Albani')]
    a = alb[0] if alb else (grades[0].split(':', 1)[1].strip() if grades else '')
    low = a.lower()
    ok = ('sahih' in low or 'hasan' in low) and not re.search('daif|da.if|munkar|mawdu|shadh', low)
    ar = a.replace('Hasan Sahih', 'حسن صحيح').replace('Sahih', 'صحيح').replace('Hasan', 'حسن').replace("Da'if", 'ضعيف').replace('Daif', 'ضعيف') \
        .replace('Munkar', 'منكر').replace('Mawdu', 'موضوع').replace('Lighairihi', 'لغيره').replace('Isnaad', 'الإسناد')
    who = 'الألباني' if alb else ''
    return (f'{ar} ({who})' if who else ar) or 'لم تُذكر', ok


def docs(hadith_limit=None):
    """كل وثائق المكتبة: (المعرّف، النوع، العنوان، النص المعروض، المرجع، بيانات، نص التمثيل)."""
    surahs = {s['number']: s['nameAr'] for s in load('assets/data/surahs.json')}
    qt = {(r[0], r[1]): r[4] for r in load('assets/data/quran.json')}
    # القرآن مع التفسير: مقطعاً مقطعاً كما في «التفسير الإيماني العملي»
    for f in sorted(glob.glob(os.path.join(LIBRARY, 'assets/manar/*.json'))):
        d = json.load(open(f, encoding='utf-8'))
        s = d.get('s')
        if not s:
            continue
        for u in d.get('u', []):
            if not isinstance(u, list) or len(u) < 5:
                continue
            a, b = u[0], u[1]
            ayat = ' '.join(f'{qt.get((s, i), "")} ({i})' for i in range(a, b + 1))
            ref = f'سورة {surahs[s]}: {a}' + (f'–{b}' if b > a else '')
            meta = {'surah': s, 'from': a, 'to': b, 'surahName': surahs[s], 'tafsir': u[2], 'message': u[3], 'apply': u[4], 'source': TAFSIR_SOURCE}
            emb = f'{ref}. {ayat}. خلاصة التفسير: {u[2]} رسالة الآية: {u[3]} التطبيق العملي: {" ".join(u[4])}'
            yield (f'ayah:{s}:{a}-{b}', 'ayah', ref, ayat, ref, meta, emb[:2000])
    # الكتب الستة
    six = load('assets/data/six_books.json')['h']
    if hadith_limit:
        six = [h for h in six if h[0] in ('bukhari', 'muslim')][:hadith_limit // 2] + [h for h in six if h[0] not in ('bukhari', 'muslim')][:hadith_limit // 2]
    for h in six:
        book, n, text, grades = h[0], h[1], h[2], h[3]
        g, ok = grade(book, grades)
        ref = f'{BOOK[book]}، رقم {n}'
        yield (f'hadith:{book}:{n}', 'hadith', ref, text, ref, {'book': book, 'bookAr': BOOK[book], 'n': n, 'grade': g, 'accepted': ok}, text[:1500])
    # أبواب الكتابين
    for bid in ('27', '01'):
        idx = load(f'assets/books/index/{bid}.json')
        title = idx['title']
        parent = ''
        for it in idx['items']:
            if it['k'] == 'b':
                parent = it['t']
            if it['k'] == 'i':
                continue
            name = it['t'] if it['k'] == 'b' or not parent else f'{parent} – {it["t"]}'
            yield (f'chapter:{bid}:{it["p"]}:{it["t"]}', 'chapter', name, f'{title}: {name}', f'{title}، صفحة {it["p"]}',
                   {'book': bid, 'bookTitle': title, 'page': it['p']}, f'{title}: {name}')
    # دروس «تعلّم» و«الحج والعمرة»
    for l in load('assets/learn/lessons.json'):
        for sec in l['sections']:
            items = [x if isinstance(x, str) else x.get('text', '') for x in sec['items']]
            body = ' '.join(i for i in items if i)
            if not body:
                continue
            yield (f'lesson:{l["id"]}:{sec["t"]}', 'lesson', f'{l["title"]} – {sec["t"]}', body, f'درس «{l["title"]}»',
                   {'lesson': l['id'], 'section': sec['t']}, f'{l["title"]} – {sec["t"]}: {body}'[:1500])


SCHEMA = '''
CREATE TABLE IF NOT EXISTS docs (
  id TEXT PRIMARY KEY, kind TEXT NOT NULL, title TEXT NOT NULL, body TEXT NOT NULL,
  ref TEXT NOT NULL, meta JSONB NOT NULL, point BIGINT UNIQUE NOT NULL
);
CREATE INDEX IF NOT EXISTS docs_kind ON docs(kind);
'''


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--hadith-limit', type=int, default=None)
    args = ap.parse_args()
    t0 = time.time()
    all_docs = list(docs(args.hadith_limit))
    print(f'وثائق المكتبة: {len(all_docs)}', flush=True)
    dim = embedder().get_sentence_embedding_dimension()
    q = QdrantClient(url=QDRANT_URL, timeout=120)
    if q.collection_exists(COLLECTION):
        q.delete_collection(COLLECTION)
    q.create_collection(COLLECTION, vectors_config=VectorParams(size=dim, distance=Distance.COSINE))
    with psycopg.connect(PG_DSN, autocommit=True) as pg:
        pg.execute(SCHEMA)
        pg.execute('TRUNCATE docs')
        B = 128
        for i in range(0, len(all_docs), B):
            batch = all_docs[i:i + B]
            vecs = embed_passages([d[6] for d in batch])
            pts = []
            with pg.cursor() as cur:
                for j, (d, v) in enumerate(zip(batch, vecs)):
                    pid = i + j + 1
                    cur.execute('INSERT INTO docs (id, kind, title, body, ref, meta, point) VALUES (%s,%s,%s,%s,%s,%s,%s) ON CONFLICT (id) DO NOTHING',
                                (d[0], d[1], d[2], d[3], d[4], Jsonb(d[5]), pid))
                    pts.append(PointStruct(id=pid, vector=v, payload={'kind': d[1], 'accepted': d[5].get('accepted', True)}))
            q.upsert(COLLECTION, pts, wait=False)
            if (i // B) % 20 == 0:
                print(f'  {i + len(batch)}/{len(all_docs)} — {int(time.time() - t0)} ث', flush=True)
    print(f'اكتمل الإدخال في {int(time.time() - t0)} ثانية', flush=True)


if __name__ == '__main__':
    sys.exit(main())
