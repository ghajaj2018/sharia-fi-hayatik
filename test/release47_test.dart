import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/logic/adhan.dart';

/// أمر المالك (١٦ ديسمبر ٩:٠٠–٩:٠٤ ص): «تحديث التطبيق» قسم رئيسي في الإعدادات كالصورة المعتمدة.
void main() {
  test('«تحديث التطبيق» قسم رئيسي في الإعدادات بفروعه', () {
    final s = File('lib/screens/settings.dart').readAsStringSync();
    expect(s.contains("_Branch(Icons.system_update_rounded, 0xFF2E7D32, s.ar ? 'تحديث التطبيق'"), isTrue);
    for (final t in ['البحث عن تحديث', 'تحميل أحدث نسخة', 'النسخة المثبّتة والإزالة']) {
      expect(s.contains(t), isTrue, reason: t);
    }
  });

  // أمر المالك (١٦ ديسمبر ١٠:٤٧ ص): «تنبيه قيام الليل»
  test('وقت قيام الليل: أول الثلث الأخير بين المغرب والفجر، أو قبل الفجر', () {
    final mg = DateTime.utc(2026, 12, 16, 15, 0), fj = DateTime.utc(2026, 12, 17, 3, 0); // ليل ١٢ ساعة
    expect(Adhan.qiyamAt(mg, fj, 0), DateTime.utc(2026, 12, 16, 23, 0));
    expect(Adhan.qiyamAt(mg, fj, 60), DateTime.utc(2026, 12, 17, 2, 0));
    expect(Adhan.qiyamBodyFor(0).contains('البخاري ١١٤٥، مسلم ٧٥٨'), isTrue);
    expect(Adhan.qiyamBodyFor(30).contains('بقي على أذان الفجر نصف ساعة'), isTrue);
    expect(File('lib/screens/adhan_adhkar.dart').readAsStringSync().contains("'تنبيه قيام الليل'"), isTrue);
  });

  // أمر المالك (١٦ ديسمبر ١١:٣٢ ص): «اسأل الموسوعة» من خادم اللابتوب، والبحث الذكي في التفاسير وشرح البخاري
  test('«اسأل الموسوعة» يسأل خادم اللابتوب أولاً، وللخادم مسار /ask', () {
    expect(File('lib/data/assistant.dart').readAsStringSync().contains("'\$base/ask'"), isTrue);
    expect(File('rag/api/app/main.py').readAsStringSync().contains("@app.post('/ask')"), isTrue);
  });
  test('البحث الذكي يعرض «من كتب التفسير» و«الشرح الإيماني لصحيح البخاري»', () {
    final s = File('lib/screens/smart_search.dart').readAsStringSync();
    expect(s.contains('class LibrarySection'), isTrue);
    expect(s.contains("'من كتب التفسير'"), isTrue);
    expect(File('lib/logic/tafsir_search.dart').readAsStringSync().contains('static Future<List<(String, ExtraSource?, TafsirHit)>> quick('), isTrue);
  });
}
