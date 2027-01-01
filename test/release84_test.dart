// بلاغ المالك (٣١ ديسمبر ٧:٠٣ م): «تنبيهات المسبحة الالكترونية غير دقيقة في التنبيه ٣٣ و١٠٠ و١٠٠٠ حسب ما يريد المستخدم»
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/screens/tasbih.dart';
import 'package:sharia_fi_hayatik/logic/adhan.dart';

void main() {
  List<int> ends(int target, int upto) => [for (var c = 1; c <= upto; c++) if (tasbihMarks(target, c).end) c];
  List<int> m33(int target, int upto) => [for (var c = 1; c <= upto; c++) if (tasbihMarks(target, c).m33) c];
  List<int> m100(int target, int upto) => [for (var c = 1; c <= upto; c++) if (tasbihMarks(target, c).m100) c];

  test('العدد ٣٣: الإتمام عند ٣٣ بالضبط ثم كل ٣٣، ولا تنبيه ١٠٠', () {
    expect(ends(33, 100), [33, 66, 99]);
    expect(m33(33, 100), isEmpty);
    expect(m100(33, 200), isEmpty);
  });
  test('العدد ١٠٠: الإتمام عند ١٠٠ بالضبط، ولا تنبيه عند ٣٣ و٦٦ و٩٩', () {
    expect(ends(100, 250), [100, 200]);
    expect(m33(100, 250), isEmpty);
    expect(m100(100, 250), isEmpty);
  });
  test('العدد ١٠٠٠: تنبيه عند كل مئة، والإتمام عند ١٠٠٠ بالضبط', () {
    expect(ends(1000, 1000), [1000]);
    expect(m100(1000, 1000), [100, 200, 300, 400, 500, 600, 700, 800, 900]);
    expect(m33(1000, 1000), isEmpty);
  });
  test('العدّ المفتوح: تنبيه عند كل ٣٣ وعند كل ١٠٠', () {
    expect(ends(0, 300), isEmpty);
    expect(m33(0, 100), [33, 66, 99]);
    expect(m100(0, 300), [100, 200, 300]);
  });
  test('أعداد أخرى يختارها المستخدم (٣ و٧ و١٠ و٩٩)', () {
    expect(ends(3, 9), [3, 6, 9]);
    expect(ends(7, 14), [7, 14]);
    expect(ends(10, 20), [10, 20]);
    expect(m33(99, 99), [33, 66]);
    expect(ends(99, 99), [99]);
  });
  test('طلب الشيخ وحيد ١ يناير ٢٠٢٧: «أدلة بداية المتفقه» التفاعلية مكان الكتاب العادي', () {
    final h = File('assets/books/interactive/bidaya.html').readAsStringSync();
    expect(h.contains('أدلة بداية المتفقه'), isTrue);
    expect(h.contains('googleapis'), isFalse);
    expect(File('lib/screens/books.dart').readAsStringSync().contains("b.id == '01' ? bidayaInteractive"), isTrue);
    final menu = File('lib/screens/general_menu.dart').readAsStringSync();
    expect(menu.contains("BookIndexScreen(id: '01')"), isFalse);
    expect(File('lib/screens/interactive_book.dart').readAsStringSync().contains('الكتاب المصوّر'), isFalse);
  });
  test('تسجيلات الشيخ وحيد بصوته لكل عبارات التنبيه (١ يناير ٢٠٢٧)', () {
    final titles = <String>[
      for (final k in Adhan.prayers) 'الآن حان وقت صلاة ${Adhan.prayerAr[k]}',
      for (final k in Adhan.prayers) Adhan.preTitle(15, k),
      Adhan.sunriseTitle, Adhan.duhaTitle, Adhan.qiyamTitle, Adhan.fridayTitle,
      for (final r in Adhan.reminders) Adhan.remTitle(r.$1, r.$2),
      for (final d in Adhan.dhikrChoices) d.$2,
    ];
    expect(titles.length, 18 + Adhan.dhikrChoices.length);
    expect(Adhan.dhikrChoices.length, 13); // الثمانية وخمسة أذكار سجّلها الشيخ
    expect(Adhan.remTitle('hifz', 'الحفظ'), 'الآن حان وقت الحفظ');
    titles.remove(Adhan.remTitle('hifz', 'الحفظ')); // تسجيل «حان وقت الحفظ» لم يصل بعد
    for (final t in titles) {
      final c = Adhan.clipFor(t);
      expect(c, isNotNull, reason: t);
      expect(File('android_extra/res/raw/$c.mp3').existsSync(), isTrue, reason: '$t → $c');
    }
    expect(Adhan.clipFor(Adhan.preTitle(30, 'fajr')), isNull); // لا تسجيل لنصف ساعة: تُسمع الرنّة
    final k = File('android_extra/kotlin/AdhanPlayer.kt').readAsStringSync();
    expect(k.contains('playClip(clipRes, attrs)'), isTrue);
    expect(k.contains('val say = ""'), isTrue);
  });
}
