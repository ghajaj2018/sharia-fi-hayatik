import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/logic/extra_texts.dart';

/// الإصدار ٣٤ — أوامر المالك (٩ ديسمبر): التفاسير الأخرى، و«المعاني» (معاني الكلمات + ترجمات المعاني).
void main() {
  test('قائمة التفاسير والترجمات كالنموذج المعتمد', () {
    expect(extraTafsirs.map((x) => x.ar), containsAll(['التفسير الميسر', 'تفسير السعدي', 'تفسير ابن كثير', 'تفسير القرطبي', 'تفسير الطبري', 'تفسير البغوي']));
    expect(extraTranslations.length, 9);
    expect(extraTranslations.first.id, 'en.sahih');
    expect(extraById('ug.saleh')!.rtl, isTrue);
    expect(extraById('fr.hamidullah')!.rtl, isFalse);
    expect(extraGharib.kind, ExtraKind.gharib);
  });

  test('قراءة ردود المصادر', () {
    final spa = ExtraTexts.parseSpa({
      'ayahs': [
        {'surah': 1, 'ayah': 1, 'text': 'نص أول'},
        {'surah': 1, 'ayah': 2, 'text': 'نص ثان'},
        {'surah': 1, 'ayah': 3, 'text': ''},
      ]
    });
    expect(spa, {1: 'نص أول', 2: 'نص ثان'});
    final alq = ExtraTexts.parseAlq({
      'data': {
        'ayahs': [
          {'numberInSurah': 1, 'text': 'In the name of Allah'},
        ]
      }
    });
    expect(alq[1], 'In the name of Allah');
  });

  test('التفسير الإيماني العملي يبقى الأول، والإضافات تحت خلاصة التفسير', () {
    expect(File('lib/screens/extra_texts.dart').readAsStringSync().contains('التفسير الإيماني العملي'), isTrue);
    expect(File('lib/screens/quran.dart').readAsStringSync().contains('ExtraTextsCards(surah: surah, ayah: ayah)'), isTrue);
  });
}
