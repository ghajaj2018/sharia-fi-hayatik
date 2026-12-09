import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sharia_fi_hayatik/data/repository.dart';
import 'package:sharia_fi_hayatik/screens/memorize.dart';
import 'package:sharia_fi_hayatik/state.dart';

/// الإصدار ٣١ — أمر المالك (٩ ديسمبر): العلامات المرجعية ثم التحفيظ، كالصور المرسلة.
void main() {
  test('العلامات المرجعية: إضافة وحذف، و«علامة توقف سابقة»', () async {
    SharedPreferences.setMockInitialValues({});
    final s = AppState(Repository(), await SharedPreferences.getInstance());
    expect(s.bookmarks, isEmpty);
    expect(s.toggleBookmark(36, 10, 440), isTrue);
    expect(s.toggleBookmark(18, 1, 293), isTrue);
    expect(s.isBookmarked(36, 10), isTrue);
    expect(s.bookmarks.map((b) => (b.$1, b.$2, b.$3)).toList(), [(36, 10, 440), (18, 1, 293)]);
    expect(s.toggleBookmark(36, 10, 440), isFalse);
    expect(s.isBookmarked(36, 10), isFalse);
    expect(s.lastStop, isNull);
    s.setLastStop(36, 11, 440);
    expect(s.lastStop, (36, 11, 440));
  });

  test('التحفيظ: نطاق الآيات عبر السور وبأي ترتيب', () {
    int count(int su) => const {1: 7, 2: 286, 114: 6}[su] ?? 10;
    expect(memorizeRange(1, 1, 1, 7, count).length, 7);
    final r = memorizeRange(1, 6, 2, 3, count);
    expect(r, [(1, 6), (1, 7), (2, 1), (2, 2), (2, 3)]);
    expect(memorizeRange(2, 3, 1, 6, count), r); // من وإلى بالعكس
    expect(pauseSteps.contains(1), isTrue); // «بقدر الآية»
  });

  test('المداخل: صفحة القرآن وقائمة الآية في المصحف', () {
    final q = File('lib/screens/quran.dart').readAsStringSync();
    expect(q.contains('BookmarksScreen') && q.contains('MemorizeScreen'), isTrue);
    final m = File('lib/screens/mushaf.dart').readAsStringSync();
    expect(m.contains('إضافة علامة مرجعية') && m.contains('احفظ من هذه الآية') && m.contains('setLastStop'), isTrue);
    expect(File('lib/logic/recitation.dart').readAsStringSync().contains('playOnce'), isTrue);
  });
}
