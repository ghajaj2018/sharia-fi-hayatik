import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/logic/mushaf_pdf.dart';

/// الإصدار ٥٤ (أمر المالك ١٩ ديسمبر): «تحميل المصحف (PDF)».
void main() {
  test('أبعاد صفحات المصحف تُقرأ من رأس الصورة كما هي', () {
    for (final p in ['001', '002', '300', '604']) {
      final b = File('assets/mushaf/pages/page$p.jpg').readAsBytesSync();
      expect(MushafPdf.jpegInfo(b), (750, 1075, 3), reason: p);
    }
    expect(MushafPdf.jpegInfo(File('pubspec.yaml').readAsBytesSync()), isNull);
  });

  test('البند في قائمة المصحف والنافذة وحفظ أندرويد', () {
    expect(File('lib/screens/quran_menu.dart').readAsStringSync().contains("'تحميل المصحف (PDF)'"), isTrue);
    final d = File('lib/screens/mushaf_pdf_dialog.dart').readAsStringSync();
    for (final x in ["'فتح الملف'", "'مشاركة / حفظ في الهاتف'", 'حُفظ في مجلد «التنزيلات»']) {
      expect(d.contains(x), isTrue, reason: x);
    }
    expect(File('android_extra/kotlin/PdfSaver.kt').readAsStringSync().contains('MediaStore.Downloads'), isTrue);
  });

  test('«المزيد»: أربع في الصف مثل الصفحة الأولى، و«كتب الشيخ وحيد» بجوار «مكتبة العلم»، و«الإعدادات» آخر شيء', () {
    final t = File('lib/screens/tools.dart').readAsStringSync();
    final m = t.substring(t.indexOf('class MoreScreen'), t.indexOf('class NotifScreen'));
    expect(m.contains('homeGrid(['), isTrue);
    final lib = m.indexOf("s.t('q_library')"), wb = m.indexOf("'كتب الشيخ وحيد'"), fav = m.indexOf("s.t('q_fav')");
    expect(lib < wb && wb < fav, isTrue);
    expect(m.lastIndexOf('SettingsScreen()') > m.indexOf("s.t('q_later')"), isTrue);
  });
}
