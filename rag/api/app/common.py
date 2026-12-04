"""إعدادات مشتركة: الاتصال بـ Qdrant وPostgreSQL، ونموذج التمثيل الدلالي (Sentence Transformers)."""
import os
import re
from functools import lru_cache

QDRANT_URL = os.environ.get('QDRANT_URL', 'http://localhost:6333')
PG_DSN = os.environ.get('PG_DSN', 'postgresql://library:library-local-only@localhost:5432/library')
OLLAMA_URL = os.environ.get('OLLAMA_URL', 'http://localhost:11434')
LLM_MODEL = os.environ.get('LLM_MODEL', 'qwen2.5:3b')
EMBED_MODEL = os.environ.get('EMBED_MODEL', 'intfloat/multilingual-e5-small')
LIBRARY = os.environ.get('LIBRARY', '/library')
COLLECTION = 'library'

_D = re.compile('[ؐ-ًؚ-ٰٟۖ-ۭـ]')


def norm(s: str) -> str:
    """توحيد عربي: بلا تشكيل، والألفات ألفاً، والتاء المربوطة هاءً."""
    s = _D.sub('', s or '')
    s = re.sub('[أإآٱ]', 'ا', s).replace('ى', 'ي').replace('ة', 'ه')
    s = re.sub('[ؤئ]', 'ء', s)
    return re.sub(r'\s+', ' ', s).strip()


@lru_cache(maxsize=1)
def embedder():
    from sentence_transformers import SentenceTransformer
    return SentenceTransformer(EMBED_MODEL, device='cpu')


def _prefix(kind: str) -> str:
    # نماذج e5 تحتاج «query:» للسؤال و«passage:» للنص
    return f'{kind}: ' if 'e5' in EMBED_MODEL.lower() else ''


def embed_passages(texts):
    return embedder().encode([_prefix('passage') + t for t in texts], batch_size=32, normalize_embeddings=True, show_progress_bar=False).tolist()


def embed_query(text: str):
    return embedder().encode([_prefix('query') + text], normalize_embeddings=True, show_progress_bar=False)[0].tolist()
