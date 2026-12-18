import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/logic/places.dart';
import 'package:sharia_fi_hayatik/logic/prayer.dart';

/// الإصدار ٥٢: كل دول العالم ومدنه، كل مكان بتوقيته (أمر المالك ١٨ ديسمبر ٤:٥٤ م).
void main() {
  test('قاعدة دول العالم ومدنه موجودة ومعقولة', () {
    final cs = File('assets/places/countries.tsv').readAsLinesSync().where((l) => l.isNotEmpty).toList();
    final ct = File('assets/places/cities.tsv').readAsLinesSync().where((l) => l.isNotEmpty).toList();
    expect(cs.length, greaterThan(230));
    expect(ct.length, greaterThan(50000));
    for (final l in ct.take(2000)) {
      expect(l.split('\t').length, 9, reason: l);
    }
    // إندونيسيا فيها ثلاثة توقيتات
    final idZones = ct.map((l) => l.split('\t')).where((p) => p[6] == 'id').map((p) => p[7]).toSet();
    expect(idZones, containsAll(['Asia/Jakarta', 'Asia/Makassar', 'Asia/Jayapura']));
    expect(cs.any((l) => l.startsWith('sa\t') && l.contains('السعودية')), isTrue);
  });

  test('توقيت كل مكان مع التوقيت الصيفي', () {
    final w = DateTime.utc(2026, 12, 18, 12);
    final s = DateTime.utc(2026, 7, 1, 12);
    expect(tzOffsetHours('Asia/Jakarta', w), 7);
    expect(tzOffsetHours('Asia/Makassar', w), 8);
    expect(tzOffsetHours('Asia/Jayapura', w), 9);
    expect(tzOffsetHours('America/New_York', w), -5);
    expect(tzOffsetHours('America/New_York', s), -4);
    expect(tzOffsetHours('Asia/Kolkata', w), 5.5);
    expect(tzOffsetHours('Asia/Riyadh', s), 3);
    expect(tzOffsetHours('لا-يوجد', w), isNull);
    expect(cityOffset(cityById('cairo')!, s), 3);
    expect(cityOffset(cityById('riyadh')!, w), 3);
  });

  test('عرض التوقيت والبحث وطريقة الحساب', () {
    expect(gmtLabel(8, true), 'غرينتش +٨');
    expect(gmtLabel(-5, false), 'UTC−5');
    expect(gmtLabel(5.5, true), 'غرينتش +٥:٣٠');
    expect(normalizePlace('المدينة المنوَّرة'), normalizePlace('المدينه المنورة'));
    expect(normalizePlace('إسطنبول'), normalizePlace('اسطنبول'));
    expect(methodForCountry('sa'), 'umm');
    expect(methodForCountry('us'), 'isna');
    expect(methodForCountry('nz'), 'mwl');
    expect(methods.containsKey(methodForCountry('in')), isTrue);
  });
}
