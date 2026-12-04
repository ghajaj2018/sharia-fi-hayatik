"""تنزيل المكتبة جاهزة (أُدخلت على خوادم GitHub) بدل إدخالها على اللابتوب لساعات:
  - qdrant.snapshot : التمثيلات الدلالية
  - docs.jsonl.gz   : النصوص بمراجعها
التشغيل: python -m app.restore   (أو بمسار ملفين محليين: python -m app.restore مجلد)"""
import gzip
import io
import json
import os
import sys

import httpx
import psycopg
from psycopg.types.json import Jsonb

from .common import COLLECTION, PG_DSN, QDRANT_URL
from .ingest import SCHEMA

BASE = os.environ.get('RAG_DATA_URL', 'https://github.com/ghajaj2018/sharia-fi-hayatik/releases/download/rag-data')


def fetch(name: str, local: str | None) -> bytes:
    if local:
        return open(os.path.join(local, name), 'rb').read()
    print(f'تنزيل {name} …', flush=True)
    with httpx.Client(follow_redirects=True, timeout=600) as c:
        r = c.get(f'{BASE}/{name}')
        r.raise_for_status()
        return r.content


def main():
    local = sys.argv[1] if len(sys.argv) > 1 else None
    snap = fetch('qdrant.snapshot', local)
    with httpx.Client(timeout=600) as c:
        r = c.post(f'{QDRANT_URL}/collections/{COLLECTION}/snapshots/upload?priority=snapshot',
                   files={'snapshot': ('qdrant.snapshot', io.BytesIO(snap))})
        r.raise_for_status()
    print('تمّ استرجاع التمثيلات الدلالية في Qdrant', flush=True)
    rows = gzip.decompress(fetch('docs.jsonl.gz', local)).decode('utf-8').splitlines()
    with psycopg.connect(PG_DSN, autocommit=True) as pg:
        pg.execute(SCHEMA)
        pg.execute('TRUNCATE docs')
        with pg.cursor() as cur:
            with cur.copy('COPY docs (id, kind, title, body, ref, meta, point) FROM STDIN') as cp:
                for line in rows:
                    d = json.loads(line)
                    cp.write_row((d['id'], d['kind'], d['title'], d['body'], d['ref'], Jsonb(d['meta']), d['point']))
    print(f'تمّ استرجاع {len(rows)} نصاً بمراجعها في PostgreSQL', flush=True)


if __name__ == '__main__':
    main()
