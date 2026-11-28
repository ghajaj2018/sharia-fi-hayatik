import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/logic/zakat.dart';
import 'package:sharia_fi_hayatik/util/arabic.dart';
import 'package:sharia_fi_hayatik/logic/prayer.dart';
import 'package:sharia_fi_hayatik/data/quran_remote.dart';

void main() {
  prayerTests();
  quranRemoteTests();
  group('الزكاة', () {
    test('مال فوق النصاب وحال عليه الحول', () {
      final r = calculateZakat(const ZakatInput(goldPricePerGram: 300, cash: 10000, goods: 30000, receivables: 5000, debts: 5000));
      expect(r.status, ZakatStatus.due);
      expect(r.net, 40000);
      expect(r.nisab, 25500);
      expect(r.due, 1000);
    });
    test('دون النصاب', () {
      final r = calculateZakat(const ZakatInput(goldPricePerGram: 300, cash: 20000));
      expect(r.status, ZakatStatus.belowNisab);
      expect(r.due, 0);
    });
    test('لم يحل الحول', () {
      final r = calculateZakat(const ZakatInput(goldPricePerGram: 300, cash: 100000, hawlPassed: false));
      expect(r.status, ZakatStatus.hawlNotPassed);
    });
    test('بدون سعر الذهب', () {
      expect(calculateZakat(const ZakatInput(goldPricePerGram: 0, cash: 100000)).status, ZakatStatus.needPrice);
    });
  });

  group('توحيد النص العربي', () {
    test('حذف التشكيل وتوحيد الهمزات', () {
      expect(normalizeArabic('الصَّلَاةَ إِنَّ ٱللَّهَ'), 'الصلاه ان الله');
    });
    test('الأرقام العربية في الإدخال', () {
      expect(parseNumber('١٢٬٥٠٠'), 12500);
      expect(parseNumber('abc'), 0);
    });
  });
}

// مواقيت الرياض 25 نوفمبر 2026 (أم القرى): تطابق ما حسبته نسخة الويب
// الفجر 4:54، الشروق 6:16، الظهر 11:41، العصر 2:43، المغرب 5:04، العشاء 6:34
void prayerTests() {
  test('مواقيت الرياض', () {
    final p = prayerTimes(DateTime(2026, 11, 25), 24.7136, 46.6753, 3, 'umm');
    String hm(double h) { final m = (h * 60).round(); return '${m ~/ 60}:${(m % 60).toString().padLeft(2, '0')}'; }
    expect(hm(p['fajr']!), '4:54');
    expect(hm(p['dhuhr']!), '11:41');
    expect(hm(p['maghrib']!), '17:04');
    expect(hm(p['isha']!), '18:34');
  });
  test('قبلة الرياض', () => expect(qiblaDegrees(24.7136, 46.6753).round(), 244));
}

void quranRemoteTests() {
  test('حذف البسملة من أول آية في السورة', () {
    expect(QuranRemote.stripBasmala(2, 1, 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ الٓمٓ'), 'الٓمٓ');
    expect(QuranRemote.stripBasmala(1, 1, 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ'), 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ');
    expect(QuranRemote.stripBasmala(96, 1, 'ٱقْرَأْ بِٱسْمِ رَبِّكَ ٱلَّذِى خَلَقَ'), 'ٱقْرَأْ بِٱسْمِ رَبِّكَ ٱلَّذِى خَلَقَ');
    expect(QuranRemote.stripBasmala(2, 2, 'ذَٰلِكَ ٱلْكِتَٰبُ'), 'ذَٰلِكَ ٱلْكِتَٰبُ');
  });
}
