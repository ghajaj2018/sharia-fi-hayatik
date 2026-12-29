import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/logic/dawah_card.dart';
import 'package:sharia_fi_hayatik/logic/smart_search.dart';

/// الإصدار ٥٨: براويز المالك، وخطوط عريضة أكثر، وألوان النص، ومجال البحث (اقتراح الشيخ وحيد ٢٢ ديسمبر).
void main() {
  test('كل خطوط البطاقة مسجّلة في pubspec وملفاتها موجودة، والأساسي «المراعي»', () {
    expect(cardFonts.first.$1, cardFontFamily);
    expect(cardFonts.length, greaterThanOrEqualTo(14));
    final pub = File('pubspec.yaml').readAsStringSync();
    final fams = RegExp(r'- family: (\w+)\n\s+fonts:\n\s+- asset: (\S+)').allMatches(pub).map((m) => (m[1]!, m[2]!)).toList();
    for (final (f, _) in cardFonts) {
      final hit = fams.where((x) => x.$1 == f);
      expect(hit, isNotEmpty, reason: f);
      expect(File(hit.first.$2).existsSync(), isTrue, reason: hit.first.$2);
    }
  });

  test('ألوان النص: الأول ألوان بطاقات المالك، وكل لون يغيّر البداية والخاتمة', () {
    expect(paletteColor(cardRed, 0), cardRed);
    expect(paletteColor(cardGreen, 0), cardGreen);
    expect(paletteColor(cardBlack, 0), cardBlack);
    expect(paletteColor(cardRed, 1), isNot(cardRed));
    expect(paletteColor(cardGreen, 99), cardPalettes.last.$4);
    final scr = File('lib/screens/dawah_cards.dart').readAsStringSync();
    // أمر المالك ٢٥ ديسمبر ٧:٠١ م: الألوان صارت أيقونة «الألوان» تحت البطاقة
    expect(scr.contains("'الألوان'") && scr.contains(r'cardPalettes[i].$1'), isTrue);
  });

  test('مجالات البحث الذكي كما في اقتراح الشيخ وحيد', () {
    expect(smartScopes, ['الكل', 'القرآن وتفسيره', 'الحديث وشرحه', 'الأخلاق والآداب']);
    final scr = File('lib/screens/smart_search.dart').readAsStringSync();
    // أمر الشيخ وحيد (٢٩ ديسمبر): لا خيارات، فالبحث في الكل مباشرة
    expect(scr.contains('scope ??= 0;'), isTrue);
  });

  test('كل البراويز ظاهرة وبراويز المالك أولاً', () {
    expect(cardFrameOrder.toSet(), {for (var i = 0; i < cardFrames.length; i++) i});
    expect(cardFrameOrder.first, cardImageFrameStart);
    expect(File('lib/screens/dawah_cards.dart').readAsStringSync().contains('for (final i in cardFrameOrder)'), isTrue);
  });
}
