import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('مصورات التجويد: لوحات الملف المعتمد فقط، بلا جيمني ولا زر خلاصة (أمر المالك ٢٧ ديسمبر ٣:٠٤ ص)', () {
    final s = File('lib/screens/tajweed_boards.dart').readAsStringSync();
    expect(RegExp(r"'g\d\d'").hasMatch(s), isFalse);
    expect(s.contains("Key('tajweedSummary')"), isFalse);
    for (final b in ['01_1', '02_1', '03_1', '03_2', '04_1', '05_1', '06_1', '07_1', '07_2', '08_1', '09_1', '10_1', '10_2', '11_1', '12_1']) {
      expect(s.contains("'$b'"), isTrue, reason: b);
      expect(File('assets/tajweed/$b.jpg').existsSync(), isTrue, reason: b);
    }
  });

  test('القرّاء الجدد والتصحيح بصوت القارئ (أمر المالك ٢٦ ديسمبر ٩:٣٤ م)', () {
    final r = File('lib/logic/recitation.dart').readAsStringSync();
    for (final k in ["'daghistani'", "'badr_turki'", "'haneef'", 'zaki-daghistani/r1/', 'badr-turki/r1/', 'abdulwadood-haneef/r1/']) {
      expect(r.contains(k), isTrue, reason: k);
    }
    final s = File('lib/screens/recite_check.dart').readAsStringSync();
    for (final k in ['القارئ الذي يصحّح لك', 'عند الخطأ: يتوقف ويُسمِعني الآية صحيحة', '_fixNow', 'استمع للصواب', "'recite_fix_by'", 'newSession()']) {
      expect(s.contains(k), isTrue, reason: k);
    }
  });

  test('الوليد الشمسان: ٧١ سورة، والباقي بصوت الحصري (أمر المالك ٢٦ ديسمبر ١٠:٢٦ م)', () {
    final r = File('lib/logic/recitation.dart').readAsStringSync();
    expect(r.contains("'shamsan'"), isTrue);
    expect(r.contains('waleed-shamsan/r1/'), isTrue);
    expect(r.contains('reciterFor(r, x.\$1)'), isTrue);
    final d = File('lib/logic/downloads.dart').readAsStringSync();
    expect(d.contains('if (r.hasSurah(s))'), isTrue);
  });

  test('لوحة أدوات المصحف المصغّرة (أمر المالك ٢٧ ديسمبر ١:٤٤ ص)', () {
    final m = File('lib/screens/mushaf.dart').readAsStringSync();
    expect(m.contains('radius: 15, backgroundColor: const Color(Brand.gold)'), isTrue);
    expect(m.contains('AnimatedSize('), isTrue);
    expect(m.contains('الأيقونات صف منظّم'), isFalse);
  });

  test('بطاقة قنوات الشيخ وحيد في الرئيسية تحت بطاقات دعوية (أمر المالك ٢٧ ديسمبر ٣:٢٧ ص)', () {
    final h = File('lib/screens/home.dart').readAsStringSync();
    final a = h.indexOf('const _DawahCardsCard(),'), b = h.indexOf('const _WaheedChannelsCard(),');
    expect(a > 0 && b > a, isTrue);
    expect(h.contains('WaheedChannelsScreen()'), isTrue);
    // أمر المالك (٢٩ ديسمبر ١١:٠٧ ص)
    expect(h.contains("'قنوات وصوتيات الشيخ وحيد'"), isTrue);
    expect(h.contains('التفسير الناطق • متن صحيح الأذكار • التنبيهات'), isTrue);
  });

  test('صوت رجل في التنبيهات المنطوقة (أمر المالك ٢٧ ديسمبر ١٢:٠٢ م)', () {
    final k = File('android_extra/kotlin/AdhanPlayer.kt').readAsStringSync();
    expect(k.contains('object AdhanVoice'), isTrue);
    expect(k.contains('AdhanVoice.apply(this, t)'), isTrue);
    expect(k.contains('setPitch('), isTrue);
    final m = File('android_extra/kotlin/MainActivity.kt').readAsStringSync();
    for (final c in ['"ttsVoices"', '"ttsSetVoice"', '"ttsTry"']) {
      expect(m.contains(c), isTrue, reason: c);
    }
    final a = File('lib/screens/adhan_adhkar.dart').readAsStringSync();
    expect(a.contains('رنّة الشيخ وحيد مع التنبيهات'), isTrue);
    expect(a.contains('class _VoicePicker'), isFalse); // أُزيل اختيار صوت الناطق (٣١ ديسمبر): لا نداء آلياً
  });
}
