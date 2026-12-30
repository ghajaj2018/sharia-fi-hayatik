import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/logic/adhan.dart';
import 'package:sharia_fi_hayatik/screens/waheed_audio.dart';

void main() {
  test('أمر ٢٩ ديسمبر ١:٠٥ ص: صفحة «صوتيات الشيخ وحيد بالي» بالترتيب المعتمد', () {
    final s = File('lib/screens/waheed_audio.dart').readAsStringSync();
    final a = s.indexOf("'التنبيهات'"), b = s.indexOf("'التفسير الناطق', '\${waheedTafsir"), c = s.indexOf("'متن صحيح الأذكار', '\${waheedAdhkar");
    expect(a > 0 && b > a && c > b, isTrue, reason: 'التنبيهات ثم التفسير الناطق ثم متن صحيح الأذكار');
    for (final w in ['صلاة الفجر', 'قيام الليل', 'استمع للرنّة', 'تنزيل للاستماع دون إنترنت', 'تأخير ١٠ ثوانٍ', 'تقديم ١٠ ثوانٍ', 'السرعة']) {
      // أسماء المنبّهات صارت في adhan.dart (wakeNames) منذ وصول رنّات الشيخ كلها
      expect(s.contains(w) || File('lib/logic/adhan.dart').readAsStringSync().contains(w), isTrue, reason: w);
    }
    expect(waheedTafsir.url, startsWith('https://raw.githubusercontent.com/ghajaj2018/sharia-fi-hayatik/audio/'));
    expect(waheedAdhkar.total, const Duration(minutes: 58, seconds: 53));
    expect(File('android_extra/res/raw/adhan_waheed_fajr.mp3').existsSync(), isTrue);
    expect(Adhan.waheedFajr.sound, 'adhan_waheed_fajr');
    expect(File('lib/screens/waheed_channels.dart').readAsStringSync().contains('WaheedAudioScreen()'), isTrue);
    // إصلاح: أرقام تذكير الأذكار لا تتداخل مع إشعار الصلاة القادمة (7600–7640)
    expect(File('lib/logic/adhan.dart').readAsStringSync().contains('_dhkBase = 7700'), isTrue);
  });
}
