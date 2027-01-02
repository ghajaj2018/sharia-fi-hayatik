import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

/// دروس «تعلّم» و«الحج والعمرة»: كل الدروس المطلوبة موجودة، وكل قسم صالح.
void main() {
  final d = jsonDecode(File('assets/learn/lessons.json').readAsStringSync()) as List;
  test('الدروس الستة', () {
    final ids = {for (final l in d) l['id']};
    expect(ids, containsAll(['wudu', 'fatiha', 'salah', 'umrah', 'hajj', 'madinah']));
    expect(d.where((l) => l['hub'] == 'learn').length, 3);
    expect(d.where((l) => l['hub'] == 'hajj').length, 3);
  });
  test('أقسام صالحة', () {
    for (final l in d) {
      for (final s in l['sections'] as List) {
        expect(['text', 'list', 'steps', 'dua', 'warn', 'fatiha', 'image'], contains(s['k']), reason: '${l['id']}: ${s['t']}');
        if (s['k'] != 'fatiha') expect((s['items'] as List).isNotEmpty, isTrue, reason: '${l['id']}: ${s['t']}');
        if (s['k'] == 'dua') {
          for (final x in s['items'] as List) {
            expect((x['text'] as String).isNotEmpty, isTrue);
          }
        }
      }
    }
  });
  test('أركان الصلاة ١٤ وواجباتها ٨ وشروطها ٩', () {
    final sal = d.firstWhere((l) => l['id'] == 'salah')['sections'] as List;
    int n(String p) => (sal.firstWhere((s) => (s['t'] as String).startsWith(p))['items'] as List).length;
    expect(n('أركان'), 14);
    expect(n('واجبات'), 8);
    expect(n('شروط'), 9);
  });
  test('الوضوء فيه النواقض والأخطاء', () {
    final w = (d.firstWhere((l) => l['id'] == 'wudu')['sections'] as List).map((s) => s['t'] as String).join('|');
    expect(w, contains('نواقض'));
    expect(w, contains('أخطاء'));
  });
}
