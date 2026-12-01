import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/logic/updater.dart';

void main() {
  test('رقم الإصدار من الوسم', () {
    expect(buildOfTag('v1.0.17'), 17);
    expect(buildOfTag('v1.0.5'), 5);
    expect(buildOfTag('بلا رقم'), null);
  });
  test('رقم الإصدار للمستخدم من الوسم الجديد', () {
    expect(releaseOfTag('v5.40'), 5);
    expect(buildOfTag('v5.40'), 40);
    expect(releaseOfTag('v1.0.39'), null);
    expect(releaseLabel(5, 40, true), 'الإصدار 5');
    expect(releaseLabel(null, 39, true), 'رقم 39');
  });
  test('ملف الهواتف الحديثة والقديمة', () {
    expect(apkNameFor('3.6.0 (stable) on "android_arm64"'), 'sharia-fi-hayatik.apk');
    expect(apkNameFor('3.6.0 (stable) on "android_arm"'), 'sharia-fi-hayatik-old-phones.apk');
    expect(apkNameFor('3.6.0 (stable) on "android_x64"'), 'sharia-fi-hayatik.apk');
  });
}
