import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// الإصدار ٣٧ — أوامر المالك (١٠ ديسمبر ٦:٣٨ ص).
void main() {
  final menu = File('lib/screens/quran_menu.dart').readAsStringSync();
  final extra = File('lib/screens/extra_texts.dart').readAsStringSync();

  test('سطر «القرآن (المصحف)»: رقم الصفحة المفتوحة مع اسم سورتها', () {
    expect(menu.contains("'أنت في صفحة \${digits(page, true)}"), isTrue);
    expect(menu.contains("' – سورة \$surahName'"), isTrue);
    expect(File('lib/screens/mushaf.dart').readAsStringSync().contains('QuranMenu(page: _page, surahName:'), isTrue);
  });

  test('بنود القائمة مضغوطة حتى تظهر كلها على الشاشة', () {
    expect(menu.contains('VisualDensity(vertical: -4)'), isTrue);
    expect(menu.contains('radius: 15'), isTrue);
    // ٤ مفاتيح بعد «خط المصحف غامق» (أمر المالك ٢٧ ديسمبر ٨:٥٤ م)
    expect('MaterialTapTargetSize.shrinkWrap'.allMatches(menu).length, 4);
    // الترتيب كما أمر المالك: «لون المصحف» ثم «التفاسير» في آخر القائمة
    expect(menu.indexOf("'لون المصحف'") < menu.indexOf("'التفاسير'"), isTrue);
  });

  test('الضغط على التفسير يفتحه للقراءة، والدائرة تختاره', () {
    expect(extra.contains('onTap: () => go(context, ExtraReaderScreen(source: x))'), isTrue);
    expect(extra.contains('class ExtraReaderScreen'), isTrue);
    expect(extra.contains('class ExtraSurahScreen'), isTrue);
    expect(extra.contains("'اختر ليظهر تحت خلاصة التفسير'"), isTrue);
    // صفحة السورة: الآية ثم نص التفسير، والتنقل بين السور
    expect(extra.contains("'السورة التالية'"), isTrue);
    expect(extra.contains('ExtraTexts.surah(widget.source, widget.surah)'), isTrue);
  });
}
