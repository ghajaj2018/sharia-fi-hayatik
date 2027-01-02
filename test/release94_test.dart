// أمر المالك (٢ يناير ٢٠٢٧، من مراجعة النواقص): «الأذان والتنبيهات على الكمبيوتر»
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/logic/desktop_adhan.dart';

void main() {
  test('الأذان على الكمبيوتر: مؤقّت التطبيق يرفع ما رتّبه الأذان بالأصوات نفسها', () {
    final a = File('lib/logic/adhan.dart').readAsStringSync();
    expect(a.contains('static bool get usable => supported || DesktopAdhan.on;'), isTrue);
    expect(a.contains('DesktopAdhan.setJobs(all)'), isTrue);
    expect(a.contains('class _Notif'), isTrue);
    final d = File('lib/logic/desktop_adhan.dart').readAsStringSync();
    expect(d.contains("Key('desktopAdhanStop')"), isTrue);
    expect(d.contains("'assets/adhan/\$name.mp3'"), isTrue);
    final m = File('lib/main.dart').readAsStringSync();
    expect(m.contains('scaffoldMessengerKey: DesktopAdhan.messenger'), isTrue);
    expect(m.contains('DesktopAdhan.start('), isTrue);
    // مفاتيح الأذان في الصفحات لم تعد معطّلة على الكمبيوتر
    for (final f in ['adhan_adhkar', 'waheed_audio', 'tasbih_settings', 'prayer_settings']) {
      expect(File('lib/screens/$f.dart').readAsStringSync().contains('Adhan.supported'), isFalse, reason: f);
    }
    // الأصوات تُنسخ لنسخة ويندوز، والتشغيل مع بدء ويندوز خيار في المثبّت
    expect(File('.github/workflows/build.yml').readAsStringSync().contains('cp android_extra/res/raw/*.mp3 assets/adhan/'), isTrue);
    expect(File('tools/windows_installer.iss').readAsStringSync().contains('{userstartup}'), isTrue);
  });

  test('المواعيد تُحفظ في المؤقّت (اختبار على غير الكمبيوتر: لا يعمل المؤقّت)', () {
    final n = DesktopAdhan.setJobs([
      {'at': DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch, 'sound': 'adhan_makkah', 'title': 'الآن حان وقت صلاة الظهر'},
      {'title': 'بلا وقت'},
    ]);
    expect(n, 1);
    DesktopAdhan.addText(DateTime.now(), 'تذكير', '');
    expect(DesktopAdhan.count, 2);
    DesktopAdhan.clearText();
    expect(DesktopAdhan.count, 1);
  });
}
