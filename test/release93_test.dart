import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sharia_fi_hayatik/logic/adhan.dart';

// أمر المالك (٢ يناير ٢٠٢٧ ١١:١٣ ص): جدول مواقيت الشهر وإمساكية رمضان، وتذكير بالصيام والمناسبات
void main() {
  test('جدول مواقيت الشهر: شاشة ومدخل من مواقيت الصلاة والقائمة العامة', () {
    final m = File('lib/screens/month_times.dart').readAsStringSync();
    expect(m.contains("key: const Key('monthTable')"), isTrue);
    expect(m.contains("'إمساكية رمضان'"), isTrue);
    expect(File('lib/screens/tools.dart').readAsStringSync().contains("Key('openMonthTimes')"), isTrue);
    expect(File('lib/screens/general_menu.dart').readAsStringSync().contains('const MonthTimesScreen()'), isTrue);
  });

  test('تذكير الصيام: الاثنين، وعرفة، ولا تذكير بيوم العيد', () async {
    SharedPreferences.setMockInitialValues({'fast_monthu_on': true, 'fast_arafah_on': true, 'fast_white_on': true});
    final p = await SharedPreferences.getInstance();
    DateTime g(int y, int m, int d) => HijriCalendar().hijriToGregorian(y, m, d);
    // الاثنين ٤ يناير ٢٠٢٧ (رجب ١٤٤٨)
    expect(Adhan.fastReminderFor(p, DateTime(2027, 1, 4, 12))?.$1, 'غداً الاثنين');
    final arafah = g(1448, 12, 9);
    expect(Adhan.fastReminderFor(p, DateTime(arafah.year, arafah.month, arafah.day, 12))?.$1, 'غداً يوم عرفة');
    final eid = g(1448, 12, 10);
    expect(Adhan.fastReminderFor(p, DateTime(eid.year, eid.month, eid.day, 12)), isNull);
    final tashreeq13 = g(1448, 12, 13);
    expect(Adhan.fastReminderFor(p, DateTime(tashreeq13.year, tashreeq13.month, tashreeq13.day, 12)), isNull);
    final r15 = g(1448, 9, 15);
    expect(Adhan.fastReminderFor(p, DateTime(r15.year, r15.month, r15.day, 12)), isNull, reason: 'لا تذكير بصيام التطوع في رمضان');
  });
}
