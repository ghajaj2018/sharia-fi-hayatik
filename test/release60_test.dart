import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/data/six_books.dart';
import 'package:sharia_fi_hayatik/logic/dawah_card.dart';
import 'package:sharia_fi_hayatik/logic/recitation.dart';

/// الإصدار ٦٠: البطاقات تجد السورة باسمها، والحديث من الكتب الستة كلها (أمر المالك ٢٢ ديسمبر ٨:٣١ م).
void main() {
  final names = [for (final s in jsonDecode(File('assets/data/surahs.json').readAsStringSync()) as List) '${(s as Map)['name_ar'] ?? s['nameAr'] ?? s['name']}'];

  test('اسم السورة يعطي رقمها', () {
    expect(names.length, 114);
    expect(surahFromQuery('الفاتحة', names), 1);
    expect(surahFromQuery('سورة الفاتحة', names), 1);
    expect(surahFromQuery('سوره الاخلاص', names), 112);
    expect(surahFromQuery('احفظ الله يحفظك', names), isNull);
  });

  test('الفاتحة كاملة في بطاقة واحدة، والبقرة لا', () {
    final q = [for (final x in jsonDecode(File('assets/data/quran.json').readAsStringSync()) as List) x as List<dynamic>];
    final fatiha = [for (final r in q) if (r[0] == 1) (r[1] as int, '${r[4]}')];
    expect(fatiha.length, 7);
    final w = wholeSurahWords(fatiha)!;
    expect(w.startsWith('﴿') && w.endsWith('﴾'), isTrue);
    expect(w.contains('(٧)'), isTrue);
    expect(wholeSurahWords([for (final r in q) if (r[0] == 2) (r[1] as int, '${r[4]}')]), isNull);
  });

  test('«احفظ الله يحفظك» (الترمذي ٢٥١٦) يصلح بطاقة، بحكم الألباني', () {
    final all = LocalSixBooks.parse(File('assets/data/six_books.json').readAsStringSync());
    final x = all.firstWhere((x) => x.$1 == 'tirmidhi' && x.$2 == '2516');
    final h = SixHadith(x.$1, 'جامع الترمذي', x.$2, x.$3, x.$4);
    expect(cardHadithOk(h), isTrue);
    expect(prophetWords(h.matn), isNotNull);
    expect(sourceLine(h, null), contains('قال الألباني'));
  });

  test('«بطاقات دعوية» في الرئيسية (أمر المالك ٢٢ ديسمبر)', () {
    final home = File('lib/screens/home.dart').readAsStringSync();
    expect(home.contains('const _DawahCardsCard()'), isTrue);
    expect(home.contains('go(context, const DawahCardsScreen())'), isTrue);
  });

  test('«الحمد لله رب العالمين» تجد الفاتحة ٢ وتُقدَّم على الأحاديث', () {
    final q = [for (final x in jsonDecode(File('assets/data/quran.json').readAsStringSync()) as List) x as List<dynamic>];
    final norm = [for (final r in q) quranCardNorm('${r[4]}')];
    final got = searchAyatForCards(q, norm, 'الحمد لله رب العالمين', limit: 60);
    final f = got.where((x) => x.$1 == 1 && x.$2 == 2);
    expect(f, isNotEmpty);
    expect(ayahHasPhrase(quranCardNorm(f.first.$3), 'الحمد لله رب العالمين'), isTrue);
    expect(searchAyatForCards(q, norm, 'الرحمن الرحيم').any((x) => x.$1 == 1 && x.$2 == 3), isTrue);
  });

  test('الشيخ أحمد ديبان في قائمة القرّاء (حدر، بأوقات الآيات)', () {
    final r = reciterById('deban');
    expect(r.id, 'deban');
    expect(r.style, RecStyle.hadr);
    expect(r.timed, isTrue);
    expect(surahAudio(r, 1).toString(), 'https://cdn.mp3quran.net/audio/ahmad-deeban/r1/001.mp3');
    expect(reciterMenu(true).any((x) => x.$2 == 'أحمد ديبان'), isTrue);
  });
}
