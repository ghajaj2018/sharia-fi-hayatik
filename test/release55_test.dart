import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/data/six_books.dart';
import 'package:sharia_fi_hayatik/logic/dawah_card.dart';

// أمر المالك (٢٠ ديسمبر): شريط الحالة شفاف لتظهر الساعة والنت والبطارية
void main() {
  test('شريط الحالة شفاف ورموزه بيضاء', () {
    final m = File('lib/main.dart').readAsStringSync();
    expect(m.contains('statusBarColor: Colors.transparent'), isTrue);
    expect(m.contains('statusBarIconBrightness: Brightness.light'), isTrue);
    expect(File('lib/widgets.dart').readAsStringSync().contains('ValueNotifier<Color>(const Color(0x00000000))'), isTrue);
    expect(File('lib/screens/mushaf.dart').readAsStringSync().contains('statusStripColor.value = MushafColors.blueDeep'), isTrue);
  });

  // أمر المالك: البطاقات الدعوية بنص الحديث حرفياً، ومصدره ورقمه، و«رواه البخاري ومسلم» إن كان فيهما
  const b = 'حدثنا فلان قَالَ سَمِعْتُ النَّبِيَّ صلى الله عليه وسلم يَقُولُ \u200f "\u200f مَنْ صَامَ يَوْمًا فِي سَبِيلِ اللَّهِ بَعَّدَ اللَّهُ وَجْهَهُ عَنِ النَّارِ سَبْعِينَ خَرِيفًا \u200f"\u200f\u200f.\u200f';
  const m = 'حدثني فلان يَقُولُ \u200f "\u200f مَنْ صَامَ يَوْمًا فِي سَبِيلِ اللَّهِ بَاعَدَ اللَّهُ وَجْهَهُ عَنِ النَّارِ سَبْعِينَ خَرِيفًا \u200f"\u200f \u200f.\u200f';
  test('قول النبي ﷺ يُستخرج حرفياً بين «»', () {
    expect(prophetWords(b), '«مَنْ صَامَ يَوْمًا فِي سَبِيلِ اللَّهِ بَعَّدَ اللَّهُ وَجْهَهُ عَنِ النَّارِ سَبْعِينَ خَرِيفًا»');
    expect(prophetWords('قال فلان كذا'), isNull);
  });
  test('الألوان: أسود ثم أحمر ثم أخضر في الآخر، والنص لا يتغيّر', () {
    final p = colorize(prophetWords(b)!);
    expect(p.first.color, cardBlack);
    expect(p.any((x) => x.color == cardRed), isTrue);
    expect(p.last.color, cardGreen);
    expect(p.map((x) => x.text).join(), prophetWords(b));
  });
  test('حديث في الصحيحين: رواه البخاري ومسلم', () async {
    String c(String x) => x.replaceAll('\u200f', '');
    LocalSixBooks.useForTest(jsonEncode({'h': [['bukhari', '2840', c(b), []], ['muslim', '2713', c(m), []], ['muslim', '1', '«إنما الأعمال بالنيات»', []]]}));
    final h = SixHadith('bukhari', 'صحيح البخاري', '2840', b.replaceAll('\u200f', ''), const []);
    final t = await twinInOtherSahih(h);
    expect(t?.number, '2713');
    expect(sourceLine(h, t), startsWith('رواه البخاري ٢٨٤٠ ومسلم'));
  });
  test('البطاقات في صفحة المزيد وخطها في pubspec', () {
    expect(File('lib/screens/tools.dart').readAsStringSync().contains('DawahCardsScreen'), isTrue);
    expect(File('pubspec.yaml').readAsStringSync().contains('family: CardFont'), isTrue);
    expect(File('assets/fonts/Lalezar-Regular.ttf').existsSync(), isTrue);
  });
}
