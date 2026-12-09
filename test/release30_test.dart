import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// الإصدار ٣٠ — فتوى الشيخ وحيد بالي (هل تجب البسملة قبل آية الكرسي؟)، واختيار المالك (٩ ديسمبر):
/// تبقى الاستعاذة قبل آية الكرسي (مستحبة لمن بدأ من وسط السورة، بلا كراهة)،
/// وتحتها سطر: «ويجوز أن يقول: بسم الله الرحمن الرحيم ثم يقرأ آية الكرسي».
void main() {
  test('آية الكرسي في أذكار الصباح والمساء: الاستعاذة، وتحتها جواز البسملة من فتوى الشيخ', () {
    final all = jsonDecode(File('assets/data/adhkar.json').readAsStringSync()) as List;
    final cat = all.firstWhere((c) => c['category'] == 'أذكار الصباح والمساء');
    final first = (cat['array'] as List).first as Map;
    expect((first['text'] as String).contains('عُوذُ'), isTrue);
    expect(first['note'], contains('بسم الله الرحمن الرحيم ثم يقرأ آية الكرسي'));
    expect(first['note'], contains('الشيخ وحيد بالي'));
    final screen = File('lib/screens/adhan_adhkar.dart').readAsStringSync();
    expect(screen.contains("x['note'] as String?") && screen.contains('c.items[i].note'), isTrue);
  });
}
