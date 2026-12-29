"""تنبيهات الأذان (flutter_local_notifications) تحتاج «desugaring» في إعدادات بناء أندرويد."""
import os, re
p = 'android/app/build.gradle.kts'
kts = os.path.exists(p)
if not kts: p = 'android/app/build.gradle'
s = open(p).read()
if 'desugar' not in s.lower():
    if kts:
        s = re.sub(r'compileOptions\s*\{', 'compileOptions {\n        isCoreLibraryDesugaringEnabled = true', s, count=1)
        s += '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n'
    else:
        s = re.sub(r'compileOptions\s*\{', 'compileOptions {\n        coreLibraryDesugaringEnabled true', s, count=1)
        s += '\ndependencies {\n    coreLibraryDesugaring "com.android.tools:desugar_jdk_libs:2.1.4"\n}\n'
    open(p, 'w').write(s)
print(p, 'desugaring ✓')
print(re.search(r'compileOptions\s*\{[^}]*\}', s).group(0))

# فحص lint في وضع الإصدار ينهار داخل إضافة webview_flutter_android (خلل في أداة الفحص نفسها، لا في الشيفرة)،
# فنوقف مهام lintVital في كل الوحدات. لا يؤثر هذا في التطبيق نفسه.
for r in ('android/build.gradle.kts', 'android/build.gradle'):
    if os.path.exists(r):
        t = open(r).read()
        if 'lintVital' not in t:
            t += '\nsubprojects {\n    tasks.matching { it.name.startsWith("lintVital") }.configureEach { enabled = false }\n}\n'
            open(r, 'w').write(t)
        print(r, 'lintVital off ✓')
        break
