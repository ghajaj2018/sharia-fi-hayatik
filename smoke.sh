#!/usr/bin/env bash
# اختبار التشغيل: تثبيت التطبيق وفتحه والتقاط صور الشاشة وفحص الأعطال.
set -u
PKG=org.waqf.sharia_fi_hayatik
shot(){ adb exec-out screencap -p > "$1.png"; echo "SHOT_BEGIN $1"; base64 -w0 "$1.png"; echo; echo "SHOT_END $1"; }
crash(){ if adb logcat -d | grep -E "FATAL EXCEPTION|E/flutter" ; then echo "CRASH_FOUND"; return 1; fi; return 0; }
adb install -r apk/app-x86_64-release.apk || exit 1
adb logcat -c
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1
sleep 30
adb shell pidof $PKG || { echo APP_NOT_RUNNING; exit 1; }
adb shell wm size
shot home
crash || exit 1
echo SMOKE_OK
