import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// الإصدار ٣٠ — ملاحظة الشيخ وحيد بالي (٩ ديسمبر): في أذكار الصباح والمساء
/// المستحب «بسم الله الرحمن الرحيم» ثم آية الكرسي، لا الاستعاذة.
void main() {
  test('آية الكرسي في أذكار الصباح والمساء تبدأ بالبسملة', () {
    final all = jsonDecode(File('assets/data/adhkar.json').readAsStringSync()) as List;
    final cat = all.firstWhere((c) => c['category'] == 'أذكار الصباح والمساء');
    final first = (cat['array'] as List).first['text'] as String;
    expect(first.startsWith('بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ ﴿اللَّهُ لاَ إِلَهَ'), isTrue);
    expect(File('assets/data/adhkar.json').readAsStringSync().contains('أَعُوذُ بِاللَّهِ مِنَ الشَّيطَانِ الرَّجِيمِ'), isFalse);
  });
}
