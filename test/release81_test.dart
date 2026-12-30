// أمر المالك (٣٠ ديسمبر ٥:١٨ م): «جميع الرنات ارسالها لي الشيخ وحيد» — رنّات الشيخ ومنبّهات قيام الليل والفجر والظهر والعصر.
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sharia_fi_hayatik/logic/adhan.dart';

void main() {
  test('كل رنّة لها ملف صوت في التطبيق', () {
    for (final m in Adhan.waheedRings) {
      expect(File('android_extra/res/raw/${m.sound}.mp3').existsSync(), isTrue, reason: m.sound);
    }
    expect(Adhan.waheedRings.length, 9);
    expect(Adhan.wakeKeys.first, 'suhoor');
  });
  test('لكل منبّه رنّته الافتراضية ويمكن تغييرها', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    expect(Adhan.wakeRing(p, 'qiyam').id, 'waheed_qiyam');
    expect(Adhan.wakeRing(p, 'suhoor').id, 'waheed_suhoor');
    expect(Adhan.wakeTitleFor('suhoor'), contains('السحور'));
    expect(Adhan.wakeRing(p, 'fajr').id, 'waheed_fajr');
    expect(Adhan.wakeRing(p, 'asr').id, 'waheed_asr');
    expect(Adhan.wakeRing(p, 'dhuhr').id, 'waheed_ring1');
    await p.setString('wake_dhuhr_ring', 'waheed_ring4');
    expect(Adhan.wakeRing(p, 'dhuhr').id, 'waheed_ring4');
    await p.setString('wake_asr_ring', 'غير موجود');
    expect(Adhan.wakeRing(p, 'asr').id, 'waheed_asr');
    expect(Adhan.wakeTitleFor('qiyam'), contains('قيام الليل'));
  });
  test('شاشة المنبّهات بلا «قريباً»', () {
    final src = File('lib/screens/waheed_audio.dart').readAsStringSync();
    expect(src.contains("soon('قيام الليل')"), isFalse);
    expect(src.contains('Adhan.wakeKeys'), isTrue);
  });
}
