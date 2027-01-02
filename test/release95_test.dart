// أوامر المالك (٢ يناير ٢٠٢٧): ملصقات مصوّرة للعمرة والحج والزيارة والوضوء والصلاة، والمصوّرات، وأدعية الحج والعمرة
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('كل درس من الخمسة يبدأ بملصقه المصوّر، والصور موجودة ومضمّنة', () {
    final d = jsonDecode(File('assets/learn/lessons.json').readAsStringSync()) as List;
    final first = {for (final l in d) l['id']: (l['sections'] as List).first};
    for (final id in ['wudu', 'salah', 'umrah', 'hajj', 'madinah']) {
      expect(first[id]['k'], 'image', reason: id);
      expect((first[id]['items'] as List).first, 'assets/learn/posters/$id.jpg');
    }
    for (final l in d) {
      for (final s in l['sections'] as List) {
        if (s['k'] != 'image') continue;
        for (final a in s['items'] as List) {
          expect(File(a as String).existsSync(), isTrue, reason: a);
        }
      }
    }
    final pub = File('pubspec.yaml').readAsStringSync();
    expect(pub.contains('- assets/learn/posters/'), isTrue);
    expect(pub.contains('- assets/learn/maps/'), isTrue);
    expect(File('lib/screens/learn.dart').readAsStringSync().contains("case 'image':"), isTrue);
  });
}
