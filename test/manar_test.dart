import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/data/manar.dart';

void main() {
  test('تفسير منار العاملين يغطي كل آيات القرآن (6236 آية)', () {
    final surahs = jsonDecode(File('assets/data/surahs.json').readAsStringSync()) as List;
    var total = 0;
    for (final x in surahs) {
      final n = x['number'] as int, count = x['ayahCount'] as int;
      final body = File('assets/manar/${n.toString().padLeft(3, '0')}.json').readAsStringSync();
      expect(Manar.apply(n, body), isTrue, reason: 'سورة $n');
      for (var a = 1; a <= count; a++) {
        final t = Manar.forAyah(n, a);
        expect(t, isNotNull, reason: 'سورة $n آية $a');
        expect(t!.tafsir.isNotEmpty && t.message.isNotEmpty && t.applications.isNotEmpty, isTrue, reason: 'سورة $n آية $a');
      }
      total += count;
    }
    expect(total, 6236);
  });

  test('المقدمة والخاتمة', () {
    expect(Manar.apply(0, File('assets/manar/000.json').readAsStringSync()), isTrue);
    expect(Manar.doc(0).any((b) => b.$2.contains('مَزَايَا')), isTrue);
    expect(Manar.doc(114).any((b) => b.$2.contains('خَاتِمَةُ')), isTrue);
  });

  test('ملف تالف لا يُقبل', () {
    expect(Manar.apply(1, '{"s":2,"u":[]}'), isFalse);
    expect(Manar.apply(1, 'not json'), isFalse);
  });
}
