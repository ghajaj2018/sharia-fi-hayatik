// أمر المالك (٣١ ديسمبر ٨:٤٤ ص): «اريد صوت رجل قراءة عربية فصحى وتعمل اختبارات لكل ذكر جميع الأوقات التي فيها تنبيهات».
// لكل عبارة ثابتة تُنطق في التنبيهات ملف مسجَّل بصوت رجل فصيح، اسمه من بصمة النص (كما في AdhanPlayer.clipFor).
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/logic/adhan.dart';

String clip(String t) => 'say_${md5.convert(utf8.encode(t)).toString().substring(0, 12)}';

void main() {
  final all = Adhan.spokenPhrases();
  test('العبارات المنطوقة: الصلوات الخمس والجمعة والشروق والضحى وقيام الليل والتذكيرات والأذكار', () {
    Directory('build').createSync(recursive: true);
    File('build/phrases.txt').writeAsStringSync(all.join('\n'));
    expect(all.length, 5 + 4 + Adhan.reminders.length + Adhan.dhikrChoices.length);
    for (final k in Adhan.prayers) {
      expect(all, contains(Adhan.fusha('الآن حان وقت صلاة ${Adhan.prayerAr[k]}')));
    }
    for (final d in Adhan.dhikrChoices) {
      expect(all, contains(d.$2));
    }
  });
  test('لكل عبارة ملف صوت مسجَّل في التطبيق', () {
    if (Platform.environment['SKIP_VOICE_FILES'] == '1') return;
    final missing = [for (final t in all) if (!File('android_extra/res/raw/${clip(t)}.mp3').existsSync()) t];
    expect(missing, isEmpty, reason: 'عبارات بلا تسجيل: $missing');
  });
}
