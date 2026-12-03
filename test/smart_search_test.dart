import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/logic/smart_search.dart';

/// البحث الذكي (أمر الشيخ وحيد، المرحلة الثانية): فهم موضوع السؤال، والأحاديث بتخريجها ودرجتها.
void main() {
  final topics = [
    for (final t in (jsonDecode(File('assets/smart/topics.json').readAsStringSync()) as Map<String, dynamic>)['topics'] as List)
      SmartTopic.fromJson(t as Map<String, dynamic>)
  ];
  List<String> ids(String q) => detectTopics(q, topics).map((t) => t.id).toList();

  test('أمثلة الشيخ الأربعة تُفهم مواضيعها', () {
    expect(ids('أشعر بضعف إيماني، وأريد أن أقوي إيماني'), contains('iman'));
    expect(ids('أنا مهموم، وأشعر بضيق شديد، فما علاج الهم؟'), contains('hamm'));
    expect(ids('أريد طريقة صحيحة لتربية أولادي تربية إسلامية'), contains('tarbiya'));
    expect(ids('أنا سريع الغضب ولا أستطيع التحكم في نفسي'), contains('ghadab'));
  });

  test('لا خلط بين المواضيع المتشابهة', () {
    expect(ids('ما فضل الصدق'), isNot(contains('sadaqa')));
    expect(ids('هم يظلمونني'), isNot(contains('hamm')));
    expect(ids('كيف أتعامل مع جاري'), contains('jar'));
  });

  test('كل حديث في خريطة المواضيع بنصه وتخريجه ودرجته، وكل موضوع له آيات', () {
    expect(topics.length, greaterThanOrEqualTo(28));
    for (final t in topics) {
      expect(t.ayat, isNotEmpty, reason: t.id);
      for (final h in t.hadith) {
        expect(h.text.length, greaterThan(20), reason: '${t.id} ${h.n}');
        expect(h.bookAr, isNotEmpty);
        expect(h.grade, anyOf(contains('صحيح'), contains('حسن')), reason: '${t.id} ${h.book} ${h.n}');
      }
    }
  });

  test('الترتيب يقدّم المقطع الذي فيه المصطلح النادر', () {
    final docs = [(1, 1, 1, ' الحمد لله رب العالمين '), (13, 28, 28, ' الذين امنوا وتطمءن قلوبهم بذكر الله الطمانينه '), (2, 2, 2, ' ذلك الكتاب لا ريب فيه ')];
    final r = rankUnits(docs, {'الطمانينه': 1.0, 'ذكر': 0.8});
    expect(r.first, (13, 28, 28));
  });
}
