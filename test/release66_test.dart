import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('لوحتا خلاصة الكتاب في صفحة التجويد المصوَّر (أمر المالك ٢٦ ديسمبر ٥:٠٥ م)', () {
    final s = File('lib/screens/tajweed_boards.dart').readAsStringSync();
    expect(s.contains("['g02', '00_1', '00_2']"), isTrue);
    expect(s.contains('خلاصة الكتاب مصوَّرة (٣ لوحات)'), isTrue);
    // لوحات جيمني أول كل باب (أمر المالك ٢٧ ديسمبر ٢:٢٥ ص)
    for (final g in ['g03', 'g04', 'g05', 'g06', 'g07', 'g08', 'g09', 'g10', 'g11', 'g12']) {
      expect(File('assets/tajweed/$g.jpg').existsSync(), isTrue, reason: g);
      expect(s.contains("'$g'"), isTrue, reason: g);
    }
    expect(File('assets/tajweed/00_1.jpg').existsSync(), isTrue);
    expect(File('assets/tajweed/00_2.jpg').existsSync(), isTrue);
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
}
