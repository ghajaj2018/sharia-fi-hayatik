import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/data/six_books.dart';
import 'package:sharia_fi_hayatik/logic/dawah_card.dart';
import 'package:sharia_fi_hayatik/logic/smart_search.dart';

/// الإصدار ٥٧: فلترة الصلة في البحث الذكي (فيديو الشيخ وحيد ٢١ ديسمبر: «فضل إكرام الجار»
/// أظهر «الجارية» و«الجارود» و«الجوار في البحر»).
void main() {
  final topics = [
    for (final t in (jsonDecode(File('assets/smart/topics.json').readAsStringSync()) as Map<String, dynamic>)['topics'] as List)
      SmartTopic.fromJson(t as Map<String, dynamic>)
  ];

  test('«جار» كلمةً: تطابق «جاره» و«والجار»، ولا تطابق «الجارية» ولا «الجارود»', () {
    expect(countWord(' فليكرم جاره ', 'جار'), 1);
    expect(countWord(' والجار ذي القربي ', 'جار'), 1);
    expect(countWord(' مجيء الجاريه ', 'جار'), 0);
    expect(countWord(' عن الجارود ', 'جار'), 0);
    expect(looseWord(' حملناكم في الجاريه ', 'جار'), 0);
    expect(looseWord(' الاحسان الي الجار ', 'جار'), 1);
  });

  test('«فضل إكرام الجار» يُفهم «حقوق الجار»، والبوابة كلمة «جار»', () {
    final t = detectTopics('فضل إكرام الجار', topics);
    expect(t.map((x) => x.id), contains('jar'));
    final g = topicGate(t.where((x) => x.id == 'jar').toList());
    expect(g, contains('جار'));
    expect(aboutTopicText(' من كان يؤمن بالله واليوم الاخر فليكرم جاره ', g), isTrue);
    expect(aboutTopicText(' نهي ان يشرب الرجل قاءما قال قتاده عن الجارود ', g), isFalse);
    expect(aboutTopicText(' انا لما طغي الماء حملناكم في الجاريه ', g, ayah: true), isFalse);
  });

  test('أحاديث «فضل إكرام الجار» كلها عن الجار', () {
    final all = LocalSixBooks.parse(File('assets/data/six_books.json').readAsStringSync());
    final meta = [for (final x in all) if (smartGradeOk(x.$1, x.$4)) x];
    final texts = [for (final x in meta) ' ${smartNorm(x.$5)} '];
    final sahih = [for (final x in meta) x.$1 == 'bukhari' || x.$1 == 'muslim'];
    final tops = detectTopics('فضل إكرام الجار', topics);
    final terms = <String, double>{for (final w in hadithWords('فضل إكرام الجار')) w: 1.0};
    for (final t in tops) {
      for (final x in t.terms) {
        terms.putIfAbsent(x, () => 0.8);
      }
    }
    final gate = topicGate(tops);
    final got = [for (final i in rankHadithTexts(texts, sahih, terms, limit: 20)) if (aboutTopicText(texts[i], gate)) i].take(5).toList();
    expect(got, isNotEmpty);
    for (final i in got) {
      expect(countWord(texts[i], 'جار'), greaterThan(0), reason: '${meta[i].$1} ${meta[i].$2}');
    }
  });

  // ملاحظات المالك على البطاقات الدعوية (٢١ ديسمبر ٢١:٣٥ و٢٢:٠٠)
  test('بحث البطاقات في الآيات: «الجار» تجد النساء ٣٦ ولا تجد «الجارية»', () {
    final q = [for (final x in jsonDecode(File('assets/data/quran.json').readAsStringSync()) as List) x as List<dynamic>];
    final norm = [for (final r in q) ' ${smartNorm('${r[4]}')} '];
    final got = searchAyatForCards(q, norm, 'الجار');
    expect(got.any((x) => x.$1 == 4 && x.$2 == 36), isTrue);
    expect(got.any((x) => x.$1 == 69 && x.$2 == 11), isFalse);
    expect(searchAyatForCards(q, norm, 'إنما المؤمنون إخوة').any((x) => x.$1 == 49 && x.$2 == 10), isTrue);
    expect(searchAyatForCards(q, norm, ''), isEmpty);
    expect(ayahCardWords(' نص '), '﴿نص﴾');
  });

  test('الخط الأساسي كما هو، وخطوط وبراويز يختار منها المستخدم', () {
    expect(cardFonts.first.$1, cardFontFamily);
    expect(cardFonts.length, greaterThanOrEqualTo(5));
    final pub = File('pubspec.yaml').readAsStringSync();
    for (final (f, _) in cardFonts) {
      expect(pub.contains('family: $f'), isTrue, reason: f);
    }
    for (final f in ['Almarai-ExtraBold', 'IBMPlexSansArabic-Bold', 'Amiri-Bold', 'ArefRuqaa-Bold', 'Lalezar-Regular']) {
      expect(File('assets/fonts/$f.ttf').existsSync(), isTrue, reason: f);
    }
    expect(cardFrames.length, greaterThanOrEqualTo(5));
    expect(cardFrames.first, 'بلا برواز');
    expect(cardDefaultFrame, greaterThan(0));
    final scr = File('lib/screens/dawah_cards.dart').readAsStringSync();
    expect(scr.contains("'الآيات القرآنية'"), isTrue);
    expect(scr.contains('IslamicFramePainter'), isTrue);
  });

  test('براويز المالك (٢٢ ديسمبر): ست صور تُضاف إلى البراويز', () {
    expect(cardFrames.length, cardImageFrameStart + cardImageFrames.length);
    for (var i = 0; i < cardFrames.length; i++) {
      final a = cardFrameAsset(i);
      expect(a == null, i < cardImageFrameStart);
      if (a != null) expect(File(a).existsSync(), isTrue, reason: a);
    }
    expect(File('pubspec.yaml').readAsStringSync().contains('- assets/frames/'), isTrue);
  });
}
