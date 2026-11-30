#!/usr/bin/env bash
# اختبار التشغيل على هاتف أندرويد افتراضي: تثبيت، فتح، تنقّل، صور شاشة، فحص أعطال.
set -u
PKG=org.waqf.sharia_fi_hayatik
OUT=qa; mkdir -p $OUT; R=$OUT/result.txt; : > $R
log(){ echo "$*" | tee -a $R; }
shot(){ adb exec-out screencap -p > "$OUT/$1.png"; adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1; adb pull /sdcard/ui.xml "$OUT/$1.xml" >/dev/null 2>&1; }
tap_text(){ # يضغط أول عنصر يحتوي النص المطلوب (من شجرة الواجهة)
  local xy; xy=$(python3 - "$OUT/$2.xml" "$1" <<'PY'
import sys,re,xml.etree.ElementTree as E
try: t=E.parse(sys.argv[1])
except Exception: sys.exit(0)
for n in t.iter('node'):
    s=(n.get('text') or '')+' '+(n.get('content-desc') or '')
    if sys.argv[2] in s:
        a=list(map(int,re.findall(r'\d+',n.get('bounds'))));print((a[0]+a[2])//2,(a[1]+a[3])//2);break
PY
)
  if [ -n "$xy" ]; then adb shell input tap $xy; log "ضغط «$1» عند $xy"; return 0; else log "لم يُعثر على «$1»"; return 1; fi; }
alive(){ adb shell pidof $PKG >/dev/null && log "التطبيق يعمل ✓" || { log "التطبيق توقف ✗"; FAIL=1; }; }
FAIL=0
adb install -r apk/app-x86_64-release.apk && log "التثبيت ✓" || { log "التثبيت ✗"; exit 1; }
adb logcat -c
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null
sleep 30; alive; shot 1-home
tap_text "المصحف" 1-home && sleep 10; alive; shot 2-mushaf
adb shell input swipe 300 1200 800 1200 300; sleep 4; alive; shot 3-swipe-next
adb shell input swipe 800 1200 300 1200 300; sleep 4; alive; shot 4-swipe-prev
tap_text "فهرس" 4-swipe-prev && sleep 3; shot 5-index
tap_text "الكهف" 5-index && sleep 6; alive; shot 6-kahf
tap_text "أستمع" 6-kahf && sleep 3; shot 7-listen
adb shell input keyevent KEYCODE_BACK; sleep 2; adb shell input keyevent KEYCODE_BACK; sleep 2; shot 8-back
adb logcat -d > $OUT/logcat.txt
if grep -E "FATAL EXCEPTION|E/flutter" $OUT/logcat.txt > $OUT/errors.txt; then log "أخطاء في السجل ✗ ($(wc -l < $OUT/errors.txt) سطر)"; FAIL=1; else log "لا أعطال في السجل ✓"; fi
[ $FAIL = 0 ] && log SMOKE_OK || log SMOKE_FAIL
exit $FAIL
