"""تصدير المكتبة بعد إدخالها (على خوادم GitHub) لتنزّلها الأجهزة جاهزة: qdrant.snapshot و docs.jsonl.gz"""
import gzip
import json
import sys

import httpx
import psycopg

from .common import COLLECTION, PG_DSN, QDRANT_URL

out = sys.argv[1] if len(sys.argv) > 1 else '/tmp'
with httpx.Client(timeout=900) as c:
    name = c.post(f'{QDRANT_URL}/collections/{COLLECTION}/snapshots').json()['result']['name']
    with c.stream('GET', f'{QDRANT_URL}/collections/{COLLECTION}/snapshots/{name}') as r, open(f'{out}/qdrant.snapshot', 'wb') as f:
        for chunk in r.iter_bytes():
            f.write(chunk)
with psycopg.connect(PG_DSN) as pg, gzip.open(f'{out}/docs.jsonl.gz', 'wt', encoding='utf-8') as f:
    for r in pg.execute('SELECT id, kind, title, body, ref, meta, point FROM docs ORDER BY point'):
        f.write(json.dumps(dict(id=r[0], kind=r[1], title=r[2], body=r[3], ref=r[4], meta=r[5], point=r[6]), ensure_ascii=False) + '\n')
print('تمّ التصدير', flush=True)
