import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/logic/prayer.dart';
import 'package:sharia_fi_hayatik/screens/tools.dart' show fmtHour;

/// الإصدار ٤٥ — الإعدادات المتفرعة، وإعدادات الصلاة مثل «صلاتك»، وإصلاح بطاقة المواقيت (أوامر المالك ١٥ ديسمبر).
void main() {
  tearDown(() {
    PrayerPrefs.hanafi = false;
    PrayerPrefs.adjust = {};
    PrayerPrefs.hijriAdj = 0;
    PrayerPrefs.h24 = false;
  });

  test('مذهب العصر الحنفي يؤخّر العصر', () {
    final d = DateTime(2026, 12, 15);
    final a = prayerTimes(d, 21.42, 39.83, 3, 'umm')['asr']!;
    PrayerPrefs.hanafi = true;
    final b = prayerTimes(d, 21.42, 39.83, 3, 'umm')['asr']!;
    expect(b - a, greaterThan(0.5)); // أكثر من نصف ساعة في مكة شتاءً
    expect(b - a, lessThan(1.5));
  });

  test('التعديل اليدوي بالدقائق يُضاف إلى الصلاة وحدها', () {
    final d = DateTime(2026, 12, 15);
    final a = prayerTimes(d, 21.42, 39.83, 3, 'umm');
    PrayerPrefs.adjust = {'maghrib': 5, 'fajr': -3};
    final b = prayerTimes(d, 21.42, 39.83, 3, 'umm');
    expect(((b['maghrib']! - a['maghrib']!) * 60).round(), 5);
    expect(((b['fajr']! - a['fajr']!) * 60).round(), -3);
    expect(b['dhuhr'], a['dhuhr']);
  });

  test('عرض الأوقات بنظام ١٢ أو ٢٤ ساعة', () {
    expect(fmtHour(17.5, true), '٥:٣٠ م');
    PrayerPrefs.h24 = true;
    expect(fmtHour(17.5, true), '١٧:٣٠');
    expect(fmtHour(5.25, false), '05:15');
  });

  test('تعديل التاريخ الهجري بالأيام', () {
    final d = DateTime(2026, 12, 15);
    final a = hijriOf(d);
    PrayerPrefs.hijriAdj = 1;
    final b = hijriOf(d);
    expect(b.hDay == a.hDay + 1 || b.hDay == 1, isTrue);
  });

  test('الإعدادات أقسام متفرّعة فيها الصلاة والخروج من التطبيق', () {
    final s = File('lib/screens/settings.dart').readAsStringSync();
    for (final t in ["'الصلاة'", 'حساب أوقات الصلاة', 'التوقيت والتقويم', 'الأذان والتنبيهات', 'مواقيت الصلاة على شاشة الهاتف', 'تواصل معنا', 'بلّغ عن خطأ', 'اقترح ميزة جديدة', 'شارك التطبيق', 'الخروج من التطبيق', 'SystemNavigator.pop']) {
      expect(s, contains(t), reason: t);
    }
    final a = File('lib/screens/adhan_adhkar.dart').readAsStringSync();
    for (final t in ['الأذان في الوضع الصامت', 'اهتزاز مع الأذان', 'الإشعار المستمر']) {
      expect(a, contains(t), reason: t);
    }
  });

  test('بطاقة المواقيت تخفي سطرين إذا كانت قصيرة حتى لا تُقصّ الأوقات', () {
    final k = File('android_extra/kotlin/PrayerWidget.kt').readAsStringSync();
    expect(k, contains('OPTION_APPWIDGET_MIN_HEIGHT'));
    expect(k, contains('onAppWidgetOptionsChanged'));
  });
}
