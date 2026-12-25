import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/logic/adhan.dart';
import 'package:sharia_fi_hayatik/logic/prayer.dart';

/// أمر المالك (١٦ ديسمبر ٦:٤٧ ص): «اريد التنبيه عند الشروق».
void main() {
  test('نص تنبيه الشروق', () {
    expect(Adhan.sunriseTitle, 'الآن حان وقت الشروق');
    expect(Adhan.sunriseBody.contains('انتهى وقت صلاة الفجر'), isTrue);
  });
  test('الشروق بين الفجر والظهر في مكة', () {
    final t = prayerTimes(DateTime(2026, 12, 16), 21.4225, 39.8262, 3, 'umm');
    expect(t['sunrise']! > t['fajr']! && t['sunrise']! < t['dhuhr']!, isTrue);
  });
  test('بطاقة تنبيه الشروق في شاشة الأذان، وجدولته في reschedule', () {
    expect(File('lib/screens/adhan_adhkar.dart').readAsStringSync().contains("'تنبيه الشروق'"), isTrue);
    final a = File('lib/logic/adhan.dart').readAsStringSync();
    expect(a.contains("t['sunrise']"), isTrue);
    expect(a.contains("'sunrise_on'"), isTrue);
  });
}
