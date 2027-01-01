// أمر المالك (٣١ ديسمبر ٨:٤٤ و٨:٤٦ ص): «تعمل اختبارات لكل ذكر جميع الأوقات التي فيها تنبيهات»،
// و«نزل التنبيهات اللي ارسلها الشيخ وحيد بدلا منه» — رنّات الشيخ بدل الناطق الآلي.
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sharia_fi_hayatik/logic/adhan.dart';

void main() {
  test('كل تنبيه يُسمع برنّة من رنّات الشيخ، وقيام الليل برنّته', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    Adhan.loadOpts(p);
    final titles = [
      Adhan.sunriseTitle, Adhan.duhaTitle, Adhan.fridayTitle,
      for (final r in Adhan.reminders) Adhan.remTitle(r.$1, r.$2),
    ];
    // أمر المالك (٣١ ديسمبر ٢:٤٦ م): «نوّع التنبيهات» — الافتراضي منوّع: لكل تنبيه رنّة مختلفة
    expect(Adhan.alertRingId(p), Adhan.alertMixed);
    final sounds = {for (final t in titles) Adhan.alertSoundFor(t)};
    expect(sounds.length >= 3, isTrue, reason: '$sounds'); // المواعظ العامة الثلاث (النداءات الخاصة لأوقاتها وحدها)
    for (final t in titles) {
      expect(File('android_extra/res/raw/${Adhan.alertSoundFor(t)}.mp3').existsSync(), isTrue, reason: t);
    }
    expect(Adhan.alertSoundFor(Adhan.sunriseTitle), 'adhan_waheed_ring2');
    expect({for (var i = 0; i < 8; i++) Adhan.dhikrSoundAt(i)}.length, 3);
    expect(Adhan.alertSoundFor(Adhan.qiyamTitle), 'adhan_waheed_qiyam');
    for (final m in Adhan.ringsFor('')) {
      await p.setString('alert_ring', m.id);
      Adhan.loadOpts(p);
      expect(Adhan.alertSoundFor(Adhan.duhaTitle), m.sound);
      expect(Adhan.dhikrSoundAt(3), m.sound);
    }
    await p.setString('alert_ring', 'غير موجود');
    expect(Adhan.alertRingId(p), Adhan.alertMixed);
  });

  test('لا ناطق آلياً في التنبيهات بعد اليوم', () {
    final src = File('lib/logic/adhan.dart').readAsStringSync();
    expect(src.contains("'say': fusha(title)"), isFalse);
    expect(src.contains("'sound': '', 'say': text"), isFalse);
  });

  // كل ذكر في كل الأوقات: لكل مدة يختارها المستخدم، التذكيرات داخل الساعتين المحددتين، وتتناوب الأذكار كلها
  for (final every in Adhan.dhkEveryChoices) {
    test('تذكير الأذكار كل $every دقيقة: كل ذكر له وقته بين الساعتين', () async {
      SharedPreferences.setMockInitialValues({
        'dhk_on': true,
        'dhk_every': every,
        'dhk_list': [for (final d in Adhan.dhikrChoices) d.$1],
      });
      final p = await SharedPreferences.getInstance();
      final day = DateTime(2027, 1, 2, 0, 1);
      final times = Adhan.dhkTimes(p, day);
      expect(times, isNotEmpty);
      final from = Adhan.dhkFrom(p), to = Adhan.dhkTo(p);
      for (final (at, text) in times) {
        final m = at.hour * 60 + at.minute;
        expect(m >= from && m <= to, isTrue, reason: '$at');
        expect(text.trim(), isNotEmpty);
      }
      for (var i = 1; i < times.length; i++) {
        expect(times[i].$1.isAfter(times[i - 1].$1), isTrue);
      }
      final seen = {for (final t in times) t.$2};
      final want = (to - from) ~/ every + 1 >= Adhan.dhikrChoices.length ? Adhan.dhikrChoices.length : 1;
      expect(seen.length >= want, isTrue, reason: 'كل الأذكار تتناوب: ${seen.length}');
    });
  }
  test('لا نداء آلياً حتى في المواعيد المحفوظة من إصدارات سابقة', () {
    final k = File('android_extra/kotlin/AdhanPlayer.kt').readAsStringSync();
    expect(k.contains('val say = ""'), isTrue);
    expect(k.contains('j.optString("say"'), isFalse);
  });
  test('أمر المالك ٣١ ديسمبر ١١:٢٥ ص: شريط التمرير الجديد (إنهاء وتشغيل والمؤشر، وشريط السرعة)', () {
    final src = File('lib/screens/mushaf_scroll.dart').readAsStringSync();
    for (final k in ["Key('scrollBar')", "Key('scrollSpeed')", "'أسرع'", "'أبطأ'", "'تشغيل'", "'إيقاف'", 'Icons.visibility_off_rounded']) {
      expect(src.contains(k), isTrue, reason: k);
    }
  });
}
