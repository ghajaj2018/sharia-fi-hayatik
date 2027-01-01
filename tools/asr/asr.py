# تفريغ تسجيل تنبيهات الشيخ وحيد بأوقات الكلمات، لقصّ كل جملة في ملف (أمر المالك ١ يناير ٢٠٢٧)
import json, sys
from faster_whisper import WhisperModel
m = WhisperModel('medium', device='cpu', compute_type='int8')
segs, info = m.transcribe(sys.argv[1], language='ar', word_timestamps=True, vad_filter=False, beam_size=5)
out = []
for s in segs:
    out.append({'start': s.start, 'end': s.end, 'text': s.text, 'words': [{'w': w.word, 's': w.start, 'e': w.end} for w in (s.words or [])]})
json.dump(out, open(sys.argv[2], 'w'), ensure_ascii=False, indent=1)
print(len(out))
