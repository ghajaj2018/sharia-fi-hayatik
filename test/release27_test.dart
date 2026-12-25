import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/config.dart';
import 'package:sharia_fi_hayatik/logic/adhan.dart';

/// الإصدار ٢٧: أوامر المالك (٥ ديسمبر) وأمر الشيخ وحيد (٦ ديسمبر).
void main() {
  test('تنبيه آخر ساعة من الجمعة بدليله', () {
    expect(Adhan.fridayTitle, 'الآن حان وقت آخر ساعة من يوم الجمعة');
    expect(Adhan.fridayBody.contains('أبو داود (١٠٤٨)'), isTrue);
    final src = File('lib/logic/adhan.dart').readAsStringSync();
    expect(src.contains('DateTime.friday'), isTrue);
    expect(src.contains("subtract(const Duration(hours: 1))"), isTrue);
  });

  test('«اتصل بنا» ببريد المالك', () {
    expect(AppConfig.contactEmail, 'ghajaj2018@gmail.com');
    expect(File('lib/screens/settings.dart').readAsStringSync().contains('اتصل بنا'), isTrue);
  });

  test('مضى على الأذان وبقي على الصلاة: في الرئيسية والمصغّرة', () {
    expect(File('lib/screens/home.dart').readAsStringSync().contains('مضى على أذان'), isTrue);
    final w = File('android_extra/kotlin/PrayerWidget.kt').readAsStringSync();
    // منذ الإصدار ٤٠: نصّ يُحسب من ساعة الهاتف ويُحدَّث كل دقيقة بدل عدّاد النظام (أمر المالك ١١ ديسمبر)
    expect(w.contains('مضى على أذان') && w.contains('بقي على') && w.contains('fun dur(ms: Long)'), isTrue);
    expect(File('android_extra/res/layout/prayer_widget.xml').readAsStringSync().contains('w_since'), isTrue);
  });
}
