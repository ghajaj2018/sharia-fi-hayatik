import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/logic/tafsir_search.dart';

/// الإصدار ٣٩ — ملاحظات المالك على قائمة القرآن (١٠ ديسمبر).
void main() {
  test('العلامة المرجعية وعلامة التوقف تفتحان المصحف على الآية نفسها', () {
    final b = File('lib/screens/bookmarks.dart').readAsStringSync();
    expect(b.contains('MushafScreen(page: page, focus: (surah, ayah))'), isTrue);
    expect(b.contains(r'_open(stop.$3, stop.$1, stop.$2)'), isTrue);
    expect(b.contains(r'_open(b.$3, b.$1, b.$2)'), isTrue);
  });

  test('أول بحث في تفسير الشيخ وحيد سريع: الملفات تُفكّ داخل خيط البحث', () {
    final bytes = File('assets/manar/020.json').readAsBytesSync();
    final r = searchBodies({'q': normQuery('وقل رب زدني علما'), 'manar': true, 'bodies': [bytes], 'surahs': [20]});
    expect(r[0], 1);
    expect([r[1], r[2]], [20, 114]);
    final logic = File('lib/logic/tafsir_search.dart').readAsStringSync();
    expect(logic.contains("rootBundle.load('assets/manar/"), isTrue);
    expect(logic.contains('loadString'), isFalse);
    expect(logic.contains('store.keys()'), isTrue);
    expect(jsonDecode(utf8.decode(bytes))['s'], 20);
  });
}
