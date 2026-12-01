import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/logic/prayer.dart';

void main() {
  test('كل مدينة لها دولة وطريقة حساب، والأرقام القديمة باقية', () {
    expect(cities.length, greaterThan(100));
    for (final c in cities) {
      expect(countries.any((k) => k.id == c.country), isTrue, reason: c.ar);
      expect(methods.containsKey(c.method), isTrue, reason: c.ar);
    }
    for (final k in countries) {
      expect(cities.any((c) => c.country == k.id), isTrue, reason: k.ar);
    }
    for (final id in ['riyadh', 'makkah', 'madinah', 'jeddah', 'dammam', 'cairo', 'alex', 'dubai', 'kuwait', 'doha']) {
      expect(cityById(id), isNotNull, reason: id);
    }
    expect(cities.map((c) => c.id).toSet().length, cities.length);
  });

  test('أقرب مدينة لإحداثيات', () {
    expect(nearestCity(30.06, 31.25).id, 'cairo');
    expect(nearestCity(21.42, 39.83).id, 'makkah');
    expect(nearestCity(26.30, 43.97).country, 'sa');
  });

  test('التوقيت الصيفي', () {
    final cairo = cityById('cairo')!, london = cityById('gb_london')!, riyadh = cityById('riyadh')!;
    expect(cityOffset(cairo, DateTime(2026, 7, 1)), 3);
    expect(cityOffset(cairo, DateTime(2026, 12, 1)), 2);
    expect(cityOffset(london, DateTime(2026, 7, 1)), 1);
    expect(cityOffset(london, DateTime(2026, 12, 1)), 0);
    expect(cityOffset(riyadh, DateTime(2026, 7, 1)), 3);
  });

  test('مواقيت القاهرة معقولة', () {
    final c = cityById('cairo')!;
    final t = prayerTimes(DateTime(2026, 12, 1), c.lat, c.lng, cityOffset(c, DateTime(2026, 12, 1)), c.method);
    expect(t['fajr']!, inInclusiveRange(4.9, 5.2)); // نحو 5:03
    expect(t['maghrib']!, inInclusiveRange(16.8, 17.1)); // نحو 4:59 م
  });
}
