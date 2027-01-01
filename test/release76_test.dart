import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('التنبيه قبل الأذان بصوت المالك (أمره ٢٩ ديسمبر ١٠:٥١ م)', () {
    expect(File('android_extra/res/raw/adhan_owner_pre.mp3').existsSync(), isTrue);
    final a = File('lib/logic/adhan.dart').readAsStringSync();
    expect(a.contains("static const ownerPre = 'adhan_owner_pre';"), isTrue);
    // أمر الشيخ وحيد (١ يناير ٢٠٢٧): «باقي ربع ساعة على صلاة كذا» بدل «اقترب موعد الصلاة»
    expect(a.contains('_soundAt(before, preTitle(pre, k), prayerAlarmRing(p, k).sound);'), isTrue);
    // التنبيهات الهادئة لا تُعدّ أذاناً
    expect(File('android_extra/kotlin/AdhanPlayer.kt').readAsStringSync().contains('!o.optBoolean("quiet", false)) n++'), isTrue);
  });
}
