import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/util/arabic.dart';

/// أوامر الشيخ وحيد بالي (المرحلة الأولى): بحث الآيات بالرسم العثماني، وفهرسا الكتابين.
void main() {
  test('جزء الآية بالإملاء المعتاد يطابق الرسم العثماني', () {
    bool hit(String typed, String uthmani) => quranKey(uthmani).contains(quranKey(typed));
    expect(hit('الصلاة', 'وَأَقِيمُواْ ٱلصَّلَوٰةَ وَءَاتُواْ ٱلزَّكَوٰةَ'), isTrue);
    expect(hit('الزكاة', 'وَأَقِيمُواْ ٱلصَّلَوٰةَ وَءَاتُواْ ٱلزَّكَوٰةَ'), isTrue);
    expect(hit('يا أيها الذين آمنوا', 'يَٰٓأَيُّهَا ٱلَّذِينَ ءَامَنُواْ'), isTrue);
    expect(hit('إبراهيم', 'وَإِذِ ٱبۡتَلَىٰٓ إِبۡرَٰهِـۧمَ رَبُّهُۥ'), isTrue);
    expect(hit('وقل رب زدني علما', 'وَقُل رَّبِّ زِدۡنِي عِلۡمٗا'), isTrue);
    expect(hit('الصيام', 'وَأَقِيمُواْ ٱلصَّلَوٰةَ'), isFalse);
  });

  Map<String, dynamic> idx(String id) => jsonDecode(File('assets/books/index/$id.json').readAsStringSync()) as Map<String, dynamic>;

  test('فهرس صحيح الآداب الإسلامية: ٤٠ باباً بصفحاتها مرتبة', () {
    final it = (idx('27')['items'] as List).where((x) => x['k'] == 'b').toList();
    expect(it.length, 40);
    expect(it.first['t'], 'آداب الاستيقاظ');
    expect(it.firstWhere((x) => x['t'] == 'آداب الطعام')['p'], 203);
    expect(it.firstWhere((x) => x['t'] == 'آداب النوم')['p'], 359);
    for (var i = 1; i < it.length; i++) {
      expect((it[i]['p'] as int) > (it[i - 1]['p'] as int), isTrue);
    }
  });

  test('فهرس بداية المتفقه: ٣٦ كتاباً بأبوابها، والصفحات لا تتراجع', () {
    final all = idx('01')['items'] as List;
    expect(all.where((x) => x['k'] == 'b').length, 36);
    expect(all.where((x) => x['k'] == 'a').length, greaterThan(140));
    expect(all.firstWhere((x) => x['t'] == 'كتاب الزكاة')['p'], 92);
    expect(all.firstWhere((x) => x['t'] == 'كتاب الصيام')['p'], 97);
    for (var i = 1; i < all.length; i++) {
      expect((all[i]['p'] as int) >= (all[i - 1]['p'] as int), isTrue, reason: '${all[i]['t']}');
    }
    for (final x in all) {
      expect((x['p'] as int) >= 1 && (x['p'] as int) <= 292, isTrue);
    }
  });
}
