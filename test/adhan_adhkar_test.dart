import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/logic/adhan.dart';
import 'package:sharia_fi_hayatik/screens/adhan_adhkar.dart';

void main() {
  test('لكل مؤذن ملف صوت داخل التطبيق', () {
    expect(muezzins.length, greaterThanOrEqualTo(15));
    for (final m in muezzins) {
      expect(File('android_extra/res/raw/${m.sound}.mp3').existsSync(), isTrue, reason: m.ar);
    }
    expect(muezzins.where((m) => m.group == 'sa').length, greaterThan(5));
    expect(muezzins.where((m) => m.group == 'eg').length, greaterThan(5));
    expect(muezzinById('غير موجود').id, 'makkah');
  });

  test('الأذكار والأدعية من حصن المسلم', () {
    final all = Adhkar.parse(File('assets/data/adhkar.json').readAsStringSync());
    expect(all.length, 132);
    expect(all.fold<int>(0, (n, c) => n + c.items.length), 267);
    final morning = all.firstWhere((c) => c.id == 1);
    expect(morning.title, 'أذكار الصباح والمساء');
    expect(morning.items.first.audio, startsWith('https://'));
    for (final (id, _, _) in Adhkar.daily) {
      expect(all.any((c) => c.id == id), isTrue, reason: '$id');
    }
  });
}
