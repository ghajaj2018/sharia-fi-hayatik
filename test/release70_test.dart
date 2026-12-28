import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sharia_fi_hayatik/logic/adhan.dart';

void main() {
  test('أمر ٢٨ ديسمبر ١:١٤ م: تذكير بالأذكار يتناوب بين الساعتين المختارتين', () async {
    SharedPreferences.setMockInitialValues({'dhk_on': true, 'dhk_every': 60, 'dhk_from': 8 * 60, 'dhk_to': 10 * 60});
    final p = await SharedPreferences.getInstance();
    final l = Adhan.dhkTimes(p, DateTime(2026, 12, 28, 7, 0));
    expect(l.take(3).map((x) => x.$1.hour), [8, 9, 10]);
    expect(l.every((x) => x.$1.hour >= 8 && x.$1.hour <= 10), isTrue);
    expect(l.take(3).map((x) => x.$2).toSet().length, 3); // أذكار مختلفة بالتناوب
    await p.setBool('dhk_on', false);
    expect(Adhan.dhkTimes(p, DateTime(2026, 12, 28, 7, 0)), isEmpty);
  });

  test('إعدادات التسبيح: الأصوات والاهتزاز وزر الإعدادات في المسبحة', () {
    final s = File('lib/screens/tasbih_settings.dart').readAsStringSync();
    for (final w in ['حبّة صوتية', 'تنبيه صوتي عند ٣٣', 'تنبيه صوتي عند ١٠٠', 'تنبيه عند إتمام العدد', 'اهتزاز مع كل تسبيحة', 'اهتزاز عند ٣٣ و١٠٠', 'جرّب التذكير الآن']) {
      expect(s.contains(w), isTrue, reason: w);
    }
    for (final f in ['bead', 'c33', 'c100', 'done']) {
      expect(File('assets/tasbih/$f.wav').existsSync(), isTrue, reason: f);
    }
    expect(File('lib/screens/tasbih.dart').readAsStringSync().contains('TasbihSettingsScreen()'), isTrue);
  });
}
