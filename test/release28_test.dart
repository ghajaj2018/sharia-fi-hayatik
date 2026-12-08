import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/logic/updater.dart';

/// الإصدار ٢٨ — أمر المالك (٦ ديسمبر): «عندما أريد تحديث التطبيق يثبّت لي آخر نسخة محدّثة برقم إصدارها».
void main() {
  test('رقم الإصدار بالأرقام العربية من الوسم', () {
    expect(releaseLabel(releaseOfTag('v28.95'), buildOfTag('v28.95'), true), 'الإصدار ٢٨');
  });

  test('التنزيل داخل التطبيق من ملف الوسم نفسه، ثم نافذة التثبيت', () {
    final u = File('lib/logic/updater.dart').readAsStringSync();
    expect(u.contains('releases/download/\$tag/\$apk'), isTrue);
    expect(u.contains('NativeBridge.installApk'), isTrue);
    expect(u.contains('NativeBridge.canInstall'), isTrue);
    final k = File('android_extra/kotlin/ApkInstaller.kt').readAsStringSync();
    expect(k.contains('PackageInstaller') && k.contains('STATUS_PENDING_USER_ACTION'), isTrue);
    final w = File('.github/workflows/build.yml').readAsStringSync();
    expect(w.contains('REQUEST_INSTALL_PACKAGES') && w.contains('InstallStatusReceiver'), isTrue);
    expect(File('lib/screens/settings.dart').readAsStringSync().contains('Updater.installLatest'), isTrue);
  });
}
