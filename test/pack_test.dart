import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/data/repository.dart';

/// الحزمة هنا ناتجة فعلاً من app_content_pack على قاعدة اختبار،
/// فهذا الاختبار يضمن تطابق شكل الخادم مع ما يقرؤه التطبيق.
void main() {
  final pack = jsonDecode(File('test/fixtures/pack_sample.json').readAsStringSync()) as Map<String, dynamic>;

  test('حزمة الخادم تُقرأ بنفس نماذج التطبيق', () {
    final r = Repository()..applyPack(pack);
    expect(r.contentVersion, pack['version']);
    expect(r.surah(1).number, 83); // الحزمة التجريبية فيها سورة واحدة
    expect(r.ayahText(83, 1), isNotNull);
    final t = r.tafsirFor(83, 2)!;
    expect(t.applications, ['راجع موازينك', 'أعط الزبون حقه']);
    final h = r.hadith('1')!;
    expect(h.number, 2079);
    expect(h.commentary['words'], isA<List>());
    expect(r.activity('gold')!.haram!.single, contains('التصحيح'));
    expect(r.activity('cars'), isNull); // المسودة لا تصل
  });

  test('صيغة غير معروفة تُرفض ولا تمس البيانات', () {
    final r = Repository();
    expect(() => r.applyPack({'format': 99}), throwsFormatException);
    expect(r.contentVersion, 'bundled');
  });
}
