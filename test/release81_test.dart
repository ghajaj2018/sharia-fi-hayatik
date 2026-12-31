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
    expect(Adhan.wakeKeys.first, 'qiyam');
    expect(Adhan.wakeKeys, contains('jumuah'));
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
  test('أمر الشيخ: قيام الليل والجمعة بساعة يضبطها المستخدم، والبقية تعمل للجميع', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    expect(Adhan.wakeOn(p, 'suhoor'), isFalse);
    for (final k in ['fajr', 'dhuhr', 'asr']) expect(Adhan.wakeOn(p, k), isTrue, reason: k);
    expect(Adhan.wakeOn(p, 'qiyam'), isFalse);
    expect(Adhan.wakeOn(p, 'jumuah'), isFalse);
    expect(Adhan.wakeMin(p, 'qiyam'), 180);
    await p.setInt('wake_qiyam_min', 150);
    expect(Adhan.wakeMin(p, 'qiyam'), 150);
    await p.setBool('wake_dhuhr', false);
    expect(Adhan.wakeOn(p, 'dhuhr'), isFalse);
    expect(Adhan.wakeOn(p, 'asr'), isTrue);
    expect(Adhan.qiyamWakeBody, contains('البخاري ١١٤٥'));
    final src = File('lib/screens/waheed_audio.dart').readAsStringSync();
    expect(src.contains("wake_\${k}_time"), isTrue);
  });
  test('أمر الشيخ وحيد ٣١ ديسمبر: لا نسخ لكتاب الشرح كاملاً، بل حديث أو شرح حديث', () {
    final src = File('lib/screens/bukhari_sharh.dart').readAsStringSync();
    expect(src.contains('المادة كاملة'), isFalse);
    expect(src.contains("'نسخ متن الحديث فقط'"), isTrue);
    expect(src.contains("'نسخ شرح الحديث'"), isTrue);
  });
  test('أمر الشيخ وحيد ٣١ ديسمبر ٦:٤٤ ص: زر النسخ ينسخ الآية وتفسيرها', () {
    final src = File('lib/screens/quran.dart').readAsStringSync();
    expect(src.contains("'نسخ الآية وتفسيرها'"), isTrue);
    expect(src.contains(r"cp('$text $ref$tf'"), isTrue);
  });
  test('أمر المالك ٣١ ديسمبر: «قيّم التطبيق» في الإعدادات', () {
    final src = File('lib/screens/settings.dart').readAsStringSync();
    expect(src.contains("'قيّم التطبيق'"), isTrue);
    expect(src.contains("Key('rateStar\$i')"), isTrue);
    expect(src.contains("Key('rateSend')"), isTrue);
  });
}
