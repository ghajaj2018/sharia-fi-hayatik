import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/data/six_books.dart';
import 'package:sharia_fi_hayatik/logic/smart_search.dart';

/// اختبارات «البحث الذكي» (طلب المالك ١٤ ديسمبر ٢٠٢٦): يعمل مع القرآن والحديث والعقيدة والفقه،
/// ويجيب عن كل سؤال من نصوص موثوقة بمراجعها.
void main() {
  final topics = [
    for (final t in (jsonDecode(File('assets/smart/topics.json').readAsStringSync()) as Map<String, dynamic>)['topics'] as List)
      SmartTopic.fromJson(t as Map<String, dynamic>)
  ];

  test('خريطة المواضيع: ٥٩ موضوعاً فيها العقيدة والفقه، ولكل موضوع آيات وأحاديث مخرَّجة بدرجتها', () {
    expect(topics.length, greaterThanOrEqualTo(59));
    final ids = {for (final t in topics) t.id};
    for (final id in const ['tawhid', 'shirk', 'asma', 'arkan_iman', 'qadar', 'qiyama', 'sunna', 'wudu_f', 'salah_f', 'siyam', 'hajj', 'zakat_f', 'riba', 'talaq', 'mirath', 'halal', 'libas']) {
      expect(ids, contains(id), reason: id);
    }
    for (final t in topics) {
      expect(t.ayat, isNotEmpty, reason: t.title);
      expect(t.hadith, isNotEmpty, reason: t.title);
      for (final h in t.hadith) {
        expect(h.text.length, greaterThan(20), reason: '${t.title} ${h.n}');
        expect(h.grade, anyOf(contains('صحيح'), contains('حسن')), reason: '${t.title} ${h.bookAr} ${h.n}');
      }
    }
  });

  // ٨٨ سؤالاً في العقيدة والفقه والأخلاق، ولكل سؤال الموضوع الذي يجب أن يُفهم منه
  const cases = <(String, String)>[
    ('ما معنى لا إله إلا الله؟', 'tawhid'),
    ('ما هو التوحيد وأقسامه؟', 'tawhid'),
    ('ما حق الله على العباد؟', 'tawhid'),
    ('ما حكم الحلف بغير الله؟', 'shirk'),
    ('هل الذهاب إلى العرافين شرك؟', 'shirk'),
    ('ما هو الشرك الأكبر؟', 'shirk'),
    ('حكم الذهاب إلى السحرة والكهان', 'shirk'),
    ('ما هي أسماء الله الحسنى؟', 'asma'),
    ('أين الله؟', 'asma'),
    ('هل نؤمن بصفات الله كما جاءت؟', 'asma'),
    ('ما هي أركان الإيمان؟', 'arkan_iman'),
    ('كيف أؤمن بالملائكة؟', 'arkan_iman'),
    ('هل الإنسان مسير أم مخير في القضاء والقدر؟', 'qadar'),
    ('كيف أرضى بالقدر؟', 'qadar'),
    ('ماذا يحدث يوم القيامة؟', 'qiyama'),
    ('ما هي الشفاعة؟', 'qiyama'),
    ('ما هي علامات الساعة؟', 'qiyama'),
    ('كيف أدخل الجنة؟', 'janna'),
    ('صف لي عذاب جهنم', 'janna'),
    ('ما حكم الاحتفال بالمولد النبوي؟', 'sunna'),
    ('ما هي البدعة؟', 'sunna'),
    ('كيف أزيد محبة النبي في قلبي؟', 'nabi'),
    ('ما فضل الصلاة على النبي؟', 'nabi'),
    ('كيف أتخلص من الرياء؟', 'riya'),
    ('ما علامات النفاق؟', 'riya'),
    ('أهمية النية في الأعمال', 'riya'),
    ('ما هي نواقض الوضوء؟', 'wudu_f'),
    ('هل لمس المرأة ينقض الوضوء؟', 'wudu_f'),
    ('حكم المسح على الخفين', 'wudu_f'),
    ('كيف أغتسل من الجنابة؟', 'ghusl'),
    ('متى تصلي الحائض بعد الحيض؟', 'ghusl'),
    ('أحكام النفاس', 'ghusl'),
    ('كيف أتيمم إذا لم أجد الماء؟', 'tayammum'),
    ('كيف أسجد سجود السهو؟', 'salah_f'),
    ('ما هي أركان الصلاة؟', 'salah_f'),
    ('كيف أقضي الصلاة الفائتة؟', 'salah_f'),
    ('فضل صلاة الجماعة', 'salah_f'),
    ('كيف أصلي الوتر؟', 'salah_f'),
    ('ما آداب يوم الجمعة؟', 'jumua'),
    ('هل يجوز الكلام أثناء خطبة الجمعة؟', 'jumua'),
    ('كيف يصلي المسافر؟', 'safar'),
    ('متى يجوز الجمع بين الصلاتين؟', 'safar'),
    ('كيف تكون صلاة الجنازة؟', 'janaiz'),
    ('ماذا أقول في التعزية؟', 'janaiz'),
    ('حكم زيارة القبور', 'janaiz'),
    ('ما نصاب الزكاة؟', 'zakat_f'),
    ('متى تخرج زكاة الفطر؟', 'zakat_f'),
    ('ما هي مصارف الزكاة؟', 'zakat_f'),
    ('كم زكاة الذهب؟', 'zakat_f'),
    ('ما هي مفطرات الصيام؟', 'siyam'),
    ('أكلت ناسيا وأنا صائم', 'siyam'),
    ('فضل ليلة القدر', 'siyam'),
    ('كيف أقضي صيام رمضان؟', 'siyam'),
    ('ما هي أركان الحج؟', 'hajj'),
    ('كيف أؤدي العمرة؟', 'hajj'),
    ('ما محظورات الإحرام؟', 'hajj'),
    ('فضل يوم عرفة', 'hajj'),
    ('ما حكم فوائد البنك؟', 'riba'),
    ('هل البيع بالتقسيط حلال؟', 'riba'),
    ('ما حكم الغش في التجارة؟', 'riba'),
    ('كم عدة المطلقة؟', 'talaq'),
    ('ما حكم الخلع؟', 'talaq'),
    ('هل يصح الزواج بدون ولي؟', 'talaq'),
    ('شروط تعدد الزوجات', 'talaq'),
    ('كيف يقسم الميراث؟', 'mirath'),
    ('ما نصيب الزوجة من الميراث؟', 'mirath'),
    ('حكم الوصية للوارث', 'mirath'),
    ('ما حكم الخمر؟', 'halal'),
    ('هل ذبيحة أهل الكتاب حلال؟', 'halal'),
    ('حكم المخدرات', 'halal'),
    ('ما شروط الحجاب الشرعي؟', 'libas'),
    ('حكم النقاب', 'libas'),
    ('ما حكم لبس الذهب للرجال؟', 'libas'),
    ('حكم الإسبال', 'libas'),
    ('ما كفارة اليمين؟', 'ayman'),
    ('نذرت نذرا ولم أوف به', 'ayman'),
    ('ما شروط الأضحية؟', 'udhiya'),
    ('حكم العقيقة للمولود', 'udhiya'),
    ('كيف أصلي صلاة العيد؟', 'eid'),
    ('ما هي الرقية الشرعية؟', 'ruqya'),
    ('هل التداوي جائز؟', 'ruqya'),
    ('ما حكم تحية المسجد؟', 'masjid'),
    ('ماذا أقول عند سماع الأذان؟', 'masjid'),
    ('أنا مهموم وأشعر بضيق شديد', 'hamm'),
    ('كيف أتحكم في غضبي؟', 'ghadab'),
    ('كيف أبر والدي؟', 'walidain'),
    ('عندي ديون كثيرة', 'rizq'),
    ('كيف أتوب من ذنوبي؟', 'tawba'),
  ];

  test('فهم الموضوع: ${cases.length} سؤالاً في العقيدة والفقه والأخلاق', () {
    final miss = <String>[];
    for (final (q, id) in cases) {
      final got = detectTopics(q, topics).map((t) => t.id).toList();
      if (!got.contains(id)) miss.add('«$q» ← $got (المتوقع $id)');
      expect(got.length, lessThanOrEqualTo(4), reason: 'مواضيع كثيرة لسؤال واحد: «$q» $got');
    }
    expect(miss, isEmpty, reason: miss.join('\n'));
  });

  test('كلمات البحث في الأحاديث: تُحذف السوابق وكلمات نوع السؤال، ولا تُقصّ اللواحق', () {
    expect(hadithWords('ما فضل السواك؟'), ['سواك']);
    expect(hadithWords('ما حكم الوشم؟'), ['وشم']);
    expect(hadithWords('آداب العطاس وتشميت العاطس'), containsAll(['عطاس', 'تشميت', 'عاطس']));
  });

  test('كلمات التفسير لا تشمل «حكم» ونحوها', () {
    expect(ayahWords('ما حكم الوشم؟').contains('حكم'), false);
    expect(ayahWords('ما حكم الوشم؟').isNotEmpty, true);
  });

  test('مطابقة كلمات التفسير: «وشم» لا تطابق «وشمال»، و«حزن» تطابق «يحزنون»', () {
    expect(looseWord(' عن يمين وشمال ', 'وشم'), 0);
    expect(looseWord(' ولا هم يحزنون ', 'حزن'), 1);
    expect(looseWord(' نهى عن الوشم ', 'وشم'), 1);
    expect(looseWord(' والصابرين في البأساء ', 'صابر'), 1);
  });

  test('مطابقة الكلمة في أولها وآخرها: «وشم» لا تطابق «وشمال»', () {
    expect(countWord(' نهي عن الوشم ', 'وشم'), 1);
    expect(countWord(' يمينا وشمالا ', 'وشم'), 0);
    expect(countWord(' فوجدته يستن بسواك بيده ', 'سواك'), 1);
    expect(countWord(' ولا تقربوا مال اليتيم ', 'يتيم'), 1);
  });

  test('درجة الحديث: الصحيحان، وما صحّحه أو حسّنه الألباني فقط', () {
    expect(smartGradeOk('bukhari', const []), isTrue);
    expect(smartGradeOk('tirmidhi', const [('Al-Albani', 'Sahih')]), isTrue);
    expect(smartGradeOk('abudawud', const [('Al-Albani', 'Hasan')]), isTrue);
    expect(smartGradeOk('ibnmajah', const [('Al-Albani', 'Da\'if')]), isFalse);
    expect(smartGradeOk('nasai', const []), isFalse);
    expect(smartGradeAr('tirmidhi', const [('Al-Albani', 'Hasan Sahih')]), contains('حسن صحيح'));
  });

  group('الأحاديث من الكتب الستة كلها', () {
    late List<String> texts;
    late List<bool> sahih;
    late List<(String, String, String, List<(String, String)>, String)> meta;
    setUpAll(() {
      final all = LocalSixBooks.parse(File('assets/data/six_books.json').readAsStringSync());
      meta = [for (final x in all) if (smartGradeOk(x.$1, x.$4)) x];
      texts = [for (final x in meta) ' ${smartNorm(x.$5)} '];
      sahih = [for (final x in meta) x.$1 == 'bukhari' || x.$1 == 'muslim'];
    });

    List<(String, String, String, List<(String, String)>, String)> ask(String q) =>
        [for (final i in rankHadithTexts(texts, sahih, {for (final w in hadithWords(q)) w: 1.0}, limit: 3)) meta[i]];

    test('أكثر من ٣٠ ألف حديث مقبول للبحث', () => expect(texts.length, greaterThan(30000)));

    test('أسئلة ليس لها موضوع في الخريطة يُجاب عنها من الأحاديث نفسها', () {
      const want = <(String, String)>[
        ('ما حكم الوشم؟', 'وشم'),
        ('ما فضل السواك', 'سواك'),
        ('آداب العطاس وتشميت العاطس', 'عاطس'),
        ('حكم الاستئذان قبل دخول البيت', 'استءذان'),
        ('ما حكم اقتناء الكلب؟', 'كلب'),
        ('فضل إماطة الأذى عن الطريق', 'اماطه'),
        ('ما فضل صلة الرحم', 'رحم'),
        ('فضل السلام وإفشائه', 'سلام'),
      ];
      for (final (q, k) in want) {
        final r = ask(q);
        expect(r, isNotEmpty, reason: q);
        expect(smartNorm(r.first.$5), contains(k), reason: '«$q»: ${r.first.$1} ${r.first.$2}');
      }
    });

    test('كل سؤال من أسئلة الاختبار يجد جواباً: موضوعاً مفهوماً أو أحاديث من الكتب الستة', () {
      final empty = <String>[];
      for (final (q, _) in cases) {
        if (detectTopics(q, topics).isEmpty && ask(q).isEmpty) empty.add(q);
      }
      for (final q in const ['ما فضل التبكير إلى المسجد', 'حكم الصلاة في النعل', 'ما يقول إذا لبس ثوبا جديدا', 'فضل عيادة المريض', 'آداب الطعام والشراب']) {
        if (detectTopics(q, topics).isEmpty && ask(q).isEmpty) empty.add(q);
      }
      expect(empty, isEmpty, reason: empty.join('، '));
    });
  });
}
