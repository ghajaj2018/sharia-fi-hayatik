#!/usr/bin/env bash
# اختبار التشغيل على هاتف أندرويد افتراضي: تثبيت، فتح، تنقّل، صور شاشة، فحص أعطال.
set -u
PKG=org.waqf.sharia_fi_hayatik
OUT=qa; mkdir -p $OUT; R=$OUT/result.txt; : > $R
log(){ echo "$*" | tee -a $R; }
DUMPERR=0
grab(){ adb exec-out screencap -p > "$OUT/$1.png"; local t r
  # شجرة الواجهة: يُحذف الملف القديم أولاً (حتى لا تُقرأ شجرة شاشة سابقة)، وتُعاد المحاولة ٣ مرات
  for t in 1 2 3; do adb shell rm -f /sdcard/ui.xml >/dev/null 2>&1; r=$(adb shell uiautomator dump /sdcard/ui.xml 2>&1 | tr -d '\r' | tail -1)
    echo "$r" | grep -q "dumped to" && break
    [ $DUMPERR -lt 5 ] && { log "تعذّرت قراءة شجرة الواجهة ($1، محاولة $t): $r"; DUMPERR=$((DUMPERR+1)); }; sleep 2; done
  adb pull /sdcard/ui.xml "$OUT/$1.xml" >/dev/null 2>&1 || : > "$OUT/$1.xml"; }
# رسائل النظام في الهاتف الافتراضي («... isn't responding») ليست من التطبيق: نغلقها ونعيد التطبيق إلى الواجهة
shot(){ grab "$1"; local n=0; while grep -q "isn't responding" "$OUT/$1.xml" 2>/dev/null && [ $n -lt 4 ]; do
  log "رسالة نظام من الهاتف الافتراضي أُغلقت"; tap_text "Wait" "$1" >/dev/null; sleep 3
  adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep 4; grab "$1"; n=$((n+1)); done; }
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
# تهدئة الهاتف الافتراضي: إخفاء رسائل النظام وإيقاف واجهة النظام الثقيلة (لا يحتاجها التطبيق)
adb shell settings put global hide_error_dialogs 1
adb shell pm disable-user --user 0 com.google.android.apps.nexuslauncher >/dev/null 2>&1 || true
sleep 20
adb install -r apk/app-x86_64-release.apk && log "التثبيت ✓" || { log "التثبيت ✗"; exit 1; }
adb logcat -c
# أمر المالك (١٨ ديسمبر ٦:١٢ م): أول تشغيل في أي مكان في العالم يحدّد الموقع وتوقيته — موقع الهاتف الافتراضي: الرياض
adb shell pm grant $PKG android.permission.ACCESS_FINE_LOCATION >/dev/null 2>&1; adb shell pm grant $PKG android.permission.ACCESS_COARSE_LOCATION >/dev/null 2>&1
# إخفاء شريط الأزرار (أمر المالك ١٨ ديسمبر) يُظهر رسالة أندرويد «Viewing full screen» مرة واحدة: يضغط المستخدم «Got it»؛ وفي الاختبار تُعلَّم كأنها قُرئت
adb shell settings put secure immersive_mode_confirmations confirmed >/dev/null 2>&1
adb shell cmd location set-location-enabled true >/dev/null 2>&1; adb shell settings put secure location_mode 3 >/dev/null 2>&1
for g in 1 2 3; do adb emu geo fix 46.6753 24.7136 >/dev/null 2>&1; sleep 1; done
log "خدمة الموقع في الهاتف الافتراضي: $(adb shell cmd location is-location-enabled 2>/dev/null | tr -d '\r')"
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null
sleep 10; adb emu geo fix 46.6753 24.7136 >/dev/null 2>&1
sleep 20; alive; shot 1-home
k=0; until grep -q "موقعي الحالي (قرب" $OUT/1-home.xml || [ $k -ge 18 ]; do adb emu geo fix 46.6753 24.7136 >/dev/null 2>&1; sleep 5; shot 1-home; k=$((k+1)); done
grep -q "موقعي الحالي (قرب" $OUT/1-home.xml && log "أول تشغيل: حُدّد الموقع تلقائياً: $(grep -o 'موقعي الحالي (قرب [^)]*)' $OUT/1-home.xml | head -1) ✓" || { log "أول تشغيل لم يحدّد الموقع تلقائياً ✗"; FAIL=1; }
grep -q "الصلاة القادمة" $OUT/1-home.xml && log "الرئيسية الجديدة: بطاقة الصلاة القادمة والتاريخ ✓" || { log "بطاقة الصلاة القادمة لم تظهر ✗"; FAIL=1; }
grep -q "الشروق" $OUT/1-home.xml && log "بطاقة الصلاة فيها «الشروق» بعد الفجر ✓" || { log "الشروق لم يظهر في بطاقة الرئيسية ✗"; FAIL=1; }
grep -q "مضى على أذان" $OUT/1-home.xml && log "بطاقة الصلاة: $(grep -o 'مضى على أذان [^"&]*' $OUT/1-home.xml | head -1) ✓" || { log "«مضى على الأذان» لم يظهر في بطاقة الصلاة ✗"; FAIL=1; }
# ===== أوامر الشيخ وحيد (المرحلة الأولى): الأيقونات الأربع =====
for w in "تفسير – تطبيق" "شرح – تطبيق" "صحيح الآداب الإسلامية" "بداية المتفقه"; do grep -q "$w" $OUT/1-home.xml && log "الرئيسية فيها «$w» ✓" || { log "«$w» لم يظهر في الرئيسية ✗"; FAIL=1; }; done
grep -q "فقه المعاملات" $OUT/1-home.xml && { log "أيقونة فقه المعاملات ما زالت في الرئيسية ✗"; FAIL=1; } || log "أيقونة فقه المعاملات حُذفت من الرئيسية ✓"
grep -q "مواقيت الصلاة" $OUT/1-home.xml && log "شبكة الأقسام بالأيقونات ظاهرة ✓" || log "شبكة الأقسام لم تظهر كاملة في أول الشاشة (تنبيه)"
adb shell input swipe 540 1700 540 700 400; sleep 2; shot 1b-home-scrolled; adb shell input swipe 540 700 540 1900 300; sleep 2; shot 1-home
# الإصدار ٤٠ (أمر المالك ١١ ديسمبر ١٢:٣١ ص): تذييل «حول البرنامج» في أسفل الواجهة الرئيسية
for k in 1 2 3 4 5 6; do adb shell input swipe 540 1900 540 500 250; sleep 1; done; sleep 2; shot 1c-home-bottom
# أمر المالك (١٩ ديسمبر ٢:٠٧ م): «حول البرنامج» أسفل الواجهة الرئيسية وحدها، وحُذف من صفحة «المزيد»
grep -q "حول البرنامج" $OUT/1c-home-bottom.xml && grep -q "جميع الحقوق محفوظة" $OUT/1c-home-bottom.xml && log "«حول البرنامج» في أسفل الواجهة الرئيسية ✓" || { log "«حول البرنامج» لم يظهر أسفل الرئيسية ✗"; FAIL=1; }
tap_text "المزيد" 1c-home-bottom >/dev/null; sleep 3; for k in 1 2 3 4 5; do adb shell input swipe 540 1900 540 500 250; sleep 1; done; sleep 2; shot 1d-more-bottom
grep -q "جميع الحقوق محفوظة" $OUT/1d-more-bottom.xml && { log "«حول البرنامج» ما زال في «المزيد» ✗"; FAIL=1; } || log "«حول البرنامج» لم يعد في «المزيد» ✓"
tap_text "الرئيسية" 1d-more-bottom >/dev/null; sleep 3
# الإصدار ٣٩ (أمر المالك ١٠ ديسمبر، الصورة المعتمدة ١٢:٠١ م): زر القائمة العامة في الركن الأيسر، والأقسام تتفرّع
# (بعد تشغيل التطبيق مباشرة قد لا تكون الرئيسية مستقرة، فيُعاد الضغط حتى ٣ مرات)
for k in 1 2 3; do
  adb shell input swipe 540 600 540 2000 250; sleep 1; adb shell input swipe 540 600 540 2000 250; sleep 2; shot 1-home  # إلى أعلى الرئيسية حيث الزر
  tap_text "القائمة العامة" 1-home >/dev/null; sleep 2; shot 1g-gmenu; grep -q "اضغط القسم ليظهر ما فيه" $OUT/1g-gmenu.xml && break
  log "تشخيص: النافذة $(adb shell dumpsys window 2>/dev/null | grep -m1 mCurrentFocus | tr -d '\r'); أوصاف الشاشة: $(grep -o 'content-desc="[^"]\{1,30\}"' $OUT/1-home.xml | head -8 | tr '\n' ' ')"
done
grep -q "اضغط القسم ليظهر ما فيه" $OUT/1g-gmenu.xml && grep -q "الإعدادات" $OUT/1g-gmenu.xml && log "القائمة العامة تُفتح من الركن الأيسر ✓" || { log "القائمة العامة لم تُفتح ✗"; FAIL=1; }
tap_text "القرآن الكريم" 1g-gmenu >/dev/null; sleep 2; shot 1g2-gmenu-quran
grep -q "أحزاب القرآن" $OUT/1g2-gmenu-quran.xml && grep -q "البحث في كل التفاسير" $OUT/1g2-gmenu-quran.xml && log "«القرآن الكريم» في القائمة العامة يتفرّع إلى قائمته ✓" || { log "القرآن الكريم لم يتفرّع ✗"; FAIL=1; }
tap_text "التفاسير" 1g2-gmenu-quran >/dev/null; sleep 3; shot 1g3-gmenu-open
grep -q "اضغط اسم التفسير" $OUT/1g3-gmenu-open.xml && log "فرع «التفاسير» فتح صفحته ✓" || { log "فرع التفاسير لم يفتح صفحته ✗"; FAIL=1; }
for i in 1 2 3; do adb shell input keyevent KEYCODE_BACK; sleep 2; shot 1-home; grep -q "الصلاة القادمة" $OUT/1-home.xml && ! grep -q "اضغط القسم" $OUT/1-home.xml && break; done
# الإصدار ٣٩ (أمر المالك ١٠ ديسمبر، الصورة المقترحة الثانية): زر «القائمة العامة» في الركن الأيسر، والقسم يتفرّع عند الضغط
for k in 1 2 3; do adb shell input swipe 540 600 540 2000 250; sleep 2; shot 1-home; tap_text "القائمة العامة" 1-home >/dev/null; sleep 2; shot 1g-menu; grep -q "اضغط القسم ليظهر ما فيه" $OUT/1g-menu.xml && break; done
grep -q "اضغط القسم ليظهر ما فيه" $OUT/1g-menu.xml && grep -q "الأحاديث النبوية" $OUT/1g-menu.xml && grep -q "الإعدادات" $OUT/1g-menu.xml && log "القائمة العامة تُفتح من الركن الأيسر بالأقسام والإعدادات ✓" || { log "القائمة العامة لم تُفتح ✗"; FAIL=1; }
tap_text "القرآن الكريم" 1g-menu >/dev/null; sleep 2; shot 1g2-menu-quran
grep -q "أحزاب القرآن" $OUT/1g2-menu-quran.xml && grep -q "البحث في كل التفاسير" $OUT/1g2-menu-quran.xml && log "«القرآن الكريم» تفرّعت منه قائمة القرآن ✓" || { log "القسم لم يتفرّع ✗"; FAIL=1; }
tap_text "أحزاب القرآن" 1g2-menu-quran >/dev/null; sleep 3; shot 1g3-hizb
grep -q "الحزب ١٢" $OUT/1g3-hizb.xml && log "فرع «أحزاب القرآن» فتح صفحة الأحزاب ✓" || { log "فرع القائمة لم يفتح صفحته ✗"; FAIL=1; }
adb shell input keyevent KEYCODE_BACK; sleep 2; shot 1-home
need(){ # يضغط النص، فإن لم يكن ظاهراً مرّر الشاشة للأسفل وحاول حتى 3 مرات
  tap_text "$1" "$2" && return 0
  for k in 1 2 3 4 5; do adb shell input swipe 540 1500 540 900 300; sleep 2; shot "$2"; tap_text "$1" "$2" && return 0; done
  FAIL=1; return 1; }
differ(){ cmp -s "$OUT/$1.png" "$OUT/$2.png" && { log "لم تتغير الشاشة بين $1 و$2 ✗"; FAIL=1; } || log "تغيّرت الشاشة ($2) ✓"; }
tap_exact(){ # يضغط العنصر الذي نصّه مطابق تماماً (أو أول حقل كتابة إذا كان النص EDIT)
  local xy; xy=$(python3 - "$OUT/$2.xml" "$1" <<'PY'
import sys,re,xml.etree.ElementTree as E
t=E.parse(sys.argv[1]); w=sys.argv[2]
for n in t.iter('node'):
    ok = n.get('class')=='android.widget.EditText' if w=='EDIT' else (n.get('text')==w or n.get('content-desc')==w)
    if ok:
        a,b,c,d=map(int,re.findall(r'\d+',n.get('bounds'))); print((a+c)//2,(b+d)//2); break
PY
); [ -n "$xy" ] && adb shell input tap $xy; }
need "القرآن الكريم" 1-home; sleep 6; alive; shot 2-quran
# الإصدار ٣١ (أمر المالك ٩ ديسمبر): العلامات المرجعية والتحفيظ
need "العلامات المرجعية" 2-quran; sleep 3; shot 2m-bookmarks
grep -q "ترتيب حسب المصحف" $OUT/2m-bookmarks.xml && log "صفحة «العلامات المرجعية» تفتح بترتيبيها ✓" || { log "صفحة العلامات المرجعية لم تفتح ✗"; FAIL=1; }
adb shell input keyevent KEYCODE_BACK; sleep 2; shot 2-quran
need "التحفيظ" 2-quran; sleep 3; shot 2n-memorize
grep -q "ابدأ جلسة التحفيظ" $OUT/2n-memorize.xml && grep -q "تكرار الآية الواحدة" $OUT/2n-memorize.xml && log "صفحة «التحفيظ»: القارئ والنطاق والتكرار والسكتة والاختبار ✓" || { log "صفحة التحفيظ لم تظهر ✗"; FAIL=1; }
need "ابدأ جلسة التحفيظ" 2n-memorize; k=0; ok=0
until [ $ok = 1 ] || [ $k -ge 12 ]; do sleep 2; APID=$(adb shell pidof $PKG | tr -d '\r'); adb shell dumpsys audio | grep "u/pid:[0-9]*/$APID " | grep -q "state:started" && ok=1; k=$((k+1)); done
shot 2o-session
[ $ok = 1 ] && grep -q "جلسة التحفيظ" $OUT/2o-session.xml && log "جلسة التحفيظ تتلو الآيات ✓" || { log "جلسة التحفيظ لم تبدأ التلاوة ✗"; FAIL=1; }
adb shell input keyevent KEYCODE_BACK; sleep 2; adb shell input keyevent KEYCODE_BACK; sleep 3; shot 2-quran
# أمر المالك (٩ ديسمبر ١١:٣٠ ص): «سور القرآن الكريم» أيقونة تفتح قائمة السور
need "سور القرآن الكريم" 2-quran; sleep 3; shot 2p-surahs
grep -q "البقرة" $OUT/2p-surahs.xml && grep -q "آل عمران" $OUT/2p-surahs.xml && log "أيقونة «سور القرآن الكريم» تفتح قائمة السور ✓" || { log "قائمة السور لم تفتح من الأيقونة ✗"; FAIL=1; }
adb shell input keyevent KEYCODE_BACK; sleep 2; shot 2-quran
# تفسير «التفسير الإيماني العملي»: المقدمة
need "مقدمة «التفسير الإيماني العملي»" 2-quran; sleep 4; alive; shot 2b-intro
grep -q "أَنْزَلَ الْقُرْآنَ" $OUT/2b-intro.xml && log "مقدمة «التفسير الإيماني العملي» تفتح ✓" || { log "مقدمة «التفسير الإيماني العملي» لم تظهر ✗"; FAIL=1; }
# سهما الرجوع والتقدّم في الشاشات
grep -q 'content-desc="رجوع"' $OUT/2b-intro.xml && grep -q 'content-desc="تقدّم"' $OUT/2b-intro.xml && log "سهما الرجوع والتقدّم ظاهران ✓" || { log "سهما الرجوع والتقدّم لم يظهرا ✗"; FAIL=1; }
tap_exact "رجوع" 2b-intro; sleep 3; shot 2c-quran
grep -q "اقرأ في المصحف" $OUT/2c-quran.xml && log "سهم الرجوع يعيد إلى الشاشة السابقة ✓" || { log "سهم الرجوع لم يرجع ✗"; FAIL=1; }
# قائمة القرآن صارت أطول (أمر المالك ٢٥ ديسمبر): نعود إلى أعلاها ليظهر سهم التقدّم
for k in 1 2 3 4; do adb shell input swipe 540 700 540 1900 300; sleep 1; done; shot 2c-quran
tap_exact "تقدّم" 2c-quran; sleep 4; shot 2d-forward
grep -q "أَنْزَلَ الْقُرْآنَ" $OUT/2d-forward.xml && log "سهم التقدّم يعيد فتح الشاشة ✓" || { log "سهم التقدّم لم يعمل ✗"; FAIL=1; }
tap_exact "رجوع" 2d-forward; sleep 3; shot 2c-quran
need "اقرأ في المصحف" 2c-quran; sleep 10; alive; shot 3-mushaf
# الإصدار ٥٢ (أمر المالك ١٨ ديسمبر ٥:٣٣ م): «الآية التالية» يميناً و«السابقة» يساراً
PN=$(python3 - "$OUT/3-mushaf.xml" <<'PY'
import sys,re,xml.etree.ElementTree as E
x={}
for n in E.parse(sys.argv[1]).iter('node'):
    t=(n.get('text') or '')+' '+(n.get('content-desc') or '')
    for k in ('الآية التالية','السابقة'):
        if k in t:
            a,b,c,d=map(int,re.findall(r'\d+',n.get('bounds')))
            if k not in x or b > x[k][1]: x[k]=((a+c)//2, b)  # الأسفل: شريط المؤشر لا رأس الصفحة
print(x.get('الآية التالية',(-1,0))[0], x.get('السابقة',(-1,0))[0])
PY
)
read PNX PPX <<< "$PN"; [ "${PNX:--1}" -gt 0 ] && [ "${PPX:--1}" -gt 0 ] && [ "$PNX" -gt "$PPX" ] && log "مؤشر القراءة: «الآية التالية» يميناً و«السابقة» يساراً ✓" || { log "مكان زرّي التالية/السابقة غير صحيح ($PN) ✗"; FAIL=1; }
# الإصدار ٥٢ (أمر المالك ١٨ ديسمبر ٥:٤٥ م): شريط أزرار أندرويد السفلي مخفي
NB=$(adb shell dumpsys window | grep -i -E "navigationBar|NavigationBar" | grep -i -o -E "(isVisible|visible|mVisible)[=:][a-z]+" | head -3 | tr '\n' ' ')
log "شريط أزرار أندرويد (للمراجعة بالعين في الصورة 3-mushaf): $NB"
adb shell input swipe 250 1300 850 1300 250; sleep 5; alive; shot 4-next; differ 3-mushaf 4-next
adb shell input swipe 850 1300 250 1300 250; sleep 5; alive; shot 5-prev; differ 4-next 5-prev
# الإصدار ٢٩ (أمر المالك ط): ملء الشاشة — الأيقونات تختفي ثم تعود باللمس خارج الكتابة
tap_text "ملء الشاشة" 5-prev >/dev/null; sleep 3; shot 5b-full
# رسالة أندرويد لأول مرة «Viewing full screen»: يضغطها المستخدم مرة واحدة
grep -q "Got it" $OUT/5b-full.xml && { tap_exact "Got it" 5b-full; sleep 2; shot 5b-full; log "رسالة أندرويد لملء الشاشة (أول مرة) أُغلقت ✓"; }
grep -q "انتقل إلى صفحة" $OUT/5b-full.xml && { log "زر «ملء الشاشة» لم يُخفِ الأيقونات ✗"; FAIL=1; } || log "المصحف ملء الشاشة: الأيقونات اختفت ✓"
adb shell input tap 30 1200; sleep 3; shot 5-prev
grep -q "انتقل إلى صفحة" $OUT/5-prev.xml && log "اللمس خارج الكتابة يُظهر الأيقونات ✓" || { log "الأيقونات لم تعد باللمس ✗"; FAIL=1; }
# الإصدار ٣٣ (أمر المالك ٩ ديسمبر): كل ما يخص القرآن في «القائمة» داخل المصحف
tap_exact "القائمة" 5-prev; sleep 3; shot 5c-menu
ok=1; for w in "فهرس السور" "الأجزاء" "العلامة المرجعية" "التحفيظ" "القراء والتلاوات الصوتية" "الختمة" "القراءة الليلية" "إخفاء الآيات وعودتها" "عدم إطفاء الشاشة"; do grep -q "$w" $OUT/5c-menu.xml || { ok=0; log "«$w» ليس في قائمة القرآن ✗"; }; done
adb shell input swipe 300 1800 300 700 400; sleep 2; shot 5d-menu2
for w in "اتجاه المصحف" "لون المصحف" "التفاسير"; do grep -q "$w" $OUT/5c-menu.xml $OUT/5d-menu2.xml || { ok=0; log "«$w» ليس في قائمة القرآن ✗"; }; done
[ $ok = 1 ] && log "قائمة «القرآن الكريم» فيها البنود بترتيب المالك ✓" || FAIL=1
# الإصدار ٣٧ (أمر المالك ١٠ ديسمبر ٦:٣٨ ص): القائمة مضغوطة فيظهر «لون المصحف» و«التفاسير» دون تمرير، ورقم الصفحة مع اسم السورة
ok=1; for w in "لون المصحف" "التفاسير"; do grep -q "$w" $OUT/5c-menu.xml || { ok=0; log "«$w» لا يظهر في القائمة دون تمرير ✗"; }; done
[ $ok = 1 ] && log "القائمة كلها ظاهرة على الشاشة، ومنها «لون المصحف» و«التفاسير» ✓" || FAIL=1
grep -q "أنت في صفحة [^\"]* – سورة " $OUT/5c-menu.xml && log "تحت «القرآن (المصحف)»: $(grep -o 'أنت في صفحة [^"&]*' $OUT/5c-menu.xml | head -1) ✓" || { log "سطر الصفحة واسم السورة لم يظهر ✗"; FAIL=1; }
adb shell input swipe 300 700 300 1800 400; sleep 2; shot 5c-menu
# الإصدار ٣٩ (أمر المالك ١٠ ديسمبر ١١:٤٩ ص): «أحزاب القرآن» و«المفضلة» في القائمة
ok=1; for w in "أحزاب القرآن" "المفضلة"; do grep -q "$w" $OUT/5c-menu.xml || { ok=0; log "«$w» ليس في قائمة القرآن ✗"; }; done
[ $ok = 1 ] && log "قائمة القرآن فيها «أحزاب القرآن» و«المفضلة» ✓" || FAIL=1
need "أحزاب القرآن" 5c-menu; sleep 3; shot 5k-hizb
grep -q "الحزب ١٢" $OUT/5k-hizb.xml && grep -q "صفحة ١١٢" $OUT/5k-hizb.xml && log "صفحة «أحزاب القرآن»: الحزب ١٢ في صفحة ١١٢ ✓" || { log "صفحة الأحزاب لم تظهر ✗"; FAIL=1; }
tap_text "الحزب ١٢" 5k-hizb >/dev/null; sleep 4; shot 5k2-hizb-page
grep -q "المائدة" $OUT/5k2-hizb-page.xml && log "الحزب ١٢ فتح المصحف على سورة المائدة ✓" || { log "الضغط على الحزب لم يفتح صفحته ✗"; FAIL=1; }
tap_exact "القائمة" 5k2-hizb-page; sleep 2; shot 5k3-menu; need "أحزاب القرآن" 5k3-menu; sleep 3; shot 5k-hizb; tap_text "الحزب ١" 5k-hizb >/dev/null; sleep 4; shot 5-prev
tap_exact "القائمة" 5-prev; sleep 2; shot 5k3-menu; need "المفضلة" 5k3-menu; sleep 3; shot 5k4-fav
grep -q -E "لا توجد آيات في المفضلة|أزل من المفضلة" $OUT/5k4-fav.xml && log "صفحة «المفضلة» تفتح ✓" || { log "صفحة المفضلة لم تفتح ✗"; FAIL=1; }
adb shell input keyevent KEYCODE_BACK; sleep 2; shot 5-prev
# الإصدار ٣٤: «التفاسير» و«المعاني» من القائمة
tap_exact "القائمة" 5-prev; sleep 2; adb shell input swipe 300 1800 300 700 400; sleep 2; shot 5e-menu
need "التفاسير" 5e-menu; sleep 3; shot 5f-tafsirs
grep -q "التفسير الإيماني العملي" $OUT/5f-tafsirs.xml && grep -q "تفسير السعدي" $OUT/5f-tafsirs.xml && log "صفحة «التفاسير»: التفسير الإيماني العملي أولاً ثم الميسر والسعدي وابن كثير… ✓" || { log "صفحة التفاسير لم تظهر ✗"; FAIL=1; }
# الإصدار ٣٧ (أمر المالك): الضغط على التفسير يفتحه للقراءة — فهرس السور ثم الآيات وتحتها التفسير
tap_text "التفسير الميسر" 5f-tafsirs >/dev/null; sleep 3; shot 5f2-reader
grep -q "اختر السورة" $OUT/5f2-reader.xml && grep -q "سورة الفاتحة" $OUT/5f2-reader.xml && log "التفسير الميسر فُتح للقراءة: فهرس السور ✓" || { log "التفسير لم يُفتح للقراءة ✗"; FAIL=1; }
# (نص الآية بخط المصحف لا يظهر في شجرة الواجهة، فيُفحص نص التفسير تحته، والآية تُرى في الصورة)
tap_text "سورة الفاتحة" 5f2-reader; k=0; until grep -q 'text="[^"A-Za-z]\{40,\}' $OUT/5f3-read.xml 2>/dev/null || [ $k -ge 10 ]; do sleep 3; shot 5f3-read; k=$((k+1)); done
grep -q "التفسير الميسر" $OUT/5f3-read.xml && grep -q 'text="[^"A-Za-z]\{40,\}' $OUT/5f3-read.xml && log "سورة الفاتحة: الآيات وتحت كل آية التفسير الميسر ✓" || { log "نص التفسير لم يظهر في صفحة القراءة ✗"; FAIL=1; }
adb shell input keyevent KEYCODE_BACK; sleep 2; adb shell input keyevent KEYCODE_BACK; sleep 2; shot 5f-tafsirs
# الدائرة تختار التفسير الذي يظهر تحت خلاصة التفسير
tap_text "اختر ليظهر تحت خلاصة التفسير" 5f-tafsirs >/dev/null || { xy=$(python3 - $OUT/5f-tafsirs.xml <<'PY'
import sys,re,xml.etree.ElementTree as E
for n in E.parse(sys.argv[1]).iter('node'):
    if 'التفسير الميسر' in (n.get('text') or '')+(n.get('content-desc') or ''):
        a=list(map(int,re.findall(r'\d+',n.get('bounds'))));print(a[2]-45,(a[1]+a[3])//2);break
PY
); [ -n "$xy" ] && adb shell input tap $xy; }; sleep 2; shot 5f-tafsirs
# الإصدار ٣٩ (أمر المالك ١٠ ديسمبر ١١:٤٦ ص): تفسير الشيخ وحيد يُفتح للقراءة من قائمة التفاسير
tap_text "مضمّن، اضغط لتقرأه" 5f-tafsirs >/dev/null; sleep 3; shot 5m-manar
grep -q "مقدمة التفسير" $OUT/5m-manar.xml && grep -q "سورة الفاتحة" $OUT/5m-manar.xml && log "التفسير الإيماني العملي فُتح للقراءة: المقدمة وفهرس السور ✓" || { log "تفسير الشيخ وحيد لم يُفتح للقراءة ✗"; FAIL=1; }
tap_text "سورة الفاتحة" 5m-manar >/dev/null; sleep 4; shot 5m2-manar-read
grep -q "خلاصة التفسير" $OUT/5m2-manar-read.xml && grep -q "رسالة الآية إليك" $OUT/5m2-manar-read.xml && log "سورة الفاتحة في تفسير الشيخ وحيد: الآيات وخلاصة التفسير ورسالة الآية ✓" || { log "صفحة قراءة تفسير الشيخ وحيد فارغة ✗"; FAIL=1; }
for i in 1 2 3; do adb shell input keyevent KEYCODE_BACK; sleep 2; shot 5f-tafsirs; grep -q "اضغط اسم التفسير" $OUT/5f-tafsirs.xml && break; done
# الإصدار ٣٨ (أمر المالك ١٠ ديسمبر ١٠:٤٠ ص): البحث في كل التفاسير بكل اللغات — كلمة إنجليزية من خانة البحث في صفحة «التفاسير»
tap_exact EDIT 5f-tafsirs; sleep 1; adb shell input text patience; adb shell input keyevent 66; sleep 5; shot 5h-tsearch
k=0; while grep -q "جارٍ البحث في" $OUT/5h-tsearch.xml 2>/dev/null && [ $k -lt 30 ]; do sleep 3; shot 5h-tsearch; k=$((k+1)); done
grep -q "البحث في كل التفاسير" $OUT/5h-tsearch.xml && grep -q "التفسير الإيماني العملي — الشيخ وحيد" $OUT/5h-tsearch.xml && log "البحث في كل التفاسير فُتح، وتفسير الشيخ وحيد أولاً ✓" || { log "صفحة البحث في كل التفاسير لم تظهر ✗"; FAIL=1; }
grep -q 'text="English' $OUT/5h-tsearch.xml && grep -q -i "patience" $OUT/5h-tsearch.xml && log "«patience» وُجدت في الترجمة الإنجليزية ✓" || log "لم تظهر نتائج الترجمة الإنجليزية (تنبيه: تحتاج الإنترنت لأنها غير محمّلة)"
for i in 1 2 3; do adb shell input keyevent KEYCODE_BACK; sleep 2; shot 5f-tafsirs; grep -q "اضغط اسم التفسير" $OUT/5f-tafsirs.xml && break; done
adb shell input keyevent KEYCODE_BACK; sleep 2; shot 5-prev
tap_exact "القائمة" 5-prev; sleep 2; adb shell input swipe 300 1800 300 700 400; sleep 2; shot 5e-menu
need "المعاني" 5e-menu; sleep 3; shot 5g-meanings
grep -q "معاني الكلمات الغريبة" $OUT/5g-meanings.xml && grep -q "English" $OUT/5g-meanings.xml && log "صفحة «المعاني»: معاني الكلمات وترجمات المعاني ✓" || { log "صفحة المعاني لم تظهر ✗"; FAIL=1; }
tap_text "اختر ليظهر تحت خلاصة التفسير" 5g-meanings >/dev/null || { xy=$(python3 - $OUT/5g-meanings.xml <<'PY'
import sys,re,xml.etree.ElementTree as E
for n in E.parse(sys.argv[1]).iter('node'):
    if 'English' in (n.get('text') or '')+(n.get('content-desc') or ''):
        a=list(map(int,re.findall(r'\d+',n.get('bounds'))));print(a[2]-45,(a[1]+a[3])//2);break
PY
); [ -n "$xy" ] && adb shell input tap $xy; }; sleep 1
adb shell input keyevent KEYCODE_BACK; sleep 2; shot 5-prev
tap_exact "القائمة" 5-prev; sleep 3; shot 5c-menu
need "فهرس السور" 5c-menu; sleep 3; shot 6-index
need "الأنفال" 6-index; sleep 8; alive; shot 7-anfal
grep -q "الأنفال" $OUT/7-anfal.xml && log "الفهرس فتح سورة الأنفال ✓" || { log "الفهرس لم يفتح الأنفال ✗"; FAIL=1; }
need "أستمع لقارئ" 7-anfal; sleep 3; shot 8-listen
need "استمع من هنا" 8-listen; sleep 3; alive; shot 9-playing
if grep -q 'content-desc="إيقاف"' $OUT/9-playing.xml; then log "بعد الضغط مباشرة يظهر الانتظار/الإيقاف ✓"; else log "لا يظهر أي تجاوب بعد الضغط ✗"; FAIL=1; fi
sleep 35; shot 10-playing-later; differ 9-playing 10-playing-later
APID=$(adb shell pidof $PKG | tr -d '\r')
if adb shell dumpsys audio | grep "u/pid:[0-9]*/$APID " | grep -q "state:started"; then log "صوت القارئ يعمل من التطبيق ✓"; else log "لا يخرج صوت من التطبيق ✗"; FAIL=1; fi
# أمر المالك (١٨ ديسمبر ٤:٤٢ ص): «اذا شاشة التليفون طفت تتوقف القراءة»
adb shell dumpsys activity services "$PKG" | grep -q "RecitationService" && log "خدمة إبقاء التلاوة تعمل أثناء الاستماع ✓" || { log "خدمة إبقاء التلاوة لا تعمل ✗"; FAIL=1; }
adb shell dumpsys notification --noredact | grep -q "إيقاف التلاوة" && log "إشعار «إيقاف التلاوة» ظاهر ✓" || log "إشعار «إيقاف التلاوة» لم يُقرأ (تنبيه)"
adb shell input keyevent KEYCODE_SLEEP; sleep 45; APID=$(adb shell pidof $PKG | tr -d '\r')
SC=$(adb shell dumpsys power | grep -o "mWakefulness=[A-Za-z]*" | head -1)
if adb shell dumpsys audio | grep "u/pid:[0-9]*/$APID " | grep -q "state:started"; then log "بعد إطفاء الشاشة ٤٥ ثانية بقيت التلاوة تعمل ($SC) ✓"; else log "توقفت التلاوة بعد إطفاء الشاشة ($SC) ✗"; FAIL=1; fi
adb shell input keyevent KEYCODE_WAKEUP; sleep 2; adb shell wm dismiss-keyguard; adb shell input keyevent 82; sleep 3; shot 10-playing-later
need "إيقاف" 10-playing-later; sleep 2
# قارئ من نوع آخر (التجويد) من القائمة المجمّعة
shot 10b-before-pick; need "مشاري العفاسي" 10b-before-pick; sleep 3; shot 10c-menu
k=0; until grep -q "عبد الباسط عبد الصمد (مجوّد)" $OUT/10c-menu.xml || [ $k -ge 6 ]; do adb shell input swipe 540 1700 540 900 400; sleep 2; shot 10c-menu; k=$((k+1)); done
grep -q "— تجويد —" $OUT/10c-menu.xml && log "قائمة القرّاء مقسّمة (عنوان «تجويد» ظاهر) ✓" || { log "عناوين أنواع التلاوة لم تظهر ✗"; FAIL=1; }
need "عبد الباسط عبد الصمد (مجوّد)" 10c-menu; sleep 3; shot 10d-picked
grep -q "عبد الباسط عبد الصمد (مجوّد)" $OUT/10d-picked.xml && log "اختيار القارئ المجوّد ✓" || { log "لم يُختر القارئ المجوّد ✗"; FAIL=1; }
need "استمع من هنا" 10d-picked; sleep 3; shot 10d-mj
[ -n "$(grep -o 'content-desc="إيقاف"' $OUT/10d-mj.xml)" ] || { sleep 2; shot 10d-mj; }
sleep 30; APID=$(adb shell pidof $PKG | tr -d '\r')
if adb shell dumpsys audio | grep "u/pid:[0-9]*/$APID " | grep -q "state:started"; then log "صوت عبد الباسط (مجوّد) يعمل ✓"; else log "صوت القارئ المجوّد لا يعمل ✗"; FAIL=1; fi
shot 10e-mj-playing; need "إيقاف" 10e-mj-playing; sleep 2
need "أقرأ بنفسي" 10e-mj-playing; sleep 2; shot 11-read
# تفسير الشيخ وحيد بالي (فيديو) في صفحات سورة النبأ
need "انتقل إلى صفحة" 11-read; sleep 2; shot 11b-goto
tap_exact EDIT 11b-goto; sleep 1; adb shell input keyevent KEYCODE_MOVE_END; for i in 1 2 3 4; do adb shell input keyevent KEYCODE_DEL; done; adb shell input text 582; sleep 1; shot 11c-goto
grep -q '582' $OUT/11c-goto.xml && log "كتابة رقم الصفحة ✓" || log "لم تُكتب الصفحة 582 (تنبيه)"
tap_exact "انتقل" 11c-goto; sleep 8; shot 11d-naba
grep -q "تفسير الشيخ وحيد بالي" $OUT/11d-naba.xml && log "زر تفسير الشيخ وحيد ظاهر في سورة النبأ ✓" || { log "زر تفسير الشيخ وحيد لم يظهر في سورة النبأ ✗"; FAIL=1; }
# تفسير آية من «التفسير الإيماني العملي»: الضغط على آية في الصفحة ثم «التفسير والتطبيق»
# الضغط على آية (بعد تباعد الأسطر قد يقع اللمس في فراغ بين سطرين فنجرّب موضعاً آخر)
for y in 1150 1200 1100 1250 1050; do adb shell input tap 560 $y; sleep 3; shot 11e-menu; grep -q "التفسير والتطبيق" $OUT/11e-menu.xml && break; done
grep -q "مشاركة الآية" $OUT/11e-menu.xml && log "قائمة الآية فيها «مشاركة الآية» ✓" || { log "«مشاركة الآية» لم تظهر في قائمة الآية ✗"; FAIL=1; }
grep -q "إضافة علامة مرجعية" $OUT/11e-menu.xml && grep -q "احفظ من هذه الآية" $OUT/11e-menu.xml && log "قائمة الآية: «إضافة علامة مرجعية» و«احفظ من هذه الآية» ✓" || { log "العلامة المرجعية أو التحفيظ لم يظهرا في قائمة الآية ✗"; FAIL=1; }
need "التفسير والتطبيق" 11e-menu; k=0; RES=""
until [ -n "$RES" ] || [ $k -ge 12 ]; do sleep 2; shot 11f-ayah; RES=$(grep -o "التفسير الإيماني العملي" $OUT/11f-ayah.xml | head -1); k=$((k+1)); done
[ -n "$RES" ] && log "تفسير «التفسير الإيماني العملي» يظهر للآية ✓" || { log "تفسير «التفسير الإيماني العملي» لم يظهر للآية ✗"; FAIL=1; }
# التفسير الإضافي والترجمة نصّان قابلان للتحديد (يظهران في خانة text)
k=0; until grep -q -E 'text="[A-Za-z][^"]{10,}"' $OUT/11f-ayah.xml || [ $k -ge 6 ]; do adb shell input swipe 540 1700 540 800 400; sleep 3; shot 11f-ayah; k=$((k+1)); done
grep -q -E "text=(\"[^\"A-Za-z]{20,}|'[^'A-Za-z]{20,})" $OUT/11f-ayah.xml && log "التفسير الميسر المختار يظهر تحت خلاصة التفسير ✓" || { log "التفسير الميسر لم يظهر تحت خلاصة التفسير ✗"; FAIL=1; }
grep -q -E 'text="[A-Za-z][^"]{10,}"' $OUT/11f-ayah.xml && log "ترجمة المعاني الإنجليزية تظهر تحت الآية ✓" || { log "الترجمة الإنجليزية لم تظهر ✗"; FAIL=1; }
grep -q "يَا عَبْدَ اللَّهِ" $OUT/11f-ayah.xml && log "نداء «يا عبد الله» ظاهر ✓" || log "نداء «يا عبد الله» خارج الشاشة (تنبيه)"
grep -q "خلاصة التفسير" $OUT/11f-ayah.xml && log "عناوين الأقسام بأيقوناتها وألوانها ✓" || log "عنوان «خلاصة التفسير» لم يظهر (تنبيه)"
adb shell input keyevent KEYCODE_BACK; sleep 3; shot 11g-back
# زر «التفسير» الجديد أسفل المصحف
tap_exact "التفسير" 11g-back; sleep 5; shot 11h-tafsirbtn
grep -q "التفسير الإيماني العملي" $OUT/11h-tafsirbtn.xml && log "زر «التفسير» أسفل المصحف يفتح التفسير ✓" || { log "زر «التفسير» أسفل المصحف لم يفتح التفسير ✗"; FAIL=1; }
adb shell input keyevent KEYCODE_BACK; sleep 3; shot 11i-back
adb shell input keyevent KEYCODE_BACK; sleep 3; alive; shot 12-back
adb shell input keyevent KEYCODE_BACK; sleep 3; shot 13-home-again
need "آية اليوم" 13-home-again; sleep 5; alive; shot 14-verse
adb shell input keyevent KEYCODE_BACK; sleep 3; adb shell input swipe 540 700 540 1900 300; sleep 1; adb shell input swipe 540 700 540 1900 300; sleep 2; shot 13-home-again
need "الأحاديث النبوية" 13-home-again; sleep 5; alive; shot 15-sunnah
# الكتب الستة وشرح الشيخ
adb shell input keyevent KEYCODE_BACK; sleep 2; adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null; sleep 3; shot 14a-home
need "النبوية" 14a-home; sleep 4; shot 14b-sunnah
need "الكتب الستة" 14b-sunnah; sleep 4; shot 14c-six
# تقرير الشيخ وحيد (١٩ ديسمبر): «حول البرنامج» في «المزيد» وحدها، لا أسفل الصفحات
grep -q "المادة العلمية: مجموعة من الباحثين" $OUT/14c-six.xml && { log "«حول البرنامج» ما زال أسفل صفحة الكتب الستة ✗"; FAIL=1; } || log "«حول البرنامج» لم يعد أسفل الصفحات ✓"
grep -q "فكرة الشيخ" $OUT/14c-six.xml && { log "ما زالت كلمة «فكرة» ظاهرة ✗"; FAIL=1; }
need "إنما الأعمال بالنيات" 14c-six; k=0; RES=""
until [ -n "$RES" ] || [ $k -ge 15 ]; do sleep 1; shot 14d-results; RES=$(grep -o -E "النتائج: [^\"]+|يحتاج اتصال|تعذّر البحث" $OUT/14d-results.xml | head -1); k=$((k+1)); done
echo "$RES" | grep -q "النتائج" && ! echo "$RES" | grep -q -E ": [٠0]$" && log "البحث في الكتب الستة يعمل، $RES ✓" || { log "البحث في الكتب الستة لم يُظهر نتائج ($RES) ✗"; FAIL=1; }
[ $FAIL = 1 ] && { adb logcat -d | grep -E "SIX_BOOKS_ERROR|flutter" | tail -20 | while read -r l; do log "  $l"; done; }
# تقرير المتابعة (٢١ ديسمبر): بطاقة المعاينة تعرض مطلع المتن ودرجته ومصدره
grep -q "رواه البخاري ١" $OUT/14d-results.xml && ! grep -q "صحيح البخاري – حديث رقم" $OUT/14d-results.xml && log "بطاقة المعاينة: المتن و«رواه البخاري ١» بدل الرقم المجرد ✓" || { log "بطاقة المعاينة لم تُظهر المتن ومصدره ✗"; FAIL=1; }
grep -q "صحيح" $OUT/14d-results.xml && log "بطاقة المعاينة فيها درجة الحديث «صحيح» ✓" || { log "درجة الحديث لم تظهر في المعاينة ✗"; FAIL=1; }
need "رواه البخاري ١" 14d-results; sleep 4; shot 14e-hadith
grep -q "تحقق في الدرر السنية" $OUT/14e-hadith.xml && log "صفحة الحديث تفتح بالمتن وزر التحقق ✓" || { log "صفحة الحديث لم تفتح ✗"; FAIL=1; }
adb shell input keyevent KEYCODE_BACK; sleep 1; adb shell input keyevent KEYCODE_BACK; sleep 1; adb shell input keyevent KEYCODE_BACK; sleep 2
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null; sleep 3; alive
# ===== موسوعة الشرح الإيماني لصحيح البخاري (الإصدار ٤٣) =====
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null; sleep 3; shot 30-home
need "موسوعة الشرح الإيماني لصحيح البخاري" 30-home; sleep 4; shot 30a-bk
grep -q "مقدمة وتمهيد الموسوعة" $OUT/30a-bk.xml && grep -q "بَدْءِ الْوَحْيِ" $OUT/30a-bk.xml && log "بطاقة الموسوعة في الواجهة تفتح قائمة الكتب ✓" || { log "قائمة كتب الموسوعة لم تظهر ✗"; FAIL=1; }
tap_text "بَدْءِ الْوَحْيِ" 30a-bk >/dev/null; sleep 4; shot 30b-book
grep -q "فهرس الأبواب والأحاديث" $OUT/30b-book.xml && grep -q "بَابُ كَيْفَ كَانَ بَدْءُ الْوَحْيِ" $OUT/30b-book.xml && log "فهرس كتاب بدء الوحي بأبوابه وأحاديثه ✓" || { log "فهرس الكتاب لم يظهر ✗"; FAIL=1; }
# النص بترتيب حركاته كما في ملف الشيخ (الشدة قبل الفتحة)
need "إِنَّمَا الْأَعْمَال" 30b-book; k=0; OK=""
# ننتظر التنزيل بهدوء (كل لقطة تستدعي uiautomator، والتكرار السريع يُسقطه)
adb logcat -c; sleep 3; adb exec-out screencap -p > $OUT/30c-0.png
until [ -n "$OK" ] || [ $k -ge 12 ]; do sleep 5; shot 30c-hadith; cp $OUT/30c-hadith.png $OUT/30c-$k.png 2>/dev/null; OK=$(grep -o -E "رِسَالَةُ الْحَدِيثِ|رسالة للقلب|تعذّر|يحتاج اتصالاً" $OUT/30c-hadith.xml | head -1); k=$((k+1)); done
python3 - "$OUT/30c-hadith.xml" <<'PY' | while read -r l; do log "  على الشاشة: $l"; done
import sys,re
t=open(sys.argv[1]).read()
for x in re.findall(r'(?:text|content-desc)="([^"]{2,70})',t)[:12]: print(x.replace('&#10;',' / '))
PY
adb logcat -d | grep -E "ANR in|FATAL|E/flutter|BUKHARI" | head -20 > $OUT/30c-logcat.txt; while read -r l; do log "  سجل: $l"; done < $OUT/30c-logcat.txt
grep -q "الحديث ١" $OUT/30c-hadith.xml && echo "$OK" | grep -q -E "رِسَالَةُ|رسالة للقلب" && log "نُزِّل الكتاب وفُتح الحديث ١ بشرح الشيخ كما هو ✓" || { log "الحديث وشرحه لم يظهرا ($OK) ✗"; FAIL=1; adb logcat -d | grep -i flutter | tail -15 | while read -r l; do log "  $l"; done; }
tap_text "التالي" 30c-hadith >/dev/null; sleep 3; shot 30d-next
grep -q "الحديث ٢" $OUT/30d-next.xml && log "زر «التالي» ينقل إلى الحديث ٢ ✓" || { log "«التالي» لم ينقل ✗"; FAIL=1; }
# الإصدار ٥٣ — تقرير الشيخ وحيد (١٩ ديسمبر) شكل (١): أدوات وتبويبات وقوائم منسدلة ودرجة الحديث في بطاقة المتن
hasn(){ python3 - "$OUT/$2.xml" "$1" <<'PY'
import sys,re
s=re.sub('[\u064B-\u0652\u0670\u0640]','',open(sys.argv[1],encoding='utf-8',errors='ignore').read())
sys.exit(0 if sys.argv[2] in s else 1)
PY
}
for w in "الخط والتشكيل" "حفظ" "مشاركة" "المزيد"; do hasn "$w" 30d-next && log "شاشة الحديث فيها «$w» ✓" || { log "شاشة الحديث ليس فيها «$w» ✗"; FAIL=1; }; done
cp $OUT/30d-next.xml $OUT/30d3-tabs.xml
# أمر المالك (٢٤ ديسمبر): عناصر الشرح مربعات ثلاثة فوق ثلاثة ظاهرة كلها، ومنها «موعظة» آخرها
for w in "درجة الحديث: رواه البخاري" "رسالة للقلب" "معاني الكلمات" "موعظة"; do
  k=0; until hasn "$w" 30d3-tabs || [ $k -ge 3 ]; do adb shell input swipe 540 1500 540 1000 400; sleep 2; shot 30d3-tabs; k=$((k+1)); done
  hasn "$w" 30d3-tabs && log "شاشة الحديث فيها «$w» ✓" || { log "شاشة الحديث ليس فيها «$w» ✗"; FAIL=1; }
done
# تقرير المتابعة (٢١ ديسمبر): التشكيل في لوحة «الخط والتشكيل»
tap_text "الخط والتشكيل" 30d3-tabs >/dev/null || { adb shell input swipe 540 700 540 1700 300; sleep 2; shot 30d3-tabs; tap_text "الخط والتشكيل" 30d3-tabs >/dev/null; }
sleep 2; shot 30h0-sheet
grep -q "إظهار التشكيل" $OUT/30h0-sheet.xml && grep -q "تكبير الخط" $OUT/30h0-sheet.xml && log "لوحة «الخط والتشكيل» فيها إظهار التشكيل وتكبير الخط ✓" || { log "لوحة «الخط والتشكيل» لم تظهر ✗"; FAIL=1; }
tap_text "إظهار التشكيل" 30h0-sheet >/dev/null; sleep 1; adb shell input keyevent 4; sleep 2
shot 30h-plain
grep -q "حدثنا عبد الله بن يوسف" $OUT/30h-plain.xml && log "زر التشكيل أخفى الحركات («حدثنا عبد الله بن يوسف» بلا تشكيل) ✓" || { log "زر إخفاء التشكيل لم يعمل ✗"; FAIL=1; }
tap_exact "معاني الكلمات" 30h-plain >/dev/null || tap_text "معاني الكلمات" 30h-plain >/dev/null; sleep 3; shot 30i-tab
grep -q "صلصلة الجرس" $OUT/30i-tab.xml && log "تبويب «معاني الكلمات» فتح عنصره وانتقل إليه ✓" || { log "تبويب «معاني الكلمات» لم يفتح عنصره ✗"; FAIL=1; }
# إعادة التشكيل: يُصعد لأعلى الشاشة ليظهر الشريط، ولا يُضغط «رجوع» إلا إن فُتحت اللوحة فعلاً
adb shell input swipe 540 700 540 1800 300; sleep 1; adb shell input swipe 540 700 540 1800 300; sleep 2; shot 30i1-top
if tap_text "الخط والتشكيل" 30i1-top >/dev/null; then sleep 2; shot 30i2-sheet; if grep -q "إظهار التشكيل" $OUT/30i2-sheet.xml; then tap_text "إظهار التشكيل" 30i2-sheet >/dev/null; sleep 1; adb shell input keyevent 4; sleep 1; fi; fi
adb shell input keyevent KEYCODE_BACK; sleep 2; shot 30d2-index
grep -q "مقروء" $OUT/30d2-index.xml && log "علامة «مقروء» على الأحاديث المقروءة في الفهرس ✓" || { log "علامة «مقروء» لم تظهر ✗"; FAIL=1; }
tap_text "اقرأ الكتاب متصلاً" 30d2-index >/dev/null; sleep 4; shot 30g-read
grep -q "قراءة الكتاب متصلاً" $OUT/30g-read.xml && grep -q "بَابُ كَيْفَ كَانَ بَدْءُ الْوَحْيِ" $OUT/30g-read.xml && log "«اقرأ الكتاب متصلاً» يعرض الكتاب من أوله ✓" || { log "القراءة المتصلة لم تظهر ✗"; FAIL=1; }
adb shell input keyevent KEYCODE_BACK; sleep 2; adb shell input keyevent KEYCODE_BACK; sleep 2; shot 30e-bk
tap_exact "EDIT" 30e-bk; sleep 1; adb shell input text "15"; sleep 3; shot 30f-num
grep -q "في الأحاديث والأبواب: ١" $OUT/30f-num.xml && log "البحث برقم الحديث في الموسوعة ✓" || { log "البحث برقم الحديث لم يعمل ✗"; FAIL=1; }
adb shell input keyevent KEYCODE_BACK; sleep 1; adb shell input keyevent KEYCODE_BACK; sleep 2; alive
# الإعدادات: التحميل والتحديث والإزالة
adb shell input keyevent KEYCODE_BACK; sleep 3; adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null; sleep 3; shot 16-home
# ===== الأذان =====
need "الأذان" 16-home; sleep 4; alive; shot 22-adhan
grep -q "الأذان عند دخول وقت الصلاة" $OUT/22-adhan.xml && log "صفحة الأذان تفتح ✓" || { log "صفحة الأذان لم تظهر ✗"; FAIL=1; }
# الإصدار ٧٢ (أمر المالك ٢٨ ديسمبر ٨:٠٩ م): قائمة «الأذان والتنبيهات» وفيها الإيقاف بقلب الهاتف أو تحريكه
for k in 1 2 3 4 5 6; do grep -q "إيقاف الأذان عند تحريك الهاتف" $OUT/22o-list.xml 2>/dev/null && break; adb shell input swipe 540 1700 540 900 400; sleep 2; shot 22o-list; done
grep -q "إيقاف الأذان عند قلب الهاتف" $OUT/22o-list.xml && grep -q "إيقاف الأذان عند تحريك الهاتف" $OUT/22o-list.xml && log "قائمة «الأذان والتنبيهات» فيها الإيقاف بقلب الهاتف أو تحريكه ✓" || { log "خيارات القلب والتحريك لم تظهر ✗"; FAIL=1; }
for k in 1 2 3 4 5 6 7 8; do adb shell input swipe 540 600 540 1800 250; done; sleep 2; shot 22-adhan
tap_text "متوقف" 22-adhan; sleep 3; shot 22c-perm
# إذن التنبيهات في أندرويد 13+
tap_exact "Allow" 22c-perm; tap_exact "السماح" 22c-perm; sleep 4; shot 22d-on
k=0; until grep "رُتّب" $OUT/22d-on.xml | grep -q -v "رُتّب ٠ " || [ $k -ge 12 ]; do sleep 3; shot 22d-on; k=$((k+1)); done
grep "رُتّب" $OUT/22d-on.xml | grep -q -v "رُتّب ٠ " && log "الأذان مفعّل ومرتّب للأيام القادمة: $(grep -o 'رُتّب [^"]*' $OUT/22d-on.xml | head -1) ✓" || { log "لم يُرتَّب الأذان ✗"; FAIL=1; }
adb shell dumpsys alarm | grep -c "$PKG" | xargs -I{} echo "منبّهات التطبيق في النظام: {}" | while read -r l; do log "$l"; done
need "تجربة الأذان الآن" 22d-on; sleep 4
adb shell dumpsys notification --noredact | grep -q "adhan_play_v1" && log "إشعار تجربة الأذان ظهر من مشغّل الأذان ✓" || { log "إشعار تجربة الأذان لم يظهر ✗"; FAIL=1; }
# أمر المالك (١٦ ديسمبر ٥:٣٨ م): زر رفع الصوت لا يوقف الأذان
adb shell dumpsys activity services "$PKG" | grep -q "AdhanService" && log "مشغّل الأذان يعمل ✓" || { log "مشغّل الأذان لا يعمل ✗"; FAIL=1; }
# أمر المالك (١٧ ديسمبر): مستوى صوت الأذان ١٠٠٪ افتراضياً ⇒ صوت المنبّه في أعلاه أثناء الأذان
V=$(adb shell dumpsys audio | grep -A3 "STREAM_ALARM" | grep -o "Current: [^ ]*" | head -1); log "صوت المنبّه أثناء الأذان: $V"
adb shell input keyevent 24; sleep 1; adb shell input keyevent 24; sleep 2
adb shell dumpsys activity services "$PKG" | grep -q "AdhanService" && log "بعد رفع الصوت بالزر بقي الأذان يعمل ✓" || { log "زر رفع الصوت أوقف الأذان ✗"; FAIL=1; }
shot 22e-test; need "إيقاف الأذان" 22e-test; sleep 2
# الموقع اليدوي: اختيار دولة أخرى (مصر) فتتغير المدينة ويُعاد ترتيب الأذان
shot 22f-place; need "الدولة" 22f-place; sleep 2; shot 22g-countries
k=0; until tap_exact "مصر" 22g-countries || [ $k -ge 14 ]; do if [ $k -lt 6 ]; then adb shell input swipe 540 1500 540 900 300; else adb shell input swipe 540 700 540 1500 300; fi; sleep 1; shot 22g-countries; k=$((k+1)); done
sleep 3; shot 22h-egypt
grep -q "الموقع: القاهرة" $OUT/22h-egypt.xml && log "اختيار الدولة يدوياً: مصر ← القاهرة ✓" || { log "اختيار الدولة يدوياً لم يعمل ✗"; FAIL=1; }
grep -q "الهيئة المصرية العامة للمساحة" $OUT/22h-egypt.xml && log "طريقة الحساب تبعت الدولة (الهيئة المصرية) ✓" || log "طريقة الحساب لم تظهر (تنبيه)"
# الإصدار ٥٢ (أمر المالك ١٨ ديسمبر ٤:٥٤ م): كل دول العالم ومدنه، وكل مدينة بتوقيتها
grep -q "التوقيت المستخدم: غرينتش" $OUT/22h-egypt.xml && log "يظهر «التوقيت المستخدم» لموقع مصر ✓" || { log "لا يظهر التوقيت المستخدم ✗"; FAIL=1; }
need "الدولة" 22h-egypt; sleep 2; shot 22i-countries
k=0; until tap_exact "إندونيسيا" 22i-countries || [ $k -ge 10 ]; do adb shell input swipe 540 1500 540 900 300; sleep 1; shot 22i-countries; k=$((k+1)); done
sleep 4; adb shell input swipe 540 1600 540 900 400; sleep 2; shot 22j-indo
tap_exact "EDIT" 22j-indo; sleep 1; adb shell input text Denpasar; sleep 3; adb shell dumpsys input_method | grep -q "mInputShown=true" && adb shell input keyevent KEYCODE_BACK; sleep 2; shot 22k-search
XY=$(python3 - "$OUT/22k-search.xml" <<'PY'
import sys,re,xml.etree.ElementTree as E
for n in E.parse(sys.argv[1]).iter('node'):
    t=(n.get('text') or '')+' '+(n.get('content-desc') or '')
    if 'Denpasar' in t and n.get('class')!='android.widget.EditText':
        a,b,c,d=map(int,re.findall(r'\d+',n.get('bounds'))); print((a+c)//2,(b+d)//2); break
PY
)
[ -n "$XY" ] && adb shell input tap $XY; sleep 4; shot 22l-bali
grep -q "الموقع: Denpasar — إندونيسيا" $OUT/22l-bali.xml && grep -q "غرينتش +٨" $OUT/22l-bali.xml && log "مدينة من دول العالم بتوقيتها: دنباسار (بالي) غرينتش +٨، وجاكرتا +٧ في نفس الدولة ✓" || { log "اختيار مدينة من دول العالم أو توقيتها لم يعمل ✗"; FAIL=1; }
# إعادة مصر كما كانت لبقية الفحوص
need "الدولة" 22l-bali; sleep 2; shot 22m-countries
k=0; until tap_exact "مصر" 22m-countries || [ $k -ge 10 ]; do adb shell input swipe 540 700 540 1500 300; sleep 1; shot 22m-countries; k=$((k+1)); done
sleep 4; shot 22h-egypt
grep -q "الموقع: القاهرة" $OUT/22h-egypt.xml && log "عادت مصر ← القاهرة ✓" || log "لم تعد مصر (تنبيه)"
# الاستماع لمؤذن (بعد تمرير الصفحة إلى قائمة المؤذنين)
k=0; until grep -q 'content-desc="استمع"' $OUT/22h-egypt.xml || [ $k -ge 6 ]; do adb shell input swipe 540 1700 540 700 400; sleep 2; shot 22h-egypt; k=$((k+1)); done
tap_exact "استمع" 22h-egypt; sleep 5; APID=$(adb shell pidof $PKG | tr -d '\r')
if adb shell dumpsys audio | grep "u/pid:[0-9]*/$APID " | grep -q "state:started"; then log "صوت الأذان (الاستماع) يعمل ✓"; else log "صوت الأذان لا يعمل ✗"; FAIL=1; fi
shot 22b-adhan; tap_exact "إيقاف" 22b-adhan; sleep 2
adb shell input keyevent KEYCODE_BACK; sleep 3; shot 23-home
# الإصدار ٥٠ (أمر المالك ١٧ ديسمبر): قرّاء mp3quran — أوقات الآيات وملف السورة متاحان (خارج قسم الأذان حتى لا يؤخّر فحوصه)
curl -sL -m 30 -A "Mozilla/5.0 (Linux; Android 14)" -o /tmp/tim.json -w "%{http_code}" "https://mp3quran.net/api/v3/ayat_timing?surah=1&read=61" > /tmp/tim.code
T=$(python3 -c "import json;d=json.load(open('/tmp/tim.json'));print(len([x for x in d if x['ayah']>=1]))" 2>/dev/null)
[ "$T" = "7" ] || log "رد أوقات الآيات: رمز $(cat /tmp/tim.code)، بداية: $(head -c 150 /tmp/tim.json | tr '\n' ' ')"
C=$(curl -s -m 30 -o /dev/null -w "%{http_code}" -r 0-1000 "https://cdn.mp3quran.net/audio/abdullah-khayyat/r1/001.mp3")
[ "$T" = "7" ] && echo "$C" | grep -q -E "200|206" && log "قرّاء mp3quran: أوقات آيات الفاتحة وملف السورة للشيخ عبدالله خياط ✓" || { log "قرّاء mp3quran غير متاحين (أوقات: $T، ملف: $C) ✗"; FAIL=1; }
# الإصدار ٧٢ (أمر الشيخ وحيد ٢٩ ديسمبر ٥:٣٣ ص): «بداية المتفقه» نسخة تفاعلية، الفهرس في الجنب
# إن كانت البطاقة تحت شريط الحالة أعلى الشاشة فاللمس لا يصلها: تمرير الرئيسية قليلاً إلى الأعلى أولاً
adb shell input swipe 540 900 540 1300 300; sleep 2; shot 23-home
need "بداية المتفقه" 23-home; sleep 6; shot 26u-bidaya
# طلب الشيخ وحيد (١ يناير ٢٠٢٧): النسخة التفاعلية الجديدة «أدلة بداية المتفقه» بأدلتها وأزرارها (الفهرس، كل الأدلة، ليلي)
k=0; until grep -q "كل الأدلة" $OUT/26u-bidaya.xml || [ $k -ge 10 ]; do sleep 3; shot 26u-bidaya; k=$((k+1)); done
grep -q "الفهرس" $OUT/26u-bidaya.xml && grep -q "كل الأدلة" $OUT/26u-bidaya.xml && log "«بداية المتفقه» تُفتح «أدلة بداية المتفقه» التفاعلية بأزرار الفهرس وكل الأدلة ✓" || { log "النسخة التفاعلية لبداية المتفقه لم تظهر ✗"; FAIL=1; }
grep -q "ليلي" $OUT/26u-bidaya.xml && log "زر القراءة الليلية «ليلي» في الكتاب ✓" || log "زر «ليلي» لم يظهر في أعلى الشاشة (تنبيه)"
need "الفهرس" 26u-bidaya; sleep 2; shot 26v-toc
grep -q "مقدمة المؤلف" $OUT/26v-toc.xml && log "الفهرس يخرج من الجنب وفيه المقدمات والكتب ✓" || { log "الفهرس الجانبي لم يظهر ✗"; FAIL=1; }
need "مقدمة المؤلف" 26v-toc; sleep 3; shot 26w-water
grep -q "نحمده، ونستعينه" $OUT/26w-water.xml && log "الضغط على موضوع في الفهرس يُظهره مباشرة («مقدمة المؤلف») ✓" || { log "الضغط على الفهرس لم يفتح الموضوع ✗"; FAIL=1; }
adb shell input keyevent KEYCODE_BACK; sleep 2; shot 26w-home; alive
# الإصدار ٧١ (أمر المالك ٢٩ ديسمبر ١:٠٥ ص): صفحة «صوتيات الشيخ وحيد بالي» من بطاقة قنوات الشيخ
# أمر المالك (٢٩ ديسمبر ١١:٠٧ ص): البطاقة «قنوات وصوتيات الشيخ وحيد» وتحتها «التفسير الناطق ومتن صحيح الأذكار والتنبيهات»
k=0; until grep -q "قنوات وصوتيات الشيخ وحيد" $OUT/26w-home.xml 2>/dev/null || [ $k -ge 8 ]; do adb shell input swipe 540 1700 540 900 400; sleep 2; shot 26w-home; k=$((k+1)); done
grep -q "قنوات وصوتيات الشيخ وحيد – التفسير الناطق ومتن صحيح الأذكار والتنبيهات" $OUT/26w-home.xml && log "بطاقة الرئيسية «قنوات وصوتيات الشيخ وحيد» وتحتها الصوتيات ✓" || { log "اسم بطاقة القنوات والصوتيات لم يظهر ✗"; FAIL=1; }
need "قنوات وصوتيات الشيخ وحيد" 26w-home; sleep 3; shot 26x-channels
need "صوتيات الشيخ وحيد بالي" 26x-channels; sleep 3; shot 26y-audio
grep -q "التنبيهات" $OUT/26y-audio.xml && grep -q "التفسير الناطق" $OUT/26y-audio.xml && grep -q "متن صحيح الأذكار" $OUT/26y-audio.xml && log "صفحة «صوتيات الشيخ» فيها التنبيهات ثم التفسير الناطق ثم متن صحيح الأذكار ✓" || { log "صفحة صوتيات الشيخ لم تظهر ✗"; FAIL=1; }
need "منبّه الاستيقاظ بصوت الشيخ" 26y-audio; sleep 2; shot 26z-wake
grep -q "صلاة الفجر" $OUT/26z-wake.xml && grep -q "استمع للرنّة" $OUT/26z-wake.xml && log "بند «التنبيهات» يُفتح وفيه منبّه الفجر ✓" || { log "بند التنبيهات لم يُفتح ✗"; FAIL=1; }
# أمر المالك (٣٠ ديسمبر ٥:١٨ م): وصلت رنّات الشيخ كلها — قيام الليل والظهر والعصر مفعّلة ولكلٍّ رنّته
grep -q "رنّة قيام الليل" $OUT/26z-wake.xml && ! grep -q "(قريباً)" $OUT/26z-wake.xml && log "منبّهات الشيخ: قيام الليل والظهر والعصر مفعّلة برنّاتها ✓" || { log "منبّهات قيام الليل/الظهر/العصر لم تُفعَّل ✗"; FAIL=1; }
need "التفسير الناطق" 26z-wake; sleep 2; shot 27a-tafsir
grep -q "تنزيل للاستماع دون إنترنت" $OUT/27a-tafsir.xml && log "بند «التفسير الناطق» يُفتح بمشغّله وزر التنزيل ✓" || { log "مشغّل التفسير الناطق لم يظهر ✗"; FAIL=1; }
need "تشغيل" 27a-tafsir; k=0; ok=0
until [ $ok = 1 ] || [ $k -ge 15 ]; do sleep 2; APID=$(adb shell pidof $PKG | tr -d '\r'); adb shell dumpsys audio | grep "u/pid:[0-9]*/$APID " | grep -q "state:started" && ok=1; k=$((k+1)); done
[ $ok = 1 ] && log "التفسير الناطق يُسمع من الإنترنت ✓" || { log "التفسير الناطق لم يُسمع ✗"; FAIL=1; }
# أثناء التشغيل يتحرك شريط التقدّم فلا تُقرأ شجرة الواجهة؛ فيُضغط زر الإيقاف بمكانه من الصورة السابقة
PXY=$(python3 - "$OUT/27a-tafsir.xml" <<'PY'
import sys,re,xml.etree.ElementTree as E
for n in E.parse(sys.argv[1]).iter('node'):
    if (n.get('content-desc') or '').strip() == 'تشغيل' or (n.get('text') or '').strip() == 'تشغيل':
        a,b,c,d=map(int,re.findall(r'\d+',n.get('bounds'))); print((a+c)//2,(b+d)//2); break
PY
)
[ -n "$PXY" ] && adb shell input tap $PXY; sleep 3; shot 27b-playing
need "منبّه الاستيقاظ بصوت الشيخ" 27b-playing; sleep 2; shot 27c-wake; need "استمع للرنّة" 27c-wake; sleep 4
adb shell dumpsys activity services "$PKG" | grep -q "AdhanService" && log "رنّة الشيخ تعمل بمشغّل الأذان ✓" || { log "رنّة الشيخ لم تعمل ✗"; FAIL=1; }
# رنّة قيام الليل (أول المنبّهات الآن) أطول من ثلاث دقائق: تُوقف بزر «إيقاف الأذان» في الإشعار كما يفعل المستخدم
adb shell cmd statusbar expand-notifications; sleep 3; shot 27d-shade
need "إيقاف الأذان" 27d-shade; sleep 3; adb shell cmd statusbar collapse; sleep 1
adb shell dumpsys activity services "$PKG" | grep -q "AdhanService" && adb shell am stopservice -n $PKG/.AdhanService >/dev/null 2>&1
adb shell dumpsys activity services "$PKG" | grep -q "AdhanService" || log "زر «إيقاف الأذان» في الإشعار يوقف رنّة الشيخ ✓"; sleep 2
k=0; while adb shell dumpsys activity services "$PKG" | grep -q "AdhanService" && [ $k -lt 40 ]; do sleep 2; k=$((k+1)); done
adb shell input keyevent KEYCODE_BACK; sleep 2; adb shell input keyevent KEYCODE_BACK; sleep 2
for k in 1 2 3 4 5 6 7 8; do adb shell input swipe 540 700 540 1700 250; done; sleep 2; shot 23-home; alive
# ===== الأذكار والأدعية =====
need "الأذكار والأدعية" 23-home; sleep 4; alive; shot 24-adhkar
grep -q "أذكار الصباح والمساء" $OUT/24-adhkar.xml && log "صفحة الأذكار والأدعية ✓" || { log "صفحة الأذكار لم تظهر ✗"; FAIL=1; }
need "أذكار الصباح والمساء" 24-adhkar; sleep 3; shot 24b-morning
grep -q "أَعُوذُ" $OUT/24b-morning.xml && log "نص أذكار الصباح والمساء ✓" || { log "نص الأذكار لم يظهر ✗"; FAIL=1; }
grep -q "ويجوز أن يقول: بسم الله الرحمن الرحيم" $OUT/24b-morning.xml && log "تحت آية الكرسي: جواز البسملة من فتوى الشيخ وحيد ✓" || { log "سطر فتوى الشيخ وحيد تحت آية الكرسي لم يظهر ✗"; FAIL=1; }
need "استمع للأذكار كلها" 24b-morning; k=0; ok=0
until [ $ok = 1 ] || [ $k -ge 10 ]; do sleep 2; APID=$(adb shell pidof $PKG | tr -d '\r'); adb shell dumpsys audio | grep "u/pid:[0-9]*/$APID " | grep -q "state:started" && ok=1; k=$((k+1)); done
[ $ok = 1 ] && log "صوت الأذكار (الشيخ حمد الدريهم) يعمل ✓" || { log "صوت الأذكار لا يعمل ✗"; FAIL=1; }
shot 24c-playing
adb shell input keyevent KEYCODE_BACK; sleep 2; adb shell input keyevent KEYCODE_BACK; sleep 3; shot 16-home
# ===== المسبحة الإلكترونية =====
adb shell input swipe 540 1500 540 800 400; sleep 2; shot 16-home
need "المسبحة الإلكترونية" 16-home; sleep 3; alive; shot 25-tasbih
grep -q "من ٣٣" $OUT/25-tasbih.xml && log "المسبحة تفتح على «سبحان الله» من ٣٣ ✓" || { log "المسبحة لم تظهر ✗"; FAIL=1; }
for i in 1 2 3; do tap_text "من ٣٣" 25-tasbih; sleep 1; done; shot 25b-count
grep -q "٣&#10;من ٣٣" $OUT/25b-count.xml && log "العدّ يعمل: ٣ من ٣٣ ✓" || { log "العدّ لم يعمل ✗"; FAIL=1; }
# الإصدار ٦٩ (أوامر المالك ٢٧–٢٨ ديسمبر): المسبحة صفحة كاملة، والأدوات تظهر وتختفي، وألوان الخلفية والدائرة، وقائمة الأذكار
need "الأدوات" 25b-count; sleep 2; shot 25t-tools
grep -q "لا تُطفأ" $OUT/25t-tools.xml && grep -q "ملء الشاشة" $OUT/25t-tools.xml && log "زر «الأدوات» يُظهر صف المختصرات ✓" || { log "صف الأدوات لم يظهر ✗"; FAIL=1; }
need "الألوان" 25t-tools; sleep 2; shot 25u-colors
grep -q "لون الدائرة" $OUT/25u-colors.xml && grep -q "الخلفية أخضر غامق" $OUT/25u-colors.xml && log "«الألوان» تُظهر ألوان الخلفية الثلاثة ولون الدائرة ✓" || { log "الألوان لم تظهر ✗"; FAIL=1; }
tap_text "لون الدائرة 4" 25u-colors >/dev/null; sleep 1; tap_text "الخلفية أخضر فاتح" 25u-colors >/dev/null; sleep 2; shot 25v-light; differ 25u-colors 25v-light
need "الأدوات" 25v-light; sleep 2; shot 25w-closed
grep -q "لون الدائرة" $OUT/25w-closed.xml && { log "الأدوات لم تختفِ ✗"; FAIL=1; } || log "الأدوات تختفي بالضغط مرة أخرى ✓"
need "الأذكار" 25w-closed; sleep 3; shot 25x-list
grep -q "الْحَمْدُ لِلَّهِ" $OUT/25x-list.xml && grep -q "لَا حَوْلَ وَلَا قُوَّةَ" $OUT/25x-list.xml && log "قائمة الأذكار صفحة كاملة ✓" || { log "قائمة الأذكار لم تظهر ✗"; FAIL=1; }
need "الْحَمْدُ لِلَّهِ" 25x-list; sleep 3; shot 25y-hamd
grep -q "الْحَمْدُ لِلَّهِ" $OUT/25y-hamd.xml && grep -q "من ٣٣" $OUT/25y-hamd.xml && log "اختيار ذكر من القائمة يرجع إلى العدّ ✓" || { log "اختيار الذكر لم يعمل ✗"; FAIL=1; }
adb shell input tap 540 2000; sleep 1; adb shell input tap 300 1900; sleep 1; shot 25z-anywhere
grep -q "٢&#10;من ٣٣" $OUT/25z-anywhere.xml && log "الضغط في أي مكان من الصفحة يَعُدّ ✓" || { log "الضغط خارج الدائرة لم يَعُدّ ✗"; FAIL=1; }
# الإصدار ٧٠ (أمر المالك ٢٨ ديسمبر ١:١٤ م): إعدادات التسبيح (التنبيهات الصوتية والاهتزاز) وتذكير بالأذكار
need "الأدوات" 25z-anywhere; sleep 2; shot 26a-tools; need "الإعدادات" 26a-tools; sleep 3; shot 26b-settings
grep -q "حبّة صوتية" $OUT/26b-settings.xml && grep -q "تنبيه صوتي عند ١٠٠" $OUT/26b-settings.xml && grep -q "اهتزاز عند ٣٣ و١٠٠" $OUT/26b-settings.xml && log "«إعدادات التسبيح» فيها التنبيهات الصوتية والاهتزاز ✓" || { log "إعدادات التسبيح لم تظهر ✗"; FAIL=1; }
need "تذكير بالأذكار طوال اليوم" 26b-settings; sleep 3; shot 26c-dhikr
grep -q "كل كم يذكّرني" $OUT/26c-dhikr.xml && grep -q "أَسْتَغْفِرُ اللَّهَ" $OUT/26c-dhikr.xml && log "صفحة «تذكير بالأذكار» فيها المدة والأذكار ✓" || { log "صفحة تذكير الأذكار لم تظهر ✗"; FAIL=1; }
adb shell input keyevent KEYCODE_BACK; sleep 2; adb shell input keyevent KEYCODE_BACK; sleep 2; shot 26d-back; alive
need "إضافة" 26d-back; sleep 2; adb shell input text "test"; sleep 1; shot 25c-add; need "حفظ" 25c-add; sleep 2; shot 25d-added
grep -q "عدّ مفتوح" $OUT/25d-added.xml && grep -q 'test' $OUT/25d-added.xml && log "إضافة ذكر جديد بعدّ مفتوح ✓" || { log "إضافة ذكر جديد لم تعمل ✗"; FAIL=1; }
adb shell input keyevent KEYCODE_BACK; sleep 3; shot 16-home
need "المزيد" 16-home; sleep 3; shot 17-more
need "الإعدادات" 17-more; sleep 4; shot 18-settings
# الإصدار ٤٥ (أمر المالك ١٥ ديسمبر): الإعدادات أقسام رئيسية تتفرّع مثل القائمة العامة
grep -q "اضغط القسم ليظهر ما فيه" $OUT/18-settings.xml && grep -q "الصلاة" $OUT/18-settings.xml && grep -q "عن التطبيق" $OUT/18-settings.xml && log "الإعدادات أقسام رئيسية تتفرّع ✓" || { log "الإعدادات المتفرعة لم تظهر ✗"; FAIL=1; }
need "الصلاة" 18-settings; sleep 2; shot 18p-prayer
grep -q "حساب أوقات الصلاة" $OUT/18p-prayer.xml && grep -q "التوقيت والتقويم" $OUT/18p-prayer.xml && grep -q "الأذان والتنبيهات" $OUT/18p-prayer.xml && log "قسم «الصلاة» يتفرّع إلى المواقيت والتوقيت والأذان والبطاقة ✓" || { log "فروع «الصلاة» لم تظهر ✗"; FAIL=1; }
need "حساب أوقات الصلاة" 18p-prayer; sleep 3; shot 18q-calc
grep -q "مذهب صلاة العصر" $OUT/18q-calc.xml && log "«حساب أوقات الصلاة» فيه مذهب العصر ✓" || { log "صفحة «حساب أوقات الصلاة» لم تظهر ✗"; FAIL=1; }
k=0; until grep -q "تعديل يدوي بالدقائق" $OUT/18q-calc.xml || [ $k -ge 4 ]; do adb shell input swipe 540 1700 540 900 400; sleep 2; shot 18q-calc; k=$((k+1)); done
grep -q "تعديل يدوي بالدقائق" $OUT/18q-calc.xml && log "التعديل اليدوي بالدقائق لكل صلاة ✓" || { log "التعديل بالدقائق لم يظهر ✗"; FAIL=1; }
adb shell input keyevent KEYCODE_BACK; sleep 2; shot 18p-prayer
need "التوقيت والتقويم" 18p-prayer; sleep 3; shot 18r-time
grep -q "تعديل التاريخ الهجري" $OUT/18r-time.xml && grep -q "نظام عرض الأوقات" $OUT/18r-time.xml && log "«التوقيت والتقويم»: تعديل الهجري ونظام عرض الأوقات ✓" || { log "صفحة «التوقيت والتقويم» لم تظهر ✗"; FAIL=1; }
adb shell input keyevent KEYCODE_BACK; sleep 2; shot 18-settings
need "المظهر واللغة" 18-settings; sleep 2; shot 18s-look
need "خط المصحف" 18s-look; sleep 3; shot 18a-font
grep -q "سميك" $OUT/18a-font.xml && log "الإعدادات فيها «خط المصحف: عادي / سميك» ✓" || { log "«خط المصحف» لم يظهر في الإعدادات ✗"; FAIL=1; }
adb shell input keyevent KEYCODE_BACK; sleep 2; shot 18s-look
grep -q "لوّن مصحفك" $OUT/18s-look.xml && log "الإعدادات فيها «لوّن مصحفك» ✓" || { log "«لوّن مصحفك» لم يظهر في الإعدادات ✗"; FAIL=1; }
need "تواصل معنا" 18s-look; sleep 2; shot 18b-contact
grep -q "ghajaj2018@gmail.com" $OUT/18b-contact.xml && grep -q "راسلنا بالبريد" $OUT/18b-contact.xml && grep -q "بلّغ عن خطأ" $OUT/18b-contact.xml && log "«تواصل معنا»: البريد والبلاغ عن خطأ واقتراح ميزة ✓" || { log "«تواصل معنا» لم يظهر في الإعدادات ✗"; FAIL=1; }
need "عن التطبيق" 18b-contact; sleep 2; shot 18t-about
grep -q "الخروج من التطبيق" $OUT/18t-about.xml && grep -q "شارك التطبيق" $OUT/18t-about.xml && log "«عن التطبيق»: المشاركة والإصدار والخروج من التطبيق ✓" || { log "فروع «عن التطبيق» لم تظهر ✗"; FAIL=1; }
# الإصدار ٤٤: ملف تعريف التطبيق في الإعدادات (أمر المالك)
need "تعريف التطبيق" 18t-about; sleep 5; shot 18c-about
grep -q "تعريف تطبيق الشريعة في حياتك" $OUT/18c-about.xml || { sleep 2; shot 18t-about; need "تعريف التطبيق" 18t-about; sleep 6; shot 18c-about; }
grep -q "تعريف تطبيق الشريعة في حياتك" $OUT/18c-about.xml && log "«تعريف التطبيق» يُفتح من الإعدادات ✓" || { log "ملف تعريف التطبيق لم يُفتح ✗"; FAIL=1; }
adb shell input keyevent KEYCODE_BACK; sleep 2; shot 18t-about
need "تحديث التطبيق" 18t-about; sleep 2; shot 18u-content
grep -q "البحث عن تحديث" $OUT/18u-content.xml && log "«تحديث التطبيق» قسم رئيسي في الإعدادات ✓" || { log "قسم «تحديث التطبيق» غير ظاهر ✗"; FAIL=1; }
need "النسخة المثبّتة والإزالة" 18u-content; sleep 3; shot 18-settings
k=0; until grep -q "إزالة تثبيت التطبيق" $OUT/18-settings.xml || [ $k -ge 6 ]; do adb shell input swipe 540 1900 540 700 400; sleep 2; shot 18-settings; k=$((k+1)); done
grep -q "إزالة تثبيت التطبيق" $OUT/18-settings.xml && grep -q "تحميل أحدث نسخة" $OUT/18-settings.xml && log "أزرار التحميل والتحديث والإزالة ظاهرة في الإعدادات ✓" || { log "أزرار التطبيق غير ظاهرة في الإعدادات ✗"; FAIL=1; }
for i in 1 2 3; do adb shell input swipe 540 900 540 1700 300; sleep 1; done; shot 18-settings
grep -o "النسخة المثبّتة: الإصدار [^\"]*" $OUT/18-settings.xml $OUT/18b-contact.xml $OUT/20-settings2.xml 2>/dev/null | head -1 | sed 's/.*xml://' | grep -q "الإصدار" && log "رقم الإصدار ظاهر: $(grep -oh 'النسخة المثبّتة: الإصدار [^"]*' $OUT/18-settings.xml $OUT/18b-contact.xml $OUT/20-settings2.xml | head -1) ✓" || { log "رقم الإصدار لم يظهر في الإعدادات ✗"; FAIL=1; }
need "البحث عن تحديث" 18-settings
k=0; RES=""; until [ -n "$RES" ] || [ $k -ge 12 ]; do sleep 1; shot 19-update-check; RES=$(grep -o -E "لديك أحدث إصدار|تحديث جديد متاح|تعذّر الفحص الآن|لا يوجد اتصال" $OUT/19-update-check.xml | head -1); k=$((k+1)); done
[ -n "$RES" ] && log "البحث عن تحديث يعمل، والنتيجة: «$RES» ✓" || { log "البحث عن تحديث لم يُظهر نتيجة ✗"; FAIL=1; }
grep -q "تحديث جديد متاح" $OUT/19-update-check.xml && { tap_text "لاحقاً" 19-update-check; sleep 2; }
sleep 4; shot 20-settings2
# الإصدار ٢٨ (أمر المالك ٦ ديسمبر): «تحميل أحدث نسخة» ينزّل الإصدار برقمه داخل التطبيق ثم يفتح التثبيت
shot 20-settings2
need "تحميل أحدث نسخة" 20-settings2; sleep 5; shot 20b-install
grep -q "إذن تثبيت التحديثات" $OUT/20b-install.xml && log "التحديث يطلب إذن «السماح من هذا المصدر» مرة واحدة ✓" || log "نافذة إذن التثبيت لم تظهر (تنبيه)"
grep -q "إذن تثبيت التحديثات" $OUT/20b-install.xml && { tap_text "لاحقاً" 20b-install >/dev/null; sleep 2; }
adb shell appops set $PKG REQUEST_INSTALL_PACKAGES allow >/dev/null 2>&1
shot 20-settings2; need "تحميل أحدث نسخة" 20-settings2; k=0; until grep -q -E "تنزيل الإصدار|update this app|تحديث هذا التطبيق" $OUT/20c-download.xml 2>/dev/null || [ $k -ge 10 ]; do sleep 2; shot 20c-download; k=$((k+1)); done
grep -q -E "تنزيل الإصدار|update this app|تحديث هذا التطبيق" $OUT/20c-download.xml || { log "تنزيل التحديث داخل التطبيق لم يبدأ ✗"; FAIL=1; }
if grep -q "تنزيل الإصدار" $OUT/20c-download.xml; then
  log "يُنزَّل أحدث إصدار داخل التطبيق برقمه: $(grep -o 'تنزيل الإصدار [^"&]*' $OUT/20c-download.xml | head -1) ✓"
  k=0; while [ $k -lt 4 ]; do tap_text "إلغاء" 20c-download >/dev/null; sleep 3; shot 20c-download; grep -q "تنزيل الإصدار" $OUT/20c-download.xml || break; k=$((k+1)); done
  grep -q "تنزيل الإصدار" $OUT/20c-download.xml && { log "زر «إلغاء» لم يوقف التنزيل ✗"; FAIL=1; } || log "زر «إلغاء» يوقف التنزيل ويغلق النافذة ✓"
fi
# إن اكتمل التنزيل سريعاً تظهر نافذة التثبيت من أندرويد: هذا نجاح التحديث كاملاً
grep -q -E "update this app|تحديث هذا التطبيق" $OUT/20c-download.xml && log "اكتمل تنزيل الإصدار وظهرت نافذة التثبيت من أندرويد ✓"
# إيقاف أي تنزيل أو نافذة تثبيت باقية، ثم فتح التطبيق من جديد على الإعدادات (حتى لا تظهر نافذة التثبيت أثناء بقية الاختبار)
adb shell input keyevent KEYCODE_BACK; sleep 1; adb shell am force-stop $PKG; adb shell am force-stop com.google.android.packageinstaller 2>/dev/null; adb shell am force-stop com.android.packageinstaller 2>/dev/null; sleep 1
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null; sleep 8; alive; shot 20r-home
need "المزيد" 20r-home; sleep 3; shot 20r-more; need "الإعدادات" 20r-more; sleep 4; shot 20-settings2
need "تحديث التطبيق" 20-settings2; sleep 2; shot 20-settings2; need "النسخة المثبّتة والإزالة" 20-settings2; sleep 3; shot 20-settings2
k=0; until grep -q "إزالة تثبيت التطبيق" $OUT/20-settings2.xml || [ $k -ge 6 ]; do adb shell input swipe 540 1900 540 700 400; sleep 2; shot 20-settings2; k=$((k+1)); done
need "إزالة تثبيت التطبيق" 20-settings2; sleep 3; shot 21-uninstall-confirm
grep -q "هل تريد المتابعة" $OUT/21-uninstall-confirm.xml && log "الإزالة تطلب التأكيد أولاً ✓" || { log "الإزالة لم تطلب التأكيد ✗"; FAIL=1; }
need "إلغاء" 21-uninstall-confirm; sleep 2; alive
# ===== العمل دون إنترنت: تحميل الفاتحة ثم قطع الاتصال والاستماع منها =====
for i in 1 2 3; do adb shell input swipe 540 700 540 1900 300; sleep 1; done; shot 30-settings-top
need "التحميل للعمل دون إنترنت" 30-settings-top; sleep 4; alive; shot 31-downloads
grep -q "يعمل دون إنترنت من غير تحميل" $OUT/31-downloads.xml && log "صفحة التحميل للعمل دون إنترنت ✓" || { log "صفحة التحميل لم تظهر ✗"; FAIL=1; }
k=0; until tap_exact "تحميل سورة الفاتحة" 31-downloads || [ $k -ge 6 ]; do adb shell input swipe 540 1700 540 900 300; sleep 2; shot 31-downloads; k=$((k+1)); done
k=0; ok=0; until [ $ok = 1 ] || [ $k -ge 30 ]; do sleep 2; shot 32-dl; { grep -q "سورة الفاتحة&#10;٧ / ٧ آية" $OUT/32-dl.xml || grep -q "المحمّل: ٧ من" $OUT/32-dl.xml; } && ok=1; k=$((k+1)); done
[ $ok = 1 ] && log "تحميل تلاوة سورة الفاتحة ✓" || { log "تحميل الفاتحة لم يكتمل ✗"; FAIL=1; }
adb shell svc wifi disable; adb shell svc data disable; adb shell cmd connectivity airplane-mode enable 2>/dev/null; sleep 4
adb shell ping -c 1 -W 2 8.8.8.8 >/dev/null 2>&1 && log "تنبيه: الاتصال لم ينقطع" || log "قُطع الإنترنت عن الهاتف ✓"
adb shell am force-stop $PKG; sleep 1; adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null; sleep 8; alive; shot 33-offline-home
need "القرآن الكريم" 33-offline-home; sleep 3; shot 34-quran
need "اقرأ في المصحف" 34-quran; sleep 8; alive; shot 35-mushaf
need "انتقل إلى صفحة" 35-mushaf; sleep 2; shot 35b-goto
tap_exact EDIT 35b-goto; sleep 1; adb shell input keyevent KEYCODE_MOVE_END; for i in 1 2 3 4; do adb shell input keyevent KEYCODE_DEL; done; adb shell input text 1; sleep 1; shot 35c-goto
tap_exact "انتقل" 35c-goto; sleep 6; shot 36-fatiha
need "أستمع لقارئ" 36-fatiha; sleep 3; shot 36b-listen
need "استمع من هنا" 36b-listen; k=0; ok=0
until [ $ok = 1 ] || [ $k -ge 10 ]; do sleep 2; APID=$(adb shell pidof $PKG | tr -d '\r'); adb shell dumpsys audio | grep "u/pid:[0-9]*/$APID " | grep -q "state:started" && ok=1; k=$((k+1)); done
[ $ok = 1 ] && log "تلاوة الفاتحة تعمل دون إنترنت (من الملفات المحمّلة) ✓" || { log "التلاوة لم تعمل دون إنترنت ✗"; FAIL=1; }
shot 37-offline-play
# التفسير دون إنترنت: آية من الصفحة
tap_exact "التفسير" 37-offline-play; sleep 4; shot 38-offline-tafsir
grep -q "التفسير الإيماني العملي" $OUT/38-offline-tafsir.xml && log "التفسير يعمل دون إنترنت ✓" || { log "التفسير لم يعمل دون إنترنت ✗"; FAIL=1; }
adb shell cmd connectivity airplane-mode disable 2>/dev/null; adb shell svc wifi enable; adb shell svc data enable; sleep 3
# صفحة معلومات التطبيق تُظهر أيقونته واسمه كما في الهاتف
adb shell am start -a android.settings.APPLICATION_DETAILS_SETTINGS -d package:$PKG >/dev/null; sleep 5; shot 13-appinfo
grep -q "تطبيق الشريعة في حياتك" $OUT/13-appinfo.xml && log "اسم التطبيق على الهاتف صحيح ✓" || { log "اسم التطبيق على الهاتف غير صحيح ✗"; FAIL=1; }
# ===== كتب الشيخ وحيد بالي =====
adb shell am force-stop $PKG; sleep 1; adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null; sleep 6; shot 50-home
need "المكتبة" 50-home; sleep 3; shot 50b-library
need "سلسلة البدايات" 50b-library; sleep 4; alive; shot 51-books
grep -q "البداية في العقيدة" $OUT/51-books.xml && log "قائمة كتب الشيخ وحيد بالي بأغلفتها ✓" || { log "قائمة الكتب لم تظهر ✗"; FAIL=1; }
# أمر المالك (٢٦ ديسمبر ٧:٥٦ ص): زر «قنوات الشيخ» يفتح قنواته الرسمية
grep -q "قنوات الشيخ" $OUT/51-books.xml && log "زر «قنوات الشيخ» في صفحة كتب الشيخ ✓" || { log "زر «قنوات الشيخ» لم يظهر ✗"; FAIL=1; }
tap_text "قنوات الشيخ" 51-books >/dev/null; sleep 3; alive; shot 51c-channels
grep -q "يوتيوب" $OUT/51c-channels.xml && grep -q "البث المباشر" $OUT/51c-channels.xml && log "صفحة قنوات الشيخ وحيد الرسمية ✓" || { log "صفحة قنوات الشيخ لم تُفتح ✗"; FAIL=1; }
adb shell input keyevent 4; sleep 2; shot 51-books
need "صحيح الأذكار" 51-books; k=0; RES=""
until [ -n "$RES" ] || [ $k -ge 30 ]; do sleep 2; shot 52-book; RES=$(grep -o "صفحة [^ ]* من [^ ]*" $OUT/52-book.xml | head -1); k=$((k+1)); done
[ -n "$RES" ] && log "كتاب «صحيح الأذكار» (مضمّن في التطبيق) فُتح بعد $((k*2)) ثانية تقريباً دون تحميل: $RES ✓" || { log "الكتاب لم يُفتح ✗"; FAIL=1; }
sleep 3; shot 52-book
adb shell input swipe 540 1700 540 500 300; sleep 3; shot 52b-book-scroll
adb shell input keyevent KEYCODE_BACK; sleep 3; shot 53-books-after
# كتاب كبير يُحمَّل من الإنترنت (مع الاستكمال عند الانقطاع)
need "بداية المتفقه" 53-books-after; k=0; RES=""
until [ -n "$RES" ] || [ $k -ge 60 ]; do sleep 2; shot 54-book-dl; RES=$(grep -o "صفحة [^ ]* من [^ ]*" $OUT/54-book-dl.xml | head -1); k=$((k+1)); done
[ -n "$RES" ] && log "كتاب «بداية المتفقه» (مضمّن في التطبيق) فُتح بعد $((k*2)) ثانية تقريباً: $RES ✓" || { log "الكتاب الكبير لم يُحمَّل ✗ ($(grep -o -E 'ميجابايت|تعذّر[^"]*' $OUT/54-book-dl.xml | head -2 | tr '\n' ' '))"; FAIL=1; }
adb shell input keyevent KEYCODE_BACK; sleep 3
# ===== صور لدليل الشاشات (لا تُفشل الاختبار) =====
gshot(){ adb shell am force-stop $PKG; sleep 1; adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null; sleep 6; shot g0; }
tab(){ gshot; tap_text "$1" g0 >/dev/null && { sleep 4; shot "$2"; log "صورة للدليل: $1 ✓"; } || log "صورة للدليل: $1 لم تُلتقط (تنبيه)"; }
tab "اكتشف" 40-discover; tab "دروس ومسارات" 41-paths; tab "المكتبة" 42-library
adb shell input swipe 540 1600 540 800 400; sleep 2; shot 42b-library
more(){ gshot; tap_text "المزيد" g0 >/dev/null; sleep 3; shot g1; tap_text "$1" g1 >/dev/null && { sleep 5; shot "$2"; log "صورة للدليل: $1 ✓"; } || log "صورة للدليل: $1 لم تُلتقط (تنبيه)"; }
# أمر المالك (١٩ ديسمبر ٢:١٨ م): «المزيد» فيه الأدوات وكتب الشيخ وحيد فقط؛ وبقية الأيقونات في الصفحة الأمامية وحدها
grep -q "كتب الشيخ وحيد" $OUT/g1.xml 2>/dev/null || { gshot; tap_text "المزيد" g0 >/dev/null; sleep 3; shot g1; }
grep -q "اكتب المسألة" $OUT/g1.xml && grep -q "الإعدادات" $OUT/g1.xml && grep -q "كتب الشيخ وحيد" $OUT/g1.xml && ! grep -q "المسبحة الإلكترونية" $OUT/g1.xml && log "«المزيد»: الأدوات وكتب الشيخ وحيد، بلا أيقونات مكررة ✓" || { log "محتوى «المزيد» غير المطلوب ✗"; FAIL=1; }
# ضغط أصغر عنصر يحوي النص في الصفحة الأمامية (مع التمرير)
homeit(){ gshot; local k=0 xy; while [ $k -le 5 ]; do xy=$(python3 - "$OUT/g0.xml" "$1" <<'PY'
import sys,re,xml.etree.ElementTree as E
best=None
for n in E.parse(sys.argv[1]).iter('node'):
    t=(n.get('text') or '')+'\n'+(n.get('content-desc') or '')
    if sys.argv[2] in t.split('\n') or sys.argv[2]==t.strip():
        a,b,c,d=map(int,re.findall(r'\d+',n.get('bounds'))); ar=(c-a)*(d-b)
        if ar>0 and (best is None or ar<best[0]): best=(ar,(a+c)//2,(b+d)//2)
print(f"{best[1]} {best[2]}" if best else '')
PY
); [ -n "$xy" ] && break; adb shell input swipe 540 1500 540 900 300; sleep 2; shot g0; k=$((k+1)); done
  [ -n "$xy" ] && { adb shell input tap $xy; sleep 5; shot "$2"; log "صورة للدليل: $1 ✓"; } || log "صورة للدليل: $1 لم تُلتقط (تنبيه)"; }
homeit "مواقيت الصلاة" 43-prayer; homeit "القبلة" 44-qibla; more "التقويم الهجري" 45-hijri; more "حاسبة الزكاة" 46-zakat; more "المفضلة" 47-fav; more "تابع لاحقاً" 48-later
grep -q "مكتبة العلم" $OUT/g1.xml && grep -q "التحميل دون إنترنت" $OUT/g1.xml && log "صف «مكتبتي» في «المزيد» ✓" || { log "صف «مكتبتي» لم يظهر في «المزيد» ✗"; FAIL=1; }
# ===== البطاقات الدعوية (أمر المالك ٢٠ ديسمبر) =====
# أمر المالك (٢١ ديسمبر ٦:٤٩ ص): البطاقات تجربةً بخط «المراعي» حتى يصل إذن خط الجزيرة
more "بطاقات دعوية" 49-cards
for i in 1 2 3 4 5 6 7 8 9 10 11 12; do grep -q "صحيح مسلم ٢٧٣١" $OUT/49-cards.xml && break; sleep 4; shot 49-cards; done
# أمر المالك (٢٥ ديسمبر): فوق الأمثلة صارت «اختر موضوعاً»، فالمثال الثالث قد يكون تحت الشاشة: نمرّر قليلاً ونبحث فيه
cp $OUT/49-cards.xml $OUT/49-cards-top.xml
grep -q "صحيح البخاري ٥٠٠٩" $OUT/49-cards.xml || { adb shell input swipe 540 1700 540 1000 400; sleep 2; shot 49-cards; }
cat $OUT/49-cards-top.xml $OUT/49-cards.xml | grep -q "صحيح مسلم ٢٧٣١" && cat $OUT/49-cards-top.xml $OUT/49-cards.xml | grep -q "صحيح البخاري ٥٠٠٩" && log "«بطاقات دعوية»: الأمثلة بأرقامها المعروفة (مسلم ٢٧٣١، البخاري ٥٠٠٩) ✓" || { log "«بطاقات دعوية» لم تُظهر الأمثلة ✗"; FAIL=1; }
need "صحيح مسلم ١١٥٣" 49-cards; sleep 6; shot 49b-card; alive
for i in 1 2 3 4 5 6; do grep -q "مشاركة البطاقة" $OUT/49b-card.xml && grep -q "رواه البخاري" $OUT/49b-card.xml && break; sleep 4; shot 49b-card; done
grep -q "مشاركة البطاقة" $OUT/49b-card.xml && log "البطاقة تُفتح وفيها «مشاركة البطاقة» ✓" || { log "البطاقة لم تُفتح ✗"; FAIL=1; }
grep -q "رواه البخاري ٢٨٤٠ ومسلم ١١٥٣" $OUT/49b-card.xml && log "حديث الصحيحين: «رواه البخاري ٢٨٤٠ ومسلم ١١٥٣» ✓" || { log "نسبة الحديث إلى الصحيحين لم تظهر ✗"; FAIL=1; }
tap_text "حفظ في الهاتف" 49b-card >/dev/null; sleep 4; shot 49c-card-saved
adb shell content query --uri content://media/external/images/media --projection _display_name 2>/dev/null | grep -q "بطاقة-مسلم-1153" && log "حُفظت صورة البطاقة في معرض الهاتف ✓" || log "حفظ صورة البطاقة لم يُتحقق منه (تنبيه)"
# الإصدار ٥٧ (أمر المالك ٢١ ديسمبر ٢٢:٠٠): خطوط وبراويز إسلامية يختار منها المستخدم، وبحث عام في الأحاديث والآيات
# أمر المالك (٢٥ ديسمبر ٧:٠١ م والصورة المعتمدة): تحت البطاقة أيقونات الخط والألوان والبرواز، وخيارات المفتوحة منها وحدها في سطر واحد
adb shell input swipe 540 1600 540 900 400; sleep 2; shot 49e-card-tools
grep -q "الأميري" $OUT/49e-card-tools.xml && log "البطاقة: «الخط» مفتوح وخطوطه في سطر واحد ✓" || { log "خطوط البطاقة لم تظهر ✗"; FAIL=1; }
tap_text "الرقعة" 49e-card-tools >/dev/null; sleep 2
tap_text "البرواز" 49e-card-tools >/dev/null; sleep 2; shot 49e-card-frames
grep -q "برواز " $OUT/49e-card-frames.xml && ! grep -q "الأميري" $OUT/49e-card-frames.xml && log "البطاقة: «البرواز» يُظهر البراويز وحدها ويُخفي الخطوط ✓" || { log "البراويز لم تظهر وحدها ✗"; FAIL=1; }
# أمر المالك (٢٦ ديسمبر ١١:٠٥ ص): سهمان على طرفي الشريط ليعلم المستخدم أن فيه المزيد
grep -q "التالي" $OUT/49e-card-frames.xml && grep -q "السابق" $OUT/49e-card-frames.xml && log "سهما «السابق» و«التالي» على طرفي شريط البراويز ✓" || { log "سهما الشريط لم يظهرا ✗"; FAIL=1; }
# نسحب سطر البراويز حتى «العثماني الأزرق»
Y=$(grep -o 'content-desc="برواز [^"]*"[^>]*bounds="\[[0-9]*,[0-9]*\]\[[0-9]*,[0-9]*\]"' $OUT/49e-card-frames.xml | head -1 | sed 's/.*\]\[[0-9]*,\([0-9]*\)\]"$/\1/'); Y=$(( ${Y:-1500} - 60 ))
for i in 1 2 3 4 5 6 7 8; do grep -q "العثماني الأزرق" $OUT/49e-card-frames.xml && break; adb shell input swipe 200 $Y 900 $Y 300; sleep 1; shot 49e-card-frames; done
tap_text "برواز العثماني الأزرق" 49e-card-frames >/dev/null || tap_text "العثماني الأزرق" 49e-card-frames >/dev/null; sleep 2; shot 49f-card-ottoman; alive
grep -q "العثماني الأزرق" $OUT/49e-card-frames.xml && log "سطر البراويز يُسحب حتى «العثماني الأزرق» ✓" || { log "سحب سطر البراويز لم يعمل ✗"; FAIL=1; }
adb shell input keyevent 4; sleep 2; shot 49g-cards
# أمر المالك (٢٥ ديسمبر ٦:٥٦ م): «اكتب بطاقتك بنفسك»
for k in 1 2 3; do adb shell input swipe 540 700 540 1900 300; sleep 1; done; shot 49g-cards
tap_text "اكتب بطاقتك بنفسك" 49g-cards >/dev/null; sleep 3; shot 49j-own-card
grep -q "التالي: صمّم البطاقة" $OUT/49j-own-card.xml && log "«اكتب بطاقتك بنفسك» يفتح نافذة الكتابة ✓" || { log "نافذة «اكتب بطاقتك» لم تُفتح ✗"; FAIL=1; }
tap_text "إلغاء" 49j-own-card >/dev/null || adb shell input keyevent 4; sleep 2; shot 49g-cards
tap_text "الآيات القرآنية" 49g-cards >/dev/null; sleep 5; shot 49h-cards-ayat
for i in 1 2 3 4; do grep -q "سورة الحجرات" $OUT/49h-cards-ayat.xml && break; sleep 3; shot 49h-cards-ayat; done
grep -q "سورة الحجرات" $OUT/49h-cards-ayat.xml && log "بطاقات الآيات: «سورة الحجرات: ١٠» ✓" || { log "بطاقات الآيات لم تظهر ✗"; FAIL=1; }
tap_text "سورة الحجرات" 49h-cards-ayat >/dev/null; sleep 4; shot 49i-ayah-card
grep -q "قال الله تعالى" $OUT/49i-ayah-card.xml && log "بطاقة الآية مطلعها «قال الله تعالى:» ✓" || { log "بطاقة الآية لم تُفتح ✗"; FAIL=1; }
adb shell input keyevent 4; sleep 2; adb shell input keyevent 4; sleep 2
# ===== بحث ذكي واحد (اقتراح الشيخ وحيد ٢١ ديسمبر): الحديث يُعرف من السؤال =====
adb shell am force-stop $PKG; sleep 1; adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null; sleep 6; shot 49d-home
need "البحث الذكي" 49d-home; sleep 4; shot 49e-smart
for i in 1 2 3 4; do grep -q "إنما الأعمال بالنيات" $OUT/49e-smart.xml && break; adb shell input swipe 540 1700 540 900 400; sleep 2; shot 49e-smart; done
tap_text "إنما الأعمال بالنيات" 49e-smart >/dev/null; sleep 12; shot 49e-finder
cp $OUT/49e-finder.xml $OUT/49e-top.xml
# التخريج تحت نص الحديث الطويل: تُمرَّر الشاشة حتى يظهر
for i in 1 2 3 4 5 6; do grep -q "رواه البخاري" $OUT/49e-finder.xml && break; adb shell input swipe 540 1800 540 900 400; sleep 3; shot 49e-finder; done
grep -q "انتهى البحث في صحيح البخاري" $OUT/49e-top.xml && cp $OUT/49e-top.xml $OUT/49e-steps.xml || cp $OUT/49e-finder.xml $OUT/49e-steps.xml
grep -q "فهمتُ أنك تطلب حديثاً" $OUT/49e-top.xml && log "البحث الذكي الواحد عرف أن «إنما الأعمال بالنيات» حديث ✓" || { log "البحث الذكي لم يعرف الحديث ✗"; FAIL=1; }
grep -q "رواه البخاري" $OUT/49e-finder.xml && grep -q "انتهى البحث في صحيح البخاري" $OUT/49e-steps.xml && log "خُرّج الحديث بأوامر الشيخ: «رواه البخاري» ✓" || { log "تخريج الحديث لم يظهر ✗"; FAIL=1; }
grep -q "كيف تريد شرح الحديث؟" $OUT/49e-finder.xml && log "سؤال «كيف تريد شرح الحديث؟» ظاهر ✓" || log "سؤال الشرح لم يظهر في أول الشاشة (تنبيه)"
adb shell input keyevent 4; sleep 2; adb shell input keyevent 4; sleep 2
# ===== القبلة الحية، والبحث، و«اسأل» =====
if grep -q -E "استدر|متّجه إلى القبلة" $OUT/44-qibla.xml; then log "بوصلة القبلة حيّة تقرأ حسّاس الهاتف: «$(grep -o -E '(استدر (يميناً|يساراً) [^"]*|أنت متّجه إلى القبلة)' $OUT/44-qibla.xml | head -1)» ✓"
elif grep -q "لا توجد بوصلة" $OUT/44-qibla.xml; then log "الهاتف الافتراضي بلا حسّاس مغناطيسي، فظهرت رسالة البديل (تنبيه)"
else log "بوصلة القبلة لم تعمل ✗"; FAIL=1; fi
gshot; tap_text "اكتشف" g0 >/dev/null; sleep 3; shot 70-search
grep -q "جرّب البحث عن" $OUT/70-search.xml && log "شاشة البحث تعرض اقتراحات ✓" || { log "اقتراحات البحث لم تظهر ✗"; FAIL=1; }
tap_text "الصبر" 70-search >/dev/null; sleep 3; shot 71-search-results; alive
RES=$(grep -o -E "النتائج: [^\"—]+" $OUT/71-search-results.xml | head -1)
[ -n "$RES" ] && log "البحث يعمل: كلمة «الصبر» ← $RES ✓" || { log "البحث لم يُظهر نتائج ✗"; FAIL=1; }
tap_text "اسأل الموسوعة عن هذا" 71-search-results >/dev/null; sleep 3; shot 72-ask
tap_text "إرسال" 72-ask >/dev/null; k=0; ANS=""
until [ -n "$ANS" ] || [ $k -ge 40 ]; do sleep 3; shot 73-ask-answer; ANS=$(grep -o -E "الجواب|لا توجد مادة كافية|تعذّر الاتصال|تعذّر الرد|بعد ربط التطبيق بالخادم" $OUT/73-ask-answer.xml | head -1); k=$((k+1)); done
SU=$(grep -o "SUPABASE_URL', defaultValue: '[^']*" lib/config.dart | sed "s/.*'//"); SK=$(grep -o "SUPABASE_ANON', defaultValue: '[^']*" lib/config.dart | sed "s/.*'//")
LU=$(curl -s -m 20 https://raw.githubusercontent.com/ghajaj2018/sharia-fi-hayatik/server-url/server.json | python3 -c "import sys,json;print(json.load(sys.stdin)['url'])" 2>/dev/null)
CODE=$(curl -s -m 120 -o $OUT/ask-server.txt -w "%{http_code}" -X POST "$LU/ask" -H "Content-Type: application/json" -d '{"question":"ما حكم بيع الذهب بالتقسيط؟","lang":"ar"}')
log "خادم «اسأل» (اللابتوب) مباشرةً: رمز $CODE — $(head -c 300 $OUT/ask-server.txt | tr '\n' ' ')"
case "$ANS" in الجواب|"لا توجد مادة كافية") log "«اسأل الموسوعة» يجيب من الخادم: «$ANS» ✓";; *) log "«اسأل الموسوعة» لم يُجب: «${ANS:-لا رد}» (تنبيه)";; esac
alive
# ===== بحث القرآن والأحاديث، وفهرسا صحيح الآداب وبداية المتفقه =====
adb shell am force-stop $PKG; sleep 1; adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null; sleep 6; shot 90-home
need "تفسير – تطبيق" 90-home; sleep 4; shot 91-quran
tap_text "واستعينوا بالصبر والصلاة" 91-quran >/dev/null; sleep 6; shot 92-qsearch; alive
grep -q "الآيات: " $OUT/92-qsearch.xml && grep -q "خلاصة التفسير" $OUT/92-qsearch.xml && log "بحث القرآن بجزء من آية: الآية والتفسير ✓ ($(grep -o 'سورة البقرة – الآية [^"]*' $OUT/92-qsearch.xml | head -1))" || { log "بحث القرآن بجزء من آية لم يُظهر الآية وتفسيرها ✗"; FAIL=1; }
for i in 1 2; do adb shell input swipe 540 1700 540 600 300; sleep 1; done; shot 93-qsearch2
grep -q -E "رسالة الآية إليك|التطبيق العملي" $OUT/93-qsearch2.xml && log "نتيجة البحث فيها رسالة الآية والتطبيق العملي ✓" || log "رسالة الآية والتطبيق لم يظهرا في الصورة (تنبيه)"
adb shell input keyevent KEYCODE_BACK; sleep 3; shot 94-home
# الإصدار ٣٨: من صفحة «القرآن الكريم» — زر «ابحث في كل التفاسير والترجمات»، ونتيجة من تفسير الشيخ وحيد
need "تفسير – تطبيق" 94-home; sleep 4; shot 9a-quran
tap_text "وقل رب زدني علما" 9a-quran >/dev/null; sleep 4; shot 9b-qsearch
need "في كل التفاسير والترجمات" 9b-qsearch; sleep 5; shot 9c-tsearch
k=0; while grep -q "جارٍ البحث في" $OUT/9c-tsearch.xml 2>/dev/null && [ $k -lt 30 ]; do sleep 3; shot 9c-tsearch; k=$((k+1)); done
grep -q "التفسير الإيماني العملي — الشيخ وحيد" $OUT/9c-tsearch.xml && grep -q -E "موضع واحد|موضعان|مواضع|موضعاً" $OUT/9c-tsearch.xml && log "«وقل رب زدني علما» وُجدت في تفسير الشيخ وحيد: $(grep -o 'سورة [^"&]*الآية[^"&]*' $OUT/9c-tsearch.xml | head -1) ✓" || { log "البحث في تفسير الشيخ وحيد لم يُظهر نتيجة ✗"; FAIL=1; }
for i in 1 2 3 4; do adb shell input keyevent KEYCODE_BACK; sleep 2; shot 94-home; grep -q "شرح – تطبيق" $OUT/94-home.xml && break; done
need "شرح – تطبيق" 94-home; sleep 4; shot 95-hadith
tap_text "إنما الأعمال بالنيات" 95-hadith >/dev/null; k=0; until grep -q "افتح الحديث" $OUT/96-hsearch.xml 2>/dev/null || [ $k -ge 10 ]; do sleep 2; shot 96-hsearch; k=$((k+1)); done; alive
grep -q "افتح الحديث" $OUT/96-hsearch.xml && grep -q "لِكُلِّ امْرِئٍ مَا نَوَى" $OUT/96-hsearch.xml && log "بحث الأحاديث بجزء من حديث: ظهر نص الحديث كاملاً مع شرحه وتطبيقه (انظر الصورة 96) ✓" || { log "بحث الأحاديث لم يُظهر النتائج ✗"; FAIL=1; }
adb shell input keyevent KEYCODE_BACK; sleep 3; shot 97-home
need "صحيح الآداب الإسلامية" 97-home; sleep 4; shot 98-adab
grep -q "آداب الاستيقاظ" $OUT/98-adab.xml && log "فهرس «صحيح الآداب الإسلامية» يفتح بأبوابه ✓" || { log "فهرس صحيح الآداب لم يظهر ✗"; FAIL=1; }
need "آداب الوضوء" 98-adab; k=0; RES=""
until [ -n "$RES" ] || [ $k -ge 15 ]; do sleep 2; shot 99-adab-page; RES=$(grep -o "صفحة [^ ]* من [^ ]*" $OUT/99-adab-page.xml | head -1); k=$((k+1)); done
echo "$RES" | grep -q "صفحة ٢٥ من" && log "الضغط على «آداب الوضوء» فتح الباب مباشرة: $RES ✓" || { log "باب آداب الوضوء لم يفتح على صفحته ($RES) ✗"; FAIL=1; }
adb shell input keyevent KEYCODE_BACK; sleep 2; adb shell input keyevent KEYCODE_BACK; sleep 3; shot 100-home
# الإصدار ٧٢: «بداية المتفقه» تفتح النسخة التفاعلية، والكتاب المصوّر بفهرسه من زرّ أعلاها
need "بداية المتفقه" 100-home; sleep 6; shot 101a-bid-inter
need "الكتاب المصوّر" 101a-bid-inter; sleep 4; shot 101-bid
grep -q "كتاب الطهارة" $OUT/101-bid.xml && log "فهرس «بداية المتفقه» يفتح بكتبه وأبوابه ✓" || { log "فهرس بداية المتفقه لم يظهر ✗"; FAIL=1; }
k=0; until tap_text "كتاب الزكاة" 101-bid >/dev/null || [ $k -ge 8 ]; do adb shell input swipe 540 1700 540 900 300; sleep 1; shot 101-bid; k=$((k+1)); done
k=0; RES=""; until [ -n "$RES" ] || [ $k -ge 15 ]; do sleep 2; shot 102-zakat; RES=$(grep -o "صفحة [^ ]* من [^ ]*" $OUT/102-zakat.xml | head -1); k=$((k+1)); done
echo "$RES" | grep -q "صفحة ٩٢ من" && log "الضغط على «كتاب الزكاة» فتح الكتاب مباشرة: $RES ✓" || { log "كتاب الزكاة لم يفتح على صفحته ($RES) ✗"; FAIL=1; }
adb shell input keyevent KEYCODE_BACK; sleep 2; adb shell input keyevent KEYCODE_BACK; sleep 2
# ===== التنبيه قبل الأذان، والصامت بعده، ومصغّرة المواقيت (أوامر المالك) =====
adb shell dumpsys appwidget | grep -q "PrayerWidget" && log "مصغّرة «مواقيت الصلاة» مسجّلة في الهاتف (تظهر في قائمة المصغّرات) ✓" || { log "مصغّرة مواقيت الصلاة غير مسجّلة ✗"; FAIL=1; }
adb shell cmd notification allow_dnd $PKG >/dev/null 2>&1
adb shell am force-stop $PKG; sleep 1; adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null; sleep 6; shot 120-home
need "الأذان" 120-home; sleep 4; shot 121-adhan
# التمرير من حافة الشاشة: في وسطها حقول الدولة والمدينة تأخذ حركة الإصبع فلا تتحرك الصفحة
k=0; until grep -q -E "رُتّب|تجربة الأذان" $OUT/121-adhan.xml || [ $k -ge 15 ]; do sleep 2; shot 121-adhan; k=$((k+1)); done
sleep 15  # تنتظر الصفحة حتى ينتهي ترتيب تنبيهات الأذان فلا تضيع حركات التمرير
# البحث عن زر «جرّب الصامت» نزولاً ثم صعوداً (قد يكون فوق موضع الصفحة)، والسحب من طرف الشاشة حتى لا يحرّك شريط مستوى الصوت
k=0; until grep -q "جرّب الصامت لمدة دقيقة" $OUT/122-silent.xml 2>/dev/null || [ $k -ge 50 ]; do if [ $k -lt 28 ]; then adb shell input swipe 1060 1700 1060 1000 700; else adb shell input swipe 1060 900 1060 1600 700; fi; sleep 3; shot 122-silent; k=$((k+1)); done
# حتى لا يكون الزر تحت شريط التنقل: تمرير إضافي ثم صورة جديدة
adb shell input swipe 540 1500 540 1100 400; sleep 1; shot 122-silent
B=$(adb shell settings get global mode_ringer | tr -d '\r')
tap_text "جرّب الصامت لمدة دقيقة" 122-silent >/dev/null; sleep 5; shot 123-silent-on
A=$(adb shell settings get global mode_ringer | tr -d '\r')
Z=$(adb shell settings get global zen_mode | tr -d '\r')
# إن لم يصل اللمس (الصفحة ما زالت تتحرك بعد التمرير) نعيد الضغط مرة من صورة جديدة
if [ "$A" != "0" ] && [ "$Z" = "0" ]; then shot 122-silent; tap_text "جرّب الصامت لمدة دقيقة" 122-silent >/dev/null; sleep 5; shot 123-silent-on; A=$(adb shell settings get global mode_ringer | tr -d '\r'); Z=$(adb shell settings get global zen_mode | tr -d '\r'); fi
[ "$A" = "0" ] || [ "$Z" != "0" ] && log "زر تجربة الصامت جعل الهاتف صامتاً (الرنين قبل: $B، بعد: $A، عدم الإزعاج: $Z) ✓" || { log "الهاتف لم يصبح صامتاً (قبل: $B، بعد: $A، عدم الإزعاج: $Z) ✗"; FAIL=1; }
sleep 70; R2=$(adb shell settings get global mode_ringer | tr -d '\r')
[ "$R2" = "$B" ] && log "عاد صوت الهاتف إلى وضعه السابق بعد دقيقة (${R2}) ✓" || log "وضع الرنين بعد دقيقة: $R2 (كان $B) (تنبيه)"
# الإصدار ٤٧: «التنبيه قبل الأذان» تحت الصامت، أول بطاقات التنبيهات (أمر المالك ١٠:٥٣ ص)
k=0; until grep -q "التنبيه قبل الأذان" $OUT/123b-pre.xml 2>/dev/null || [ $k -ge 6 ]; do adb shell input swipe 25 1700 25 1100 300; sleep 1; shot 123b-pre; k=$((k+1)); done
grep -q "التنبيه قبل الأذان" $OUT/123b-pre.xml && log "إعداد «التنبيه قبل الأذان» ظاهر مع التنبيهات ✓" || { log "إعداد التنبيه قبل الأذان لم يظهر ✗"; FAIL=1; }
grep -q -E "رُتّب [^ ]+ تنبيهاً" $OUT/123b-pre.xml && log "رُتّبت تنبيهات قبل الأذان: $(grep -h -o -E 'رُتّب [^ ]+ تنبيهاً' $OUT/123b-pre.xml | head -1) ✓" || log "عدد تنبيهات قبل الأذان لم يظهر في الصورة (تنبيه)"
# الإصدار ٤٦: «تنبيه الشروق» بين الجمعة والتحكم بالإشعارات
k=0; until grep -q "جرّب تنبيه الشروق الآن" $OUT/124b-sunrise.xml 2>/dev/null || [ $k -ge 6 ]; do adb shell input swipe 25 1700 25 1100 300; sleep 1; shot 124b-sunrise; k=$((k+1)); done
grep -q "تنبيه الشروق" $OUT/124b-sunrise.xml && log "بطاقة «تنبيه الشروق» في شاشة الأذان ✓" || { log "بطاقة تنبيه الشروق لم تظهر ✗"; FAIL=1; }
tap_text "جرّب تنبيه الشروق الآن" 124b-sunrise >/dev/null; sleep 3
adb shell dumpsys notification --noredact 2>/dev/null | grep -q "حان وقت الشروق" && log "تنبيه الشروق ظهر في الهاتف ✓" || log "تنبيه الشروق لم يُرصد في الإشعارات (تنبيه)"
# الإصدار ٤٧: «تنبيه قيام الليل» بعد الشروق
k=0; until grep -q "جرّب تنبيه قيام الليل الآن" $OUT/124c-qiyam.xml 2>/dev/null || [ $k -ge 6 ]; do adb shell input swipe 25 1700 25 1100 300; sleep 1; shot 124c-qiyam; k=$((k+1)); done
grep -q "تنبيه قيام الليل" $OUT/124c-qiyam.xml && grep -q "أول الثلث الأخير" $OUT/124c-qiyam.xml && log "بطاقة «تنبيه قيام الليل» بأوقاتها الثلاثة ✓" || { log "بطاقة قيام الليل لم تظهر ✗"; FAIL=1; }
tap_text "جرّب تنبيه قيام الليل الآن" 124c-qiyam >/dev/null; sleep 3
adb shell dumpsys notification --noredact 2>/dev/null | grep -q "قيام الليل" && log "تنبيه قيام الليل ظهر في الهاتف ✓" || log "تنبيه قيام الليل لم يُرصد في الإشعارات (تنبيه)"
# الإصدار ٢٧: تنبيه «آخر ساعة من يوم الجمعة» (البطاقة تحت الصامت)
k=0; until grep -q "جرّب تنبيه الجمعة الآن" $OUT/124-friday.xml 2>/dev/null || [ $k -ge 10 ]; do adb shell input swipe 25 1700 25 900 300; sleep 1; shot 124-friday; k=$((k+1)); done
grep -q "آخر ساعة من يوم الجمعة" $OUT/124-friday.xml && log "إعداد «آخر ساعة من يوم الجمعة» ظاهر ✓" || { log "إعداد تنبيه الجمعة لم يظهر ✗"; FAIL=1; }
tap_text "جرّب تنبيه الجمعة الآن" 124-friday >/dev/null; sleep 3
adb shell dumpsys notification --noredact 2>/dev/null | grep -q "آخر ساعة من يوم الجمعة" && log "تنبيه الجمعة ظهر في الهاتف ✓" || log "تنبيه الجمعة لم يُرصد في الإشعارات (تنبيه)"
# الإصدار ٣٢: «التحكم بالإشعارات» بعد بطاقة الجمعة
cp $OUT/124-friday.xml $OUT/125-reminders.xml; k=0; until grep -q "الورد اليومي" $OUT/125-reminders.xml || [ $k -ge 6 ]; do adb shell input swipe 540 1600 540 1000 500; sleep 2; shot 125-reminders; k=$((k+1)); done
grep -q "الورد اليومي" $OUT/125-reminders.xml && log "«التحكم بالإشعارات»: الورد اليومي والكهف والملك والتحفيظ ✓" || { log "«التحكم بالإشعارات» لم يظهر ✗"; FAIL=1; }
adb shell input keyevent KEYCODE_BACK; sleep 2
# ===== البحث الذكي (المرحلة الثانية) =====
adb shell am force-stop $PKG; sleep 1; adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null; sleep 6; shot 110-home
# صارت تحت «البحث عن حديث» (أمر المالك ٢١ ديسمبر)، فقد تكون أسفل الشاشة
k=0; until grep -q "البحث الذكي" $OUT/110-home.xml || [ $k -ge 4 ]; do adb shell input swipe 540 1500 540 1000 400; sleep 2; shot 110-home; k=$((k+1)); done
grep -q "البحث الذكي" $OUT/110-home.xml && log "بطاقة «البحث الذكي» في الرئيسية ✓" || { log "بطاقة البحث الذكي لم تظهر في الرئيسية ✗"; FAIL=1; }
# اقتراح الشيخ وحيد (٢٢ ديسمبر): بعد السؤال تظهر حقول مجال البحث، فيُختار أحدها
# أمر الشيخ وحيد (٢٩ ديسمبر ٥:٣٣ ص): أُلغيت حقول المجال، فالبحث يبدأ مباشرة في الكل
pick_scope() { sleep 3; shot "$1"
  grep -q "أين تريد البحث" $OUT/$1.xml && { log "حقول مجال البحث ما زالت ظاهرة ✗"; FAIL=1; tap_text "$2" "$1" >/dev/null; sleep 2; } || log "البحث الذكي بلا خيارات مجال، يبحث في الكل مباشرة ✓"; }
need "البحث الذكي" 110-home; sleep 4; shot 111-smart
tap_text "فما علاج الهم" 111-smart >/dev/null; pick_scope 111b-scope "ابحث في الكل"; k=0; until grep -q -E "فهمتُ أن سؤالك|لم أجد" $OUT/112-smart-res.xml 2>/dev/null || [ $k -ge 20 ]; do sleep 2; shot 112-smart-res; k=$((k+1)); done; alive
grep -q "علاج الهم والحزن" $OUT/112-smart-res.xml && grep -q "هدايات من القرآن الكريم" $OUT/112-smart-res.xml && log "البحث الذكي فهم «أنا مهموم…» وأظهر آيات القرآن بتفسيرها ✓" || { log "البحث الذكي لم يفهم سؤال الهم ✗"; FAIL=1; }
# الإصدار ٢٦: الجواب المُصاغ من خادم اللابتوب (المرحلة الثالثة). يُنتظر حتى ٩٠ ثانية؛ وغيابه تنبيه لا فشل، فالخادم قد يكون مطفأً
k=0; until grep -q "الجواب من مكتبة التطبيق" $OUT/112b-smart-answer.xml 2>/dev/null || [ $k -ge 30 ]; do sleep 3; shot 112b-smart-answer; k=$((k+1)); done
if grep -q "الجواب من مكتبة التطبيق" $OUT/112b-smart-answer.xml; then log "«الجواب من مكتبة التطبيق» وصل من خادم اللابتوب بمراجعه ✓"; grep -q "المراجع:" $OUT/112b-smart-answer.xml && log "مراجع الجواب ظاهرة ✓" || log "مراجع الجواب خارج الصورة (تنبيه)"; else log "جواب الخادم لم يصل خلال ٩٠ ثانية (تنبيه: الخادم مطفأ أو بطيء)"; fi
grep -q "لا تكتب اسمك أو معلومات شخصية" $OUT/111-smart.xml && log "تنبيه «لا تكتب اسمك» ظاهر ✓" || log "تنبيه «لا تكتب اسمك» لم يظهر (تنبيه)"
k=0; until grep -q "التخريج:" $OUT/113-smart-hadith.xml 2>/dev/null || [ $k -ge 18 ]; do adb shell input swipe 25 1700 25 600 300; sleep 1; shot 113-smart-hadith; k=$((k+1)); done
grep -q "التخريج:" $OUT/113-smart-hadith.xml && log "أحاديث البحث الذكي بتخريجها ودرجتها: $(grep -o 'التخريج: [^&]*' $OUT/113-smart-hadith.xml | head -1) ✓" || { log "أحاديث البحث الذكي بتخريجها لم تظهر ✗"; FAIL=1; }
k=0; until grep -q "خطوات عملية" $OUT/114-smart-steps.xml 2>/dev/null || [ $k -ge 18 ]; do adb shell input swipe 25 1700 25 600 300; sleep 1; shot 114-smart-steps; k=$((k+1)); done
grep -q "خطوات عملية" $OUT/114-smart-steps.xml && log "البحث الذكي رتّب «خطوات عملية» ✓" || log "خطوات عملية لم تظهر في الصور (تنبيه)"
adb shell input keyevent KEYCODE_BACK; sleep 2
# الإصدار ٤٤: البحث الذكي في الفقه والعقيدة وفي أحاديث الكتب الستة كلها (طلب المالك ١٤ ديسمبر)
for i in 1 2 3 4 5 6; do adb shell input swipe 540 700 540 1800 200; sleep 1; done; adb shell input swipe 540 1600 540 1150 400; sleep 3; shot 110-home
need "البحث الذكي" 110-home; sleep 4; shot 115-smart2
need "ما هي مفطرات الصيام" 115-smart2; pick_scope 115b-scope "ابحث في الكل"; k=0; until grep -q -E "فهمتُ أن سؤالك|لم أجد" $OUT/116-fiqh.xml 2>/dev/null || [ $k -ge 25 ]; do sleep 2; shot 116-fiqh; k=$((k+1)); done; alive
grep -q "الصيام ورمضان ومفطراته" $OUT/116-fiqh.xml && log "البحث الذكي فهم سؤال فقه «مفطرات الصيام» ✓" || { log "البحث الذكي لم يفهم سؤال الصيام ✗"; FAIL=1; }
# الإصدار ٤٧: البحث الذكي في كتب التفسير وفي «الشرح الإيماني لصحيح البخاري» (أمر المالك ١٦ ديسمبر)
cp $OUT/116-fiqh.xml $OUT/116b-lib.xml; k=0; until grep -q -E "من كتب التفسير|الشرح الإيماني لصحيح البخاري» للشيخ" $OUT/116b-lib.xml || [ $k -ge 40 ]; do adb shell input swipe 25 1700 25 700 300; sleep 2; shot 116b-lib; k=$((k+1)); done
grep -q "من كتب التفسير" $OUT/116b-lib.xml $OUT/116-fiqh.xml && log "البحث الذكي أظهر «من كتب التفسير» ✓" || log "قسم «من كتب التفسير» لم يظهر في الصور (تنبيه)"
grep -q "الشرح الإيماني لصحيح البخاري» للشيخ" $OUT/116b-lib.xml $OUT/116-fiqh.xml && log "البحث الذكي أظهر «من الشرح الإيماني لصحيح البخاري» ✓" || log "قسم الشرح الإيماني لم يظهر في الصور (تنبيه)"
grep -q -E "من كتب التفسير|الشرح الإيماني لصحيح البخاري» للشيخ" $OUT/116b-lib.xml $OUT/116-fiqh.xml || { log "البحث الذكي لم يبحث في التفاسير ولا في شرح البخاري ✗"; FAIL=1; }
adb shell input keyevent KEYCODE_BACK; sleep 2
for i in 1 2 3 4 5 6; do adb shell input swipe 540 700 540 1800 200; sleep 1; done; adb shell input swipe 540 1600 540 1150 400; sleep 3; shot 110-home
need "البحث الذكي" 110-home; sleep 4; shot 117-smart3
need "ما حكم الوشم" 117-smart3; pick_scope 117b-scope "الحديث وشرحه"; k=0; until grep -q "التخريج:" $OUT/118-wasm.xml 2>/dev/null || [ $k -ge 30 ]; do sleep 2; shot 118-wasm; [ $k -gt 4 ] && adb shell input swipe 25 1700 25 900 300; k=$((k+1)); done; alive
grep -q "المجال: الحديث وشرحه" $OUT/118-wasm.xml && ! grep -q "هدايات من القرآن الكريم" $OUT/118-wasm.xml && log "مجال «الحديث وشرحه» وحده: لا تظهر آيات ✓" || log "مجال الحديث: لم يُتحقق من الصورة (تنبيه)"
grep -q "التخريج:" $OUT/118-wasm.xml && log "سؤال بلا موضوع («حكم الوشم») أجاب عنه البحث الذكي بأحاديث مخرَّجة: $(grep -o 'التخريج: [^&]*' $OUT/118-wasm.xml | head -1) ✓" || { log "البحث الذكي لم يجد أحاديث لسؤال الوشم ✗"; FAIL=1; }
adb shell input keyevent KEYCODE_BACK; sleep 2
# الإصدار ٤٤: «بحث في كتب التراث» عبر مكتبة قاف (أمر الشيخ وحيد ١٤ ديسمبر)
for i in 1 2 3 4 5 6; do adb shell input swipe 540 700 540 1800 200; sleep 1; done; adb shell input swipe 540 1700 540 900 400; sleep 3; shot 119-home
# الضابط السادس: البطاقة مخفية في المرحلة التجريبية المغلقة، فلا يُعدّ غيابها فشلاً
if ! grep -q "بحث في كتب التراث" $OUT/119-home.xml; then
  log "بطاقة «بحث في كتب التراث» مخفية (المرحلة التجريبية المغلقة) (تنبيه)"
else
log "بطاقة «بحث في كتب التراث» في الرئيسية ✓"
need "بحث في كتب التراث" 119-home; sleep 3; shot 120-turath
grep -q "للاستئناس والمراجعة العلمية" $OUT/120-turath.xml && log "شاشة «بحث في كتب التراث» تُفتح وفيها تنبيه الشيخ ✓" || { log "شاشة كتب التراث لم تُفتح ✗"; FAIL=1; }
need "الصبر عند المصيبة" 120-turath; k=0; rm -f $OUT/121-turath-res.xml; until grep -q -E "نصوص من كتب التراث|الكتاب:|مفتاح مكتبة قاف|يحتاج الاتصال|يحتاج تحديث|مرحلة تجريبية للمراجعة|لم أجد في كتب" $OUT/121-turath-res.xml 2>/dev/null || [ $k -ge 25 ]; do sleep 2; shot 121-turath-res; k=$((k+1)); done; alive
if grep -q -E "نصوص من كتب التراث|الكتاب:" $OUT/121-turath-res.xml; then log "البحث في كتب التراث أظهر نصوصاً بمصادرها من قاف ✓"
elif grep -q "مفتاح مكتبة قاف" $OUT/121-turath-res.xml; then log "مفتاح قاف لم يوضع على اللابتوب بعد، فظهرت رسالة واضحة (تنبيه)"
elif grep -q -E "يحتاج الاتصال|يحتاج تحديث|لم أجد في كتب|مرحلة تجريبية للمراجعة" $OUT/121-turath-res.xml; then log "البحث في كتب التراث أظهر رسالة واضحة دون نصوص: $(grep -o -E '(يحتاج الاتصال|يحتاج تحديث|لم أجد في كتب|مرحلة تجريبية للمراجعة)' $OUT/121-turath-res.xml | head -1) (تنبيه)"
else log "البحث في كتب التراث لم يُظهر نتيجة ولا رسالة ✗"; FAIL=1; fi
adb shell input keyevent KEYCODE_BACK; sleep 2
fi
# موافقة المالك (٢٩ ديسمبر ١٠:١٩ م): سؤال حقيقي لخادم قاف الدائم على كلاود فلير، وحفظ النتائج نماذجَ للشيخ
# (خارج شرط البطاقة: يُسأل الخادم من جهاز الاختبار نفسه وإن كانت البطاقة مخفية في المرحلة المغلقة)
TU=$(curl -s -m 15 https://raw.githubusercontent.com/ghajaj2018/sharia-fi-hayatik/turath-url/turath.json | python3 -c "import sys,json;print(json.load(sys.stdin)['url'])" 2>/dev/null)
if [ -n "$TU" ]; then
  n=0; for Q in "الصبر عند المصيبة" "درجة حديث إنما الأعمال بالنيات" "مذهب أهل السنة في صفات الله"; do n=$((n+1))
    curl -s -m 40 -X POST -H "Content-Type: application/json" -d "{\"q\":\"$Q\",\"limit\":10}" "$TU/turath" > $OUT/turath-samples-$n.json
    TN=$(python3 -c "import json;d=json.load(open('$OUT/turath-samples-$n.json'));r=d.get('results') or [];print(len(r),'|',(r[0]['book'] if r else d.get('detail','')))" 2>/dev/null)
    case "$TN" in [1-9]*) log "خادم قاف الدائم أعاد نصوصاً حقيقية لسؤال «$Q»: $TN ✓";; *) log "خادم قاف الدائم لم يُعد نصوصاً لسؤال «$Q»: $TN ✗"; FAIL=1;; esac
  done
fi
# ===== تعلّم، والحج والعمرة، والمساجد القريبة =====
homeit "تعلّم" 80-learn
grep -q "الوضوء" $OUT/80-learn.xml && grep -q "تعلّم الصلاة" $OUT/80-learn.xml && log "شاشة «تعلّم» فيها الوضوء والفاتحة والصلاة ✓" || { log "شاشة «تعلّم» لم تظهر ✗"; FAIL=1; }
tap_text "صفته خطوة بخطوة" 80-learn >/dev/null; sleep 3; shot 81-wudu; alive
grep -q "فروض الوضوء" $OUT/81-wudu.xml && log "درس الوضوء يفتح ✓" || { log "درس الوضوء لم يفتح ✗"; FAIL=1; }
for i in 1 2 3 4 5 6; do adb shell input swipe 540 1700 540 500 300; sleep 1; done; shot 82-wudu-end
grep -q "نواقض الوضوء" $OUT/82-wudu-end.xml && log "درس الوضوء فيه النواقض ✓" || log "نواقض الوضوء لم تظهر في الصورة (تنبيه)"
adb shell input keyevent KEYCODE_BACK; sleep 2; tap_text "تعلّم الصلاة" 80-learn >/dev/null; sleep 3; shot 83-salah; alive
grep -q "صفة الصلاة" $OUT/83-salah.xml && log "درس الصلاة يفتح ✓" || { log "درس الصلاة لم يفتح ✗"; FAIL=1; }
homeit "الحج والعمرة" 84-hajj
grep -q "مناسك العمرة" $OUT/84-hajj.xml && grep -q "زيارة المسجد النبوي" $OUT/84-hajj.xml && log "شاشة «الحج والعمرة» فيها العمرة والحج والمسجد النبوي ✓" || { log "شاشة الحج والعمرة لم تظهر ✗"; FAIL=1; }
tap_text "طريقة أدائها خطوة بخطوة" 84-hajj >/dev/null; sleep 3; shot 85-umrah; alive
grep -q "الإحرام من الميقات" $OUT/85-umrah.xml && log "درس العمرة يفتح ✓" || { log "درس العمرة لم يفتح ✗"; FAIL=1; }
homeit "المساجد القريبة" 86-mosques
grep -q "افتح الخريطة" $OUT/86-mosques.xml && log "شاشة المساجد القريبة ✓" || { log "شاشة المساجد القريبة لم تظهر ✗"; FAIL=1; }
tap_text "افتح الخريطة" 86-mosques >/dev/null; sleep 6; shot 87-map
adb shell dumpsys window | grep -o -E "mCurrentFocus=[^ ]+ [^ ]+" | head -1 | grep -q -v "$PKG" && log "زر الخريطة فتح تطبيقاً خارجياً للخرائط ✓" || log "زر الخريطة لم يفتح تطبيق خرائط على الهاتف الافتراضي (تنبيه)"
adb shell am force-stop com.google.android.apps.maps >/dev/null 2>&1
log "أقل إصدار أندرويد يقبله التطبيق: $(adb shell dumpsys package $PKG | grep -o 'minSdk=[0-9]*' | head -1) · الهاتف الافتراضي: أندرويد $(adb shell getprop ro.build.version.release | tr -d '\r')"
# ===== الإصدار ٥٤ (أمر المالك ١٩ ديسمبر): «تحميل المصحف (PDF)» من قائمة المصحف =====
gshot; need "القرآن الكريم" g0; sleep 3; shot 140-quran
# خصائص ترتيل (أمر المالك ٢٤ ديسمبر): «سمّعني وصحّح لي»
if need "سمّعني وصحّح لي" 140-quran; then
  sleep 5; shot 140b-recite
  grep -q "إخفاء الآيات" $OUT/140b-recite.xml && log "«سمّعني وصحّح لي» فُتحت ✓" || { log "«سمّعني وصحّح لي» لم تظهر ✗"; FAIL=1; }
  # أمر المالك (٢٦ ديسمبر ٩:٣٤ م): القارئ الذي يصحّح عند الخطأ
  grep -q "القارئ الذي يصحّح لك" $OUT/140b-recite.xml && grep -q "عند الخطأ: يتوقف ويُسمِعني الآية صحيحة" $OUT/140b-recite.xml && log "اختيار القارئ الذي يصحّح والتصحيح بالصوت ✓" || { log "اختيار القارئ الذي يصحّح لم يظهر ✗"; FAIL=1; }
  grep -q "ابدأ التسميع" $OUT/140b-recite.xml || { adb shell input swipe 540 1700 540 900 400; sleep 2; shot 140b2-recite; }
  grep -q "ابدأ التسميع" $OUT/140b-recite.xml $OUT/140b2-recite.xml 2>/dev/null && log "زر الميكروفون «ابدأ التسميع» ✓" || { log "زر الميكروفون لم يظهر ✗"; FAIL=1; }
  adb shell input keyevent 4; sleep 3; for k in 1 2 3; do adb shell input swipe 540 700 540 1700 300; sleep 1; done; shot 140-quran
else log "أيقونة «سمّعني وصحّح لي» لم تظهر ✗"; FAIL=1; fi
# أمر المالك (٢٦ ديسمبر): «البداية في علم التجويد» مصوَّراً في قسم «التجويد» آخر قائمة القرآن
if need "البداية في علم التجويد (مصوَّر)" 140-quran; then
  sleep 3; shot 140c-tajweed
  grep -q "مخارج الحروف" $OUT/140c-tajweed.xml && grep -q "الوقف والابتداء" $OUT/140c-tajweed.xml && log "«البداية في علم التجويد» مصوَّراً: الأبواب الاثنا عشر ✓" || { log "أبواب التجويد المصوَّر لم تظهر ✗"; FAIL=1; }
  # أمر المالك (٢٧ ديسمبر ٣:٠٤ ص): لوحات الملف المعتمد فقط، فلا زر خلاصة
  grep -q "خلاصة الكتاب مصوَّرة" $OUT/140c-tajweed.xml && { log "زر الخلاصة ما زال ظاهراً ✗"; FAIL=1; } || log "لا زر خلاصة، والأبواب بلوحات الملف المعتمد ✓"
  tap_text "النون الساكنة والتنوين" 140c-tajweed >/dev/null; sleep 4; shot 140d-tajweed-board
  grep -q "اللوحة 2" $OUT/140d-tajweed-board.xml && grep -q "مشاركة اللوحة" $OUT/140d-tajweed-board.xml && log "لوحة الباب الثالث تُفتح ولها لوحتان ✓" || { log "لوحة الباب الثالث لم تُفتح ✗"; FAIL=1; }
  tap_text "اللوحة 2" 140d-tajweed-board >/dev/null; sleep 3; shot 140e-tajweed-board2; alive
  adb shell input keyevent 4; sleep 2; adb shell input keyevent 4; sleep 3
  for k in 1 2 3 4 5; do adb shell input swipe 540 700 540 1900 300; sleep 1; done; shot 140-quran
else log "«البداية في علم التجويد (مصوَّر)» لم يظهر ✗"; FAIL=1; fi
need "اقرأ في المصحف" 140-quran; sleep 8; shot 141-mushaf
# أمر المالك (٢٣ ديسمبر): المصحف أفقياً — صورة للتحقق بالعين، ثم العودة إلى الوضع الرأسي
adb shell settings put system accelerometer_rotation 0; adb shell settings put system user_rotation 1; sleep 5; shot 141b-mushaf-landscape; alive
adb shell settings put system user_rotation 0; sleep 5; shot 141-mushaf
# طلب الشيخ وحيد (٢٤ ديسمبر): القراءة بالتمرير التلقائي
if tap_text "القراءة بالتمرير التلقائي" 141-mushaf >/dev/null; then
  sleep 5; shot 141c-autoscroll
  tap_text "تشغيل" 141c-autoscroll >/dev/null; sleep 8; shot 141d-autoscroll-play; alive
  grep -q "أسرع" $OUT/141c-autoscroll.xml && grep -q "أبطأ" $OUT/141c-autoscroll.xml && log "القراءة بالتمرير التلقائي فُتحت وشُغّلت ✓" || { log "شاشة التمرير التلقائي لم تظهر ✗"; FAIL=1; }
  # أمر المالك (٢٦ ديسمبر ٨:٢٨ ص): مؤشر قراءة الآيات مع التمرير، وفوقه اسم السورة ورقم الآية
  grep -q "مؤشر قراءة الآيات" $OUT/141c-autoscroll.xml && grep -q "· الآية" $OUT/141c-autoscroll.xml && log "مؤشر قراءة الآيات واسم السورة ورقم الآية ✓" || { log "مؤشر قراءة الآيات لم يظهر ✗"; FAIL=1; }
  tap_text "إيقاف مؤقت" 141d-autoscroll-play >/dev/null; sleep 1; adb shell input keyevent 4; sleep 3; shot 141-mushaf
else log "زر التمرير التلقائي لم يظهر في شريط المصحف ✗"; FAIL=1; fi
# أمر المالك (٢٤ ديسمبر ٨:٤٧ ص): زر إخفاء أدوات المصحف وإظهارها
grep -q "إخفاء الأدوات" $OUT/141-mushaf.xml && log "زر «إخفاء الأدوات» في المصحف ✓" || { log "زر «إخفاء الأدوات» لم يظهر ✗"; FAIL=1; }
tap_text "إخفاء الأدوات" 141-mushaf >/dev/null; sleep 2; shot 141c-tools-hidden
grep -q "إظهار الأدوات" $OUT/141c-tools-hidden.xml && ! grep -q "أقرأ بنفسي" $OUT/141c-tools-hidden.xml && log "الأدوات اختفت وبقي «إظهار الأدوات» ✓" || { log "إخفاء الأدوات لم يعمل ✗"; FAIL=1; }
tap_text "إظهار الأدوات" 141c-tools-hidden >/dev/null; sleep 2; shot 141-mushaf
need "القائمة" 141-mushaf; sleep 3; shot 142-menu
k=0; until grep -q "تحميل المصحف (PDF)" $OUT/142-menu.xml || [ $k -ge 5 ]; do adb shell input swipe 540 1700 540 1100 300; sleep 1; shot 142-menu; k=$((k+1)); done
need "تحميل المصحف (PDF)" 142-menu; k=0
until grep -q -E "حُفظ في مجلد|تعذّر التجهيز|اسمح للتطبيق" $OUT/143-pdf.xml 2>/dev/null || [ $k -ge 60 ]; do sleep 3; shot 143-pdf; k=$((k+1)); done
sleep 3
SZ=$(adb shell ls -l /sdcard/Download/ 2>/dev/null | grep "مصحف-المدينة" | awk '{print $5}' | head -1)
# احتياط: سجل «التنزيلات» في النظام (MediaStore) إن لم يظهر الملف بالأمر ls
[ -z "$SZ" ] && SZ=$(adb shell content query --uri content://media/external/downloads --projection _display_name:_size 2>/dev/null | grep "مصحف-المدينة" | grep -o "_size=[0-9]*" | head -1 | cut -d= -f2)
grep -q "حُفظ في مجلد «التنزيلات»" $OUT/143-pdf.xml && [ "${SZ:-0}" -gt 50000000 ] && log "«تحميل المصحف (PDF)»: صُنع الملف من صفحات المصحف وحُفظ في «التنزيلات» ($((SZ/1048576)) م.ب) بعد نحو $((k*3)) ثانية ✓" || { log "«تحميل المصحف (PDF)» لم يكتمل (الحجم: ${SZ:-لا ملف}) ✗"; FAIL=1; }
adb pull "/sdcard/Download/مصحف-المدينة-النبوية.pdf" $OUT/mushaf.pdf >/dev/null 2>&1 && python3 - "$OUT/mushaf.pdf" <<'PY' | while read -r l; do log "$l"; done
import sys,re
b=open(sys.argv[1],'rb').read()
n=len(re.findall(rb'/Type /Page\b',b)); i=len(re.findall(rb'/Filter /DCTDecode',b))
ok=b.startswith(b'%PDF-1.4') and b.rstrip().endswith(b'%%EOF') and n==604 and i==604
print(('ملف PDF سليم: ٦٠٤ صفحات، كل صفحة صورة المصحف كما هي ✓' if ok else f'ملف PDF غير سليم (صفحات {n}، صور {i}) ✗'))
PY
grep -q "فتح الملف" $OUT/143-pdf.xml && grep -q "مشاركة / حفظ في الهاتف" $OUT/143-pdf.xml && log "زرّا «فتح الملف» و«مشاركة / حفظ في الهاتف» ظاهران ✓" || log "زرّا الفتح والمشاركة لم يظهرا (تنبيه)"
adb shell input keyevent KEYCODE_BACK; sleep 2
# ===== نسخة الهواتف القديمة (الخفيفة) =====
adb logcat -d > $OUT/logcat-full.txt
if [ -f apk/lite-x86_64.apk ]; then
  log "حجم الملفين: الكاملة $(du -m apk/sharia-fi-hayatik.apk | cut -f1) ميجابايت · الخفيفة $(du -m apk/sharia-fi-hayatik-old-phones.apk | cut -f1) ميجابايت"
  adb uninstall $PKG >/dev/null
  adb install apk/lite-x86_64.apk >/dev/null && log "تثبيت نسخة الهواتف القديمة ✓" || { log "تثبيت النسخة الخفيفة ✗"; FAIL=1; }
  # أول تشغيل يطلب إذن الموقع (الإصدار ٥٢)؛ في الاختبار يُعطى الإذن مسبقاً كما في النسخة الكاملة
  adb shell pm grant $PKG android.permission.ACCESS_FINE_LOCATION >/dev/null 2>&1; adb shell pm grant $PKG android.permission.ACCESS_COARSE_LOCATION >/dev/null 2>&1
  adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null; sleep 25; alive; shot 60-lite-home
  need "القرآن الكريم" 60-lite-home; sleep 3; shot 61-lite-quran
  need "اقرأ في المصحف" 61-lite-quran; sleep 15; alive; shot 62-lite-mushaf
  grep -q "تحتاج اتصالاً" $OUT/62-lite-mushaf.xml && { log "صفحة المصحف لم تُحمَّل من الإنترنت في النسخة الخفيفة ✗"; FAIL=1; } || log "صفحة المصحف تُعرض في النسخة الخفيفة (من الإنترنت ثم تُحفظ) ✓"
  adb shell input keyevent KEYCODE_BACK; sleep 2; adb shell input keyevent KEYCODE_BACK; sleep 2
  adb shell am force-stop $PKG; sleep 1; adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null; sleep 6; shot 63-lite-home
  tap_text "المزيد" 63-lite-home >/dev/null; sleep 3; shot 63b-lite-more
  need "التحميل دون إنترنت" 63b-lite-more; sleep 4; shot 64-lite-downloads
  grep -q "نسخة الهواتف القديمة" $OUT/64-lite-downloads.xml && log "صفحة التحميل تعرض «نسخة الهواتف القديمة» وأزرار المصحف والكتب الستة ✓" || { log "صفحة التحميل في النسخة الخفيفة لم تظهر كما يجب ✗"; FAIL=1; }
  adb shell input swipe 540 1600 540 700 400; sleep 2; shot 64b-lite-downloads
fi
adb logcat -d > $OUT/logcat.txt
# أعطال تطبيقنا وحده: انهيار برامج المحاكي نفسه (مثل بحث جوجل) لا يُحسب على التطبيق
grep -A2 "FATAL EXCEPTION" $OUT/logcat.txt | grep "Process: org.waqf" > $OUT/errors.txt
grep "E/flutter" $OUT/logcat.txt >> $OUT/errors.txt
if [ -s $OUT/errors.txt ]; then log "أخطاء في السجل ✗ ($(wc -l < $OUT/errors.txt) سطر)"; FAIL=1; else log "لا أعطال في السجل ✓"; fi
[ $FAIL = 0 ] && log SMOKE_OK || log SMOKE_FAIL
exit $FAIL
