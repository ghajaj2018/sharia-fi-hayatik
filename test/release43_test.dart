import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/data/bukhari_sharh.dart';

/// الإصدار ٤٣ — موسوعة الشرح الإيماني لصحيح البخاري للشيخ وحيد بالي.
void main() {
  final idx = jsonDecode(File('assets/data/bukhari_index.json').readAsStringSync()) as Map<String, dynamic>;
  final books = idx['books'] as List;

  test('الفهرس: المقدمة و٩٧ كتاباً من بدء الوحي إلى التوحيد', () {
    expect(books.length, 98);
    expect(books.first['n'], 0);
    String plain(Object? s) => '$s'.replaceAll(RegExp('[\u064B-\u0652\u0670]'), '');
    expect(plain(books[1]['t']), contains('بدء الوحي'));
    expect(plain(books.last['t']), contains('التوحيد'));
  });

  test('أرقام الأحاديث: الحديث ١ في كتاب بدء الوحي، و٧٥٦٣ آخرها، وأكثر من ٧٥٠٠ رقم', () {
    final nums = <int>{};
    int? bookOf1;
    for (final b in books) {
      for (final r in b['u'] as List) {
        for (final n in r[1] as List) {
          nums.add(n as int);
          if (n == 1) bookOf1 = b['n'] as int;
        }
      }
    }
    expect(bookOf1, 1);
    expect(nums.contains(7563), isTrue);
    expect(nums.length, greaterThanOrEqualTo(7500));
  });

  test('قراءة ملف الكتاب: الوحدة رأس وعلامة «❖ الشرح» وشرح، والملف الخطأ يُرفض', () {
    final body = jsonEncode({
      'n': 1,
      't': 'كتاب',
      'u': [
        {
          'h': [
            [
              ['١ - ', 'br'],
              ['حَدَّثَنَا', ''],
            ]
          ],
          'm': [
            ['❖ الشَّرْحُ:', 'br']
          ],
          's': ['نص']
        }
      ]
    });
    final u = BukhariSharh.parseBook((1, body))!;
    expect(u.length, 1);
    expect(bkText(u.first.head.first), '١ - حَدَّثَنَا');
    expect(bkRuns(u.first.head.first).first.$2, 'br');
    expect(bkText(u.first.sharh.first), 'نص');
    expect(BukhariSharh.parseBook((2, body)), isNull); // رقم الكتاب لا يطابق
    expect(BukhariSharh.parseBook((1, '{')), isNull); // ملف ناقص
  });

  test('المداخل الثلاثة والأيقونة', () {
    expect(File('assets/art/isl_bukhari.png').existsSync(), isTrue);
    expect(File('lib/screens/home.dart').readAsStringSync(), contains('const BukhariCard()'));
    expect(File('lib/screens/sunnah.dart').readAsStringSync(), contains('const BukhariCard()'));
    expect(File('lib/screens/general_menu.dart').readAsStringSync(), contains('BukhariHomeScreen()'));
    expect(File('lib/screens/six_books.dart').readAsStringSync(), contains('الشرح الإيماني للشيخ وحيد بالي'));
  });

  test('البحث في متون الموسوعة كلها بكلمة دون تشكيل، والنتيجة في كتابها وحديثها', () {
    final heads = File('assets/data/bukhari_heads.txt').readAsStringSync();
    final r = scanHeads((heads, 'انما الاعمال بالنيات', 80));
    expect(r, isNotEmpty);
    expect(r.any((h) => h.book == 1 && h.unit == 1), isTrue); // الحديث ١ في كتاب بدء الوحي
    expect(r.first.snippet, contains('بالنيات'));
    expect(scanHeads((heads, 'كلمهلاتوجدابدا', 80)), isEmpty);
  });

  test('زرّا «اقرأ» و«تحميل» لكل كتاب، والقراءة المتصلة', () {
    final s = File('lib/screens/bukhari_sharh.dart').readAsStringSync();
    expect(s, contains("tooltip: 'اقرأ'"));
    expect(s, contains("'تحميل'"));
    expect(s, contains('class BukhariReadScreen'));
    expect(s, contains('اقرأ الكتاب متصلاً'));
  });
}
