# يصنع ملفات صوتية بصوت رجل بالعربية الفصحى لكل عبارة ثابتة في التنبيهات (أمر المالك ٣١ ديسمبر ٨:٤٤ ص).
# المدخل: build/phrases.txt (عبارة في كل سطر، من test/spoken_phrases_test.dart). المخرج: android_extra/res/raw/say_<md5[:12]>.mp3
import asyncio, hashlib, os, subprocess, sys
import edge_tts

VOICE = os.environ.get('VOICE', 'ar-SA-HamedNeural')  # صوت رجل يقرأ الفصحى
OUT = 'android_extra/res/raw'

def name(t):
    return 'say_' + hashlib.md5(t.encode('utf-8')).hexdigest()[:12]

async def one(t):
    n = name(t)
    tmp = f'/tmp/{n}.mp3'
    await edge_tts.Communicate(t, VOICE, rate='-8%').save(tmp)
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', tmp, '-af',
                    'silenceremove=start_periods=1:start_threshold=-50dB,areverse,silenceremove=start_periods=1:start_threshold=-50dB,areverse,loudnorm=I=-16:TP=-1.5',
                    '-ac', '1', '-ar', '44100', '-b:a', '64k', f'{OUT}/{n}.mp3'], check=True)
    print(n, t)

async def main():
    lines = [l.strip() for l in open('build/phrases.txt', encoding='utf-8') if l.strip()]
    for t in lines:
        await one(t)
    if not lines:
        sys.exit('لا عبارات')

asyncio.run(main())
