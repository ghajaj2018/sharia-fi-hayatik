import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/data/six_books.dart';
import 'package:sharia_fi_hayatik/logic/dawah_card.dart';
import 'package:sharia_fi_hayatik/logic/dorar.dart';
import 'package:sharia_fi_hayatik/screens/hadith_finder.dart';
import 'package:sharia_fi_hayatik/util/arabic.dart';
import 'package:sharia_fi_hayatik/screens/six_books.dart' show listGrade;
import 'package:sharia_fi_hayatik/screens/smart_search.dart' show hadithShape, looksLikeHadith;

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
    expect(File('assets/fonts/Almarai-ExtraBold.ttf').existsSync(), isTrue);
  });

  // أوامر الشيخ وحيد: ترتيب البحث، ونص «رواه …»، والحكم والشرح من الدرر كما هما
  test('ترتيب الكتب السبعة كما في الأمر', () {
    expect(finderOrder.map((b) => b.$3).toList(), ['البخاري', 'مسلم', 'أبو داود', 'النسائي', 'ابن ماجه', 'أحمد', 'الدارمي']);
  });
  test('رواه البخاري ومسلم، ورواه أبو داود', () {
    expect(rawahuLine([const FoundHadith('bukhari', 'البخاري', 't', '2840'), const FoundHadith('muslim', 'مسلم', 't', '1')]), startsWith('رواه البخاري (٢٨٤٠) ومسلم'));
    expect(rawahuLine([const FoundHadith('abudawud', 'أبو داود', 't', '12')]), 'رواه أبو داود (١٢)');
  });
  test('قراءة نتائج الدرر وأحكامها', () {
    final hits = parseDorarSearch(File('test/fixtures/dorar_search.html').readAsStringSync());
    expect(hits.length, greaterThanOrEqualTo(4));
    final alb = hits.firstWhere((h) => h.muhaddith == 'الألباني');
    expect(alb.verdict, 'صحيح لغيره');
    expect(alb.source, 'صحيح الترغيب');
    expect(alb.rawi, 'عمرو بن عبسة');
    expect(hits.any((h) => h.sharhId == '10018'), isTrue);
    expect(gradesFor(hits, ['صحيح الترغيب']).first.muhaddith, 'الألباني');
  });
  test('قراءة الشرح من صفحة الدرر', () {
    final t = parseDorarSharh(File('test/fixtures/dorar_sharh.html').readAsStringSync())!;
    expect(normalizeArabic(t), startsWith(normalizeArabic('أمر الله عز وجل بالصيام')));
    expect(normalizeArabic(t), contains(normalizeArabic('الحث والترغيب على صيام التطوع')));
    expect(t.contains('الراوي'), isFalse);
  });
  test('البحث عن حديث في صفحة المزيد', () {
    // ثم صار بحثاً ذكياً واحداً (اقتراح الشيخ وحيد ٢١ ديسمبر): لا بطاقة منفصلة
    expect(File('lib/screens/home.dart').readAsStringSync().contains('_FinderCard'), isFalse);
    expect(File('lib/screens/tools.dart').readAsStringSync().contains("'البحث عن حديث'"), isFalse);
  });

  // أمر الشيخ وحيد (المجموعة الثانية): «حياء» لا تطابق «إحياء»
  test('البحث بالكلمة لا بالحروف', () async {
    LocalSixBooks.useForTest(jsonEncode({'h': [['bukhari', '1', 'من احيا ارضا ميتة فهي له', []], ['bukhari', '2', 'الحياء شعبة من الايمان', []], ['muslim', '3', 'والحياء خير كله', []]]}));
    final r = await LocalSixBooks.search('الحياء');
    expect(r.map((h) => h.number).toList(), ['2', '3']);
    final r2 = await LocalSixBooks.search('حياء');
    expect(r2.map((h) => h.number).toSet(), {'2', '3'});
  });
  test('عبارات الشيخ في البحث عن حديث', () {
    final f = File('lib/screens/hadith_finder.dart').readAsStringSync();
    for (final t in ['جارٍ البحث في', 'جارٍ التحقق من درجة الحديث...', 'كيف تريد شرح الحديث؟', '١. شرح علمي', '٢. شرح إيماني', 'جارٍ إعداد الشرح...', 'انتهى الشرح، وهو في الطريق إليك...']) {
      expect(f.contains(t), isTrue, reason: t);
    }
    expect(File('lib/screens/search.dart').readAsStringSync().contains('ابحث عنه حديثاً بترتيب الشيخ وحيد'), isTrue);
  });

  // تقرير المتابعة (٢١ ديسمبر) وأمر المالك بإيقاف البطاقات بالخط الحالي
  test('البطاقات تجربةً بخط «المراعي» حتى يصل خط الجزيرة', () {
    expect(cardsEnabled, isTrue);
    expect(File('pubspec.yaml').readAsStringSync().contains('assets/fonts/Almarai-ExtraBold.ttf'), isTrue);
    expect(File('lib/screens/tools.dart').readAsStringSync().contains('if (cardsEnabled)'), isTrue);
  });
  test('بطاقة المعاينة: درجة مختصرة', () {
    expect(listGrade(SixHadith('bukhari', 'صحيح البخاري', '1', 't', const []))!.$1, 'صحيح');
    expect(listGrade(SixHadith('abudawud', 'سنن أبي داود', '1', 't', const [('Al-Albani', 'Daif')]))!, ('ضعيف', false));
    expect(listGrade(SixHadith('abudawud', 'سنن أبي داود', '1', 't', const [('Al-Albani', 'Hasan')]))!, ('حسن', true));
    expect(listGrade(SixHadith('nasai', 'سنن النسائي', '1', 't', const [])), isNull);
  });
  test('متن موسوعة الشيخ بين «»', () {
    expect(matnWords('حدثنا فلان قال: «إِنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ».'), '«إِنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ»');
    expect(matnWords('بلا علامات'), isNull);
  });
  test('شريط القراءة الهادئ: أربعة أزرار', () {
    final s = File('lib/screens/bukhari_sharh.dart').readAsStringSync();
    for (final t in ["'الخط والتشكيل'", "'مشاركة'", "'المزيد'", "'مشاركة كنص'", "'مشاركة كصورة'"]) {
      expect(s.contains(t), isTrue, reason: t);
    }
    expect(s.contains("label: const Text('نسخ المتن')"), isFalse);
  });

  // اقتراح الشيخ وحيد: بحث ذكي واحد يعرف الحديث من السؤال
  test('شكل نص الحديث لا السؤال', () {
    expect(hadithShape('إنما الأعمال بالنيات'), isTrue);
    expect(hadithShape('ما علاج الهم؟'), isFalse);
    expect(hadithShape('أنا مهموم وأشعر بضيق شديد'), isFalse);
    expect(hadithShape('الحياء'), isFalse);
  });
  test('يُعرف الحديث بوجود عبارته في الكتب', () async {
    LocalSixBooks.useForTest(jsonEncode({'h': [['bukhari', '1', 'قال رسول الله: "إنما الأعمال بالنيات، وإنما لكل امرئ ما نوى"', []]]}));
    expect(await looksLikeHadith('إنما الأعمال بالنيات'), isTrue);
    expect(await looksLikeHadith('بالنيات وإنما لكل'), isTrue);
    expect(await looksLikeHadith('الصبر على البلاء والمرض'), isFalse);
  });
}
