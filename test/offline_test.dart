import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/data/six_books.dart';
import 'package:sharia_fi_hayatik/logic/downloads.dart';
import 'package:sharia_fi_hayatik/util/arabic.dart';

void main() {
  test('نص المصحف كاملاً داخل التطبيق: 6236 آية في 604 صفحات', () {
    final rows = jsonDecode(File('assets/data/quran.json').readAsStringSync()) as List;
    expect(rows.length, 6236);
    expect(rows.map((r) => r[2]).toSet().length, 604);
    expect(rows.first[4], startsWith('بِسْمِ'));
  });

  test('الكتب الستة على الجهاز والبحث فيها دون إنترنت', () async {
    LocalSixBooks.useForTest(File('assets/data/six_books.json').readAsStringSync());
    final r = await LocalSixBooks.search('إنما الأعمال بالنيات');
    expect(r, isNotEmpty);
    expect(r.first.book, 'bukhari');
    expect(normalizeArabic(r.first.matn), contains('بالنيات'));
    final m = await LocalSixBooks.search('الدين النصيحة', book: 'muslim');
    expect(m, isNotEmpty);
    expect(m.every((h) => h.book == 'muslim'), isTrue);
  });

  test('أسماء ملفات التحميل', () {
    expect(ayahFile(1, 7), '001007.mp3');
    expect(adhkarRel('https://raw.githubusercontent.com/rn0x/Adhkar-json/x/audio/75.mp3'), 'adhkar/75.mp3');
  });
}
