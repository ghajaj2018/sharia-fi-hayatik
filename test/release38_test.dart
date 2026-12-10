import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/logic/tafsir_search.dart';

/// الإصدار ٣٨ — أمر المالك (١٠ ديسمبر ١٠:٤٠ ص): «يجب البحث في جميع التفاسير بجميع اللغات، والأهم تفسير الشيخ وحيد».
void main() {
  test('المقتطف يلوّن الكلمة نفسها بتشكيلها', () {
    const raw = 'قال تعالى: وَاسْتَعِينُوا بِالصَّبْرِ وَالصَّلَاةِ، فالصبر عون.';
    final r = snippetFor(raw, normQuery('الصبر'))!;
    expect(r.$1.substring(r.$2, r.$2 + r.$3), 'الصَّبْرِ');
  });

  test('البحث في تفسير الشيخ وحيد كاملاً (السور كلها)', () {
    final bodies = [for (var s = 1; s <= 114; s++) File('assets/manar/${s.toString().padLeft(3, '0')}.json').readAsStringSync()];
    final r = searchBodies({'q': normQuery('الصبر'), 'manar': true, 'bodies': bodies, 'surahs': [for (var s = 1; s <= 114; s++) s]});
    final total = r[0] as int;
    expect(total, greaterThan(100));
    expect(r.length, 1 + 6 * perSourceCap); // تظهر أول ٦٠ نتيجة
    final snippet = r[4] as String, at = r[5] as int, len = r[6] as int;
    expect(normQuery(snippet.substring(at, at + len)).contains('الصبر'), isTrue);
  });

  test('البحث في الترجمات بكل اللغات، دون فرق بين الحروف الكبيرة والصغيرة', () {
    final en = jsonEncode({'1': 'In the name of Allah', '153': '<p>O you who believe, seek help through Patience and prayer.</p>'});
    final r = searchBodies({'q': normQuery('patience'), 'manar': false, 'bodies': [en], 'surahs': [2]});
    expect(r[0], 1);
    expect([r[1], r[2]], [2, 153]);
    expect((r[4] as String).contains('<p>'), isFalse);
    final tr = jsonEncode({'45': 'Sabır ve namaz ile yardım dileyin.'});
    expect(searchBodies({'q': normQuery('sabır'), 'manar': false, 'bodies': [tr], 'surahs': [2]})[0], 1);
  });

  test('خانة البحث في «التفاسير» و«المعاني»، وزر البحث في صفحة القرآن الكريم', () {
    expect(File('lib/screens/extra_texts.dart').readAsStringSync().contains('const TafsirSearchBox(),'), isTrue);
    expect(File('lib/screens/quran.dart').readAsStringSync().contains('في كل التفاسير والترجمات'), isTrue);
    final logic = File('lib/logic/tafsir_search.dart').readAsStringSync();
    // ترتيب البحث: تفسير الشيخ وحيد أولاً
    expect(logic.indexOf("'manar': true") < logic.indexOf("'manar': false"), isTrue);
  });
}
