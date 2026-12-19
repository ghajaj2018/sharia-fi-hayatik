import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// الإصدار ٤٠ — أوامر المالك بعد تجربة الإصدار ٣٩.
void main() {
  test('تذييل «حول البرنامج» في أسفل الواجهة الرئيسية، وهو نفسه في الصفحات الداخلية', () {
    final home = File('lib/screens/home.dart').readAsStringSync();
    final w = File('lib/widgets.dart').readAsStringSync();
    // تقرير الشيخ وحيد (١٩ ديسمبر): «حول البرنامج» انتقل إلى صفحة «المزيد» وحدها
    // أمر المالك (١٩ ديسمبر ٢:٠٧ م): «حول البرنامج» أسفل الواجهة الرئيسية وحدها، لا في «المزيد»
    expect(home.contains('const CreditFooter(),'), isTrue);
    expect(w.contains('class CreditFooter'), isTrue);
    expect(File('lib/screens/tools.dart').readAsStringSync().contains('const CreditFooter(),'), isFalse);
    final l = File('lib/l10n.dart').readAsStringSync();
    for (final x in ['وافهم، واعمل', 'وقفٌ لله تعالى وصدقة جارية', 'حول البرنامج', 'تحت إشراف الشيخ وحيد بالي', 'تصميم المبرمج جمال حجاج', '© جميع الحقوق محفوظة']) {
      expect(l.contains(x), isTrue, reason: x);
    }
  });

  test('أيقونات الرئيسية كلٌّ في موضعه، وما فوق «الصلاة» كما هو', () {
    final h = File('lib/screens/home.dart').readAsStringSync();
    int at(String x) {
      final i = h.indexOf(x);
      expect(i >= 0, isTrue, reason: x);
      return i;
    }

    // الأقسام الأربعة والبحث الذكي أولاً كما هي
    expect(at("'القرآن الكريم'") < at('const _SmartCard()'), isTrue);
    expect(at('const _SmartCard()') < at("'الصلاة'"), isTrue);
    // الصلاة: الأذان، المواقيت، القبلة، المساجد القريبة
    expect(at("'الصلاة'") < at("'المساجد القريبة'") && at("'المساجد القريبة'") < at("'الذكر والتعلّم'"), isTrue);
    // الذكر والتعلّم: الأذكار، المسبحة، تعلّم، الحج والعمرة
    expect(at("'الذكر والتعلّم'") < at("'الحج والعمرة'"), isTrue);
    expect(h.contains("_Head(s.ar ? 'مكتبتي'"), isFalse); // انتقل إلى «المزيد» (أمر المالك ١٩ ديسمبر ٤:٥٩ م)
    // أمر المالك (١٩ ديسمبر ٢:١٨ م): قسم «أدوات» انتقل إلى صفحة «المزيد»، ولا أيقونات مكررة
    expect(h.contains("'أدوات'"), isFalse);
    final more = File('lib/screens/tools.dart').readAsStringSync();
    for (final w in ["s.t('q_hijri')", "'حاسبة الزكاة'", "s.t('writeQ')", "s.t('settings')", "'كتب الشيخ وحيد'", "s.t('q_fav')", "s.t('q_later')", "s.t('q_library')"]) {
      expect(more.contains(w), isTrue, reason: w);
    }
    for (final w in ['AdhkarScreen()', 'TasbihScreen()', 'PrayerScreen()', 'QiblaScreen()', 'MosquesScreen()']) {
      expect(more.substring(more.indexOf('class MoreScreen'), more.indexOf('class NotifScreen')).contains(w), isFalse, reason: w);
    }
    expect(h.contains("'الذكر والدعاء'"), isFalse);
  });

  test('مصغّرة المواقيت: «مضى» و«بقي» نصّ يُحسب من ساعة الهاتف كل دقيقة، والسطر العلوي غير متداخل', () {
    final k = File('android_extra/kotlin/PrayerWidget.kt').readAsStringSync();
    final x = File('android_extra/res/layout/prayer_widget.xml').readAsStringSync();
    expect(k.contains('setChronometer'), isFalse);
    expect(x.contains('<Chronometer'), isFalse);
    expect(k.contains(r'"مضى على أذان $prevName ${dur(now - prevMs)}"'), isTrue);
    expect(k.contains(r'"بقي على $nextName ${dur(nextMs - now)}"'), isTrue);
    expect(k.contains('val nextMinute = (now / 60_000L + 1) * 60_000L'), isTrue);
    expect(k.contains('am.set(AlarmManager.RTC, at, p)'), isTrue); // لا يوقظ الهاتف
    expect(RegExp(r'w_hijri"[^>]*layout_marginRight="10dp"').hasMatch(x), isTrue);
  });

  test('أيقونات الأقسام الأربعة بالشكل الإسلامي (النموذج «أ» الذي اختاره الشيخ وحيد)', () {
    final h = File('lib/screens/home.dart').readAsStringSync();
    for (final n in ['quran', 'hadith', 'adab', 'bidaya']) {
      expect(h.contains("art: 'assets/art/isl_$n.png'"), isTrue, reason: n);
      final png = File('assets/art/isl_$n.png').readAsBytesSync();
      expect(png.length > 5000 && png[1] == 0x50 && png[2] == 0x4E && png[3] == 0x47, isTrue, reason: n); // صورة PNG
    }
    // المقاس كما هو (٥٤)، وبقية الأيقونات برسومها
    expect(h.contains('Image.asset(it.art!, width: 54, height: 54'), isTrue);
    expect(h.contains('? Icon(it.icon, color: Colors.white, size: 30)'), isTrue);
  });

  test('مصغّرة المواقيت: الفجر في أقصى اليمين والعشاء في أقصى اليسار على كل الجوالات', () {
    final x = File('android_extra/res/layout/prayer_widget.xml').readAsStringSync();
    // الصفوف بترتيب ثابت من اليسار (بعض الجوالات تتجاهل RTL في المصغّرات)، فالخلية الأخيرة (الفجر) في أقصى اليمين
    expect(x.indexOf('@+id/w_c5') < x.indexOf('@+id/w_c0'), isTrue);
    expect(x.indexOf('@+id/w_hijri') < x.indexOf('@+id/w_place'), isTrue); // الموقع يميناً
    expect(x.indexOf('@+id/w_left') < x.indexOf('@+id/w_since'), isTrue); // «مضى» يميناً
    expect('android:layoutDirection="ltr"'.allMatches(x).length, 3);
  });
}
