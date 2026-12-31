import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/logic/adhan.dart';
import 'package:sharia_fi_hayatik/logic/recite_check.dart';

/// الإصدار ٦٤: خصائص ترتيل — «سمّعني وصحّح لي» و«سجل أخطائي» و«ابحث بصوتك» (أمر المالك ٢٤ ديسمبر).
void main() {
  final q = [for (final x in jsonDecode(File('assets/data/quran.json').readAsStringSync()) as List) x as List<dynamic>];
  List<(int, int, String)> ayat(int s, int a, int b) => [for (final r in q) if (r[0] == s && (r[1] as int) >= a && (r[1] as int) <= b) (s, r[1] as int, '${r[4]}')];

  test('رسم المصحف يطابق الكتابة المعتادة', () {
    expect(wordMatches('العالمين', mushafForms('ٱلْعَٰلَمِينَ')), isTrue);
    expect(wordMatches('الرحمن', mushafForms('ٱلرَّحْمَٰنِ')), isTrue);
    expect(wordMatches('الصلاة', mushafForms('ٱلصَّلَوٰةَ')), isTrue);
    expect(wordMatches('نستغفر', mushafForms('نَسْتَعِينُ')), isFalse);
  });

  test('الفاتحة صحيحة كلها', () {
    final ck = ReciteChecker(reciteWords(ayat(1, 2, 7)));
    ck.hear('الحمد لله رب العالمين الرحمن الرحيم مالك يوم الدين', true);
    ck.hear('إياك نعبد وإياك نستعين اهدنا الصراط المستقيم صراط الذين أنعمت عليهم غير المغضوب عليهم ولا الضالين', true);
    expect(ck.done, isTrue);
    expect(ck.mistakes, isEmpty);
  });

  test('كلمة خطأ وكلمة ناقصة، والاستعاذة لا تُعدّ خطأ', () {
    final ck = ReciteChecker(reciteWords(ayat(1, 5, 6)));
    ck.hear('أعوذ بالله من الشيطان الرجيم إياك نعبد وإياك نستغفر اهدنا المستقيم', true);
    final m = ck.mistakes;
    expect(m.length, 2);
    expect(m[0].state, WordState.wrong);
    expect(m[0].heard, 'نستغفر');
    expect(m[1].state, WordState.missing);
    expect(reciteNorm(m[1].shown), 'الصرط');
  });

  test('النتائج الجزئية: آخر كلمة تنتظر', () {
    final ck = ReciteChecker(reciteWords(ayat(112, 1, 1)));
    ck.hear('قل هو', false);
    expect(ck.pos, 1);
    ck.hear('قل هو الله أحد', true);
    expect(ck.done, isTrue);
    expect(ck.mistakes, isEmpty);
  });

  test('ابحث بصوتك يجد آية الكرسي', () {
    final norm = [for (final r in q) quranSearchNorm('${r[4]}')];
    final f = voiceFind(norm, 'الله لا إله إلا هو الحي القيوم لا تأخذه سنة ولا نوم');
    expect(f, isNotEmpty);
    expect((q[f.first][0], q[f.first][1]), (2, 255));
  });

  test('سجل الأخطاء يُحفظ', () {
    final ck = ReciteChecker(reciteWords(ayat(112, 1, 1)));
    ck.hear('قل هو الواحد', true);
    final j = jsonDecode(addMistakes(null, ck.mistakes, DateTime(2026, 12, 24))) as List;
    expect(j, isNotEmpty);
    expect(j.first['s'], 112);
  });

  test('شريط التمرير التلقائي يُسحب ويختفي ويظهر (أمر المالك ٢٤ ديسمبر ٩:١٢ م)', () {
    final m = File('lib/screens/mushaf_scroll.dart').readAsStringSync();
    for (final k in ['onPanUpdate', 'AnimatedOpacity', '_barShift', 'Duration(seconds: 3)']) {
      expect(m.contains(k), isTrue, reason: k);
    }
  });

  test('أوامر المالك ٢٥ ديسمبر: زر «تمرير» عائم، أيقونات بأسمائها، السرعة ١٥، صوت القارئ ثابت، اللغة، قائمة القرآن، البطاقات', () {
    final m = File('lib/screens/mushaf.dart').readAsStringSync();
    for (final k in ["'تمرير'", '_scrollBtn', 'onPanUpdate', "Key('autoScrollBtn')", '_labeled(']) {
      expect(m.contains(k), isTrue, reason: k);
    }
    expect(File('lib/screens/mushaf_scroll.dart').readAsStringSync().contains('.clamp(1, 15)'), isTrue);
    expect(File('lib/logic/recitation.dart').readAsStringSync().contains('setPitch(1.0)'), isTrue);
    final h = File('lib/screens/home.dart').readAsStringSync();
    for (final k in ['_LangButton', "Key('heroToggle')", 'AnimatedOpacity']) {
      expect(h.contains(k), isTrue, reason: k);
    }
    final q = File('lib/screens/quran.dart').readAsStringSync();
    for (final k in ["'القراءة'", "'الاستماع'", "'الحفظ والتسميع'", "'التفسير'"]) {
      expect(q.contains(k), isTrue, reason: k);
    }
    expect(File('lib/screens/dawah_cards.dart').readAsStringSync().contains('اختر موضوعاً'), isTrue);
  });

  test('أمر الشيخ وحيد: التنبيهات «الآن حان وقت…» وتنبيه الضحى', () {
    expect(Adhan.duhaTitle, 'الآن حان وقت صلاة الضحى');
    for (final t in [Adhan.sunriseTitle, Adhan.qiyamTitle, Adhan.fridayTitle, Adhan.remTitle('wird', 'الورد اليومي'), Adhan.remTitle('kahf', 'سورة الكهف')]) {
      expect(t.startsWith('الآن حان وقت'), isTrue, reason: t);
    }
    expect(File('lib/logic/adhan.dart').readAsStringSync().contains("'الآن حان وقت صلاة \${prayerAr[k]}'"), isTrue);
  });

  test('طلب الشيخ وحيد: التنبيهات تُقال بالصوت «الآن حان وقت…»', () {
    final a = File('lib/logic/adhan.dart').readAsStringSync();
    for (final k in ['sayOn', '_speakAt(du, duhaTitle)', '_speakAt(sr, sunriseTitle)', 'alertSoundFor(title)']) {
      expect(a.contains(k), isTrue, reason: k);
    }
    final k = File('android_extra/kotlin/AdhanPlayer.kt').readAsStringSync();
    expect(k.contains('TextToSpeech'), isTrue);
    expect(File('lib/screens/adhan_adhkar.dart').readAsStringSync().contains('رنّة الشيخ وحيد مع التنبيهات'), isTrue);
  });

  test('بطاقتك بنفسك، وشاشة تصميم البطاقة المنظّمة (أوامر المالك ٢٥ ديسمبر ٦:٥٦ م و٧:٠١ م)', () {
    final d = File('lib/screens/dawah_cards.dart').readAsStringSync();
    for (final k in ['اكتب بطاقتك بنفسك', 'own: true', "_toolBtn(0, Icons.text_fields_rounded, 'الخط')", "'البرواز'", "'الألوان'", "'النص'", 'scrollDirection: Axis.horizontal', 'if (header.isNotEmpty)', 'if (source.isNotEmpty)']) {
      expect(d.contains(k), isTrue, reason: k);
    }
    expect(d.contains("const Text('الخط:'"), isFalse, reason: 'لا قوائم طويلة متراكمة');
  });

  test('قسم «التجويد»: كتاب «البداية في علم التجويد» بدل التجويد المصور (أمر المالك ٢٥ ديسمبر ٩:٥٢ م)', () {
    final q = File('lib/screens/quran.dart').readAsStringSync();
    expect(q.contains("'التجويد'"), isTrue);
    expect(q.contains('البداية في علم التجويد'), isTrue);
    expect(q.contains('أيمن سويد'), isFalse);
    final books = File('assets/books/waheed.json').readAsStringSync();
    expect(books.contains('البداية في علم التجويد'), isTrue);
  });
}
