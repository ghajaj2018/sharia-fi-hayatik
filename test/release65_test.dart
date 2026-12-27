import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/screens/tajweed_boards.dart';

void main() {
  test('«البداية في علم التجويد» مصوَّراً: اثنا عشر باباً ولوحاتها موجودة (أمر المالك ٢٦ ديسمبر)', () {
    expect(tajweedChapters.length, 12);
    for (final ch in tajweedChapters) {
      for (final b in ch.boards) {
        expect(File('assets/tajweed/$b.jpg').existsSync(), isTrue, reason: b);
      }
    }
    // بعد أمر المالك (٢٧ ديسمبر ٢:٥٧ ص): لوحة المالك المصحّحة ثم المفصّلة أولاً، ثم ملخّص جيمني
    expect(tajweedChapters[2].boards.take(2).toList(), ['03_1', '03_2'], reason: 'النون الساكنة: لوحة المالك المصحّحة ثم المفصّلة');
    expect(tajweedChapters[6].boards.take(2).toList(), ['07_1', '07_2'], reason: 'مخارج الحروف: لوحة المالك المصحّحة ثم المفصّلة');
    final q = File('lib/screens/quran.dart').readAsStringSync();
    expect(q.contains('TajweedBoardsScreen'), isTrue);
    expect(File('pubspec.yaml').readAsStringSync().contains('assets/tajweed/'), isTrue);
  });
}
