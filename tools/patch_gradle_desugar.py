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
