import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/data/six_books.dart';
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
}
