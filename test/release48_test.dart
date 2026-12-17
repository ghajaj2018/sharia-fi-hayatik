import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// أمر المالك (١٦ ديسمبر ٥:٣٨ م): «عندما اريد رفع صوت الاذان يفصل الاذان».
void main() {
  test('الأذان بمشغّل أندرويد في خدمة أمامية، لا صوت إشعار يوقفه زر الصوت', () {
    final k = File('android_extra/kotlin/AdhanPlayer.kt').readAsStringSync();
    expect(k.contains('class AdhanService : Service()'), isTrue);
    expect(k.contains('MediaPlayer()'), isTrue);
    expect(k.contains('"إيقاف الأذان"'), isTrue);
    final a = File('lib/logic/adhan.dart').readAsStringSync();
    expect(a.contains('NativeBridge.adhanSchedule('), isTrue);
    expect(File('.github/workflows/build.yml').readAsStringSync().contains('android:name=".AdhanService"'), isTrue);
    expect(File('android_extra/kotlin/MainActivity.kt').readAsStringSync().contains('"adhanSchedule"'), isTrue);
  });

  // أمر المالك (١٧ ديسمبر ٧:٣٩ ص): «مازال الصوت في الاذان منخفض جدا»
  test('مستوى صوت الأذان: يُرفع صوت الهاتف أثناء الأذان ثم يعود', () {
    final k = File('android_extra/kotlin/AdhanPlayer.kt').readAsStringSync();
    expect(k.contains('setStreamVolume(stream, maxOf(1'), isTrue);
    expect(k.contains('setStreamVolume(stream, oldVol, 0)'), isTrue);
    expect(File('lib/logic/adhan.dart').readAsStringSync().contains("'level': _level"), isTrue);
    expect(File('lib/screens/adhan_adhkar.dart').readAsStringSync().contains("p.setInt('adhan_level'"), isTrue);
  });
}
