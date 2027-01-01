// أوامر الشيخ وحيد (٣١ ديسمبر ١١:٣٦ و١١:٤٨ ص): منبّهات لكل صلاة تُضبط بلمسها، وإجابات الذكاء بخلفيات ملوّنة من دليل الألوان.
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sharia_fi_hayatik/logic/adhan.dart';
import 'package:sharia_fi_hayatik/widgets.dart';

void main() {
  test('منبّهات كل صلاة: قبلها بساعة ونصف وربع، وعندها، وبعدها بمدة يختارها المستخدم', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    for (final k in Adhan.prayerAlarmKeys) {
      expect(Adhan.prayerAlarms(p, k), isEmpty);
    }
    await Adhan.setPrayerAlarms(p, 'fajr', {-60, -30, -15, 10});
    expect(Adhan.prayerAlarms(p, 'fajr'), {-60, -30, -15, 10});
    expect(Adhan.alarmTitle('fajr', -60), contains('الفجر'));
    expect(Adhan.alarmTitle('fajr', 10), startsWith('مضى'));
    expect(Adhan.alarmTitle('sunrise', 0), contains('الشروق'));
    expect(Adhan.prayerAlarmRing(p, 'fajr').id, 'waheed_fajr');
    expect(Adhan.prayerAlarmRing(p, 'asr').id, 'waheed_asr');
    expect(Adhan.prayerAlarmRing(p, 'isha').id, 'waheed_suhoor');
    expect({for (final k in Adhan.prayerAlarmKeys) Adhan.prayerAlarmRing(p, k).id}.length, 6); // لكل صلاة رنّة مختلفة
    await p.setString('palarm_isha_ring', 'waheed_madinah');
    expect(Adhan.prayerAlarmRing(p, 'isha').id, 'waheed_madinah');
    expect(Adhan.alarmAfter(p, 'dhuhr'), 10);
  });

  test('صفحة مواقيت الصلاة: لمس الصلاة يفتح منبّهاتها', () {
    final src = File('lib/screens/tools.dart').readAsStringSync();
    expect(src.contains("Key('prayerRow_\$k')"), isTrue);
    expect(src.contains('showPrayerAlarms(context, k)'), isTrue);
    final a = File('lib/logic/adhan.dart').readAsStringSync();
    expect(a.contains('200 + d * 40 + ki * 6 + oi'), isTrue);
    expect(a.contains('palarm_)'), isTrue);
  });

  test('دليل ألوان الشيخ: اثنا عشر لوناً بثلاث درجات', () {
    expect(SheikhColors.all.length, 12);
    expect(SheikhColors.all.first.$2, const Color(0xFFEAF2FF));
    expect(SheikhColors.all[1].$4, const Color(0xFF385723));
  });

  testWidgets('إجابة الذكاء: كل فقرة في خلفية لون مختلف وخط كبير', (t) async {
    await t.pumpWidget(MaterialApp(home: Scaffold(body: ListView(children: paletteParagraphs('الفقرة الأولى\n\nالفقرة الثانية\n\nالفقرة الثالثة', firstTitle: 'الجواب')))));
    expect(find.byType(PaletteBlock), findsNWidgets(3));
    expect(find.text('الجواب'), findsOneWidget);
    final colors = {
      for (final e in t.widgetList<Container>(find.descendant(of: find.byType(PaletteBlock), matching: find.byType(Container))))
        if (e.decoration is BoxDecoration && (e.decoration as BoxDecoration).border != null) (e.decoration as BoxDecoration).color
    };
    expect(colors.length, 3);
  });
  test('أمر الشيخ وحيد ١ يناير ٢٠٢٧: «باقي ربع ساعة على صلاة كذا»', () {
    expect(Adhan.preTitle(15, 'dhuhr'), 'باقي ربع ساعة على صلاة الظهر');
    expect(Adhan.preTitle(30, 'fajr'), 'باقي نصف ساعة على صلاة الفجر');
    expect(Adhan.preTitle(60, 'isha'), 'باقي ساعة على صلاة العشاء');
    expect(Adhan.preTitle(15, 'sunrise'), 'باقي ربع ساعة على الشروق');
    expect(Adhan.alarmTitle('asr', -15), 'باقي ربع ساعة على صلاة العصر');
  });
}
