import 'dart:math';

/// حساب مواقيت الصلاة فلكياً على الجهاز، دون إنترنت.
/// نفس خوارزمية نسخة الويب، وقد طابقت تقويم أم القرى في الرياض.

class PrayerMethod {
  final String ar, en;
  final double fajr;
  final double? isha; // زاوية العشاء
  final int? ishaMinutes; // أو دقائق بعد المغرب (أم القرى)
  const PrayerMethod(this.ar, this.en, this.fajr, {this.isha, this.ishaMinutes});
}

const methods = <String, PrayerMethod>{
  'umm': PrayerMethod('أم القرى', 'Umm al-Qura', 18.5, ishaMinutes: 90),
  'egypt': PrayerMethod('الهيئة المصرية العامة للمساحة', 'Egyptian Authority', 19.5, isha: 17.5),
  'mwl': PrayerMethod('رابطة العالم الإسلامي', 'Muslim World League', 18, isha: 17),
  'isna': PrayerMethod('أمريكا الشمالية', 'ISNA', 15, isha: 15),
};

class City {
  final String id, ar, en, method;
  final double lat, lng, utc; // فرق التوقيت الشتوي
  final bool egyptDst; // مصر تطبّق التوقيت الصيفي
  const City(this.id, this.ar, this.en, this.lat, this.lng, this.utc, this.method, {this.egyptDst = false});
}

const cities = <City>[
  City('riyadh', 'الرياض', 'Riyadh', 24.7136, 46.6753, 3, 'umm'),
  City('makkah', 'مكة المكرمة', 'Makkah', 21.4225, 39.8262, 3, 'umm'),
  City('madinah', 'المدينة المنورة', 'Madinah', 24.4672, 39.6111, 3, 'umm'),
  City('jeddah', 'جدة', 'Jeddah', 21.5433, 39.1728, 3, 'umm'),
  City('dammam', 'الدمام', 'Dammam', 26.4207, 50.0888, 3, 'umm'),
  City('cairo', 'القاهرة', 'Cairo', 30.0444, 31.2357, 2, 'egypt', egyptDst: true),
  City('alex', 'الإسكندرية', 'Alexandria', 31.2001, 29.9187, 2, 'egypt', egyptDst: true),
  City('dubai', 'دبي', 'Dubai', 25.2048, 55.2708, 4, 'mwl'),
  City('kuwait', 'الكويت', 'Kuwait', 29.3759, 47.9774, 3, 'mwl'),
  City('doha', 'الدوحة', 'Doha', 25.2854, 51.531, 3, 'mwl'),
];

/// التوقيت الصيفي في مصر: من آخر جمعة في أبريل إلى آخر خميس في أكتوبر.
double cityOffset(City c, DateTime d) {
  if (!c.egyptDst) return c.utc;
  DateTime lastWeekday(int month, int weekday) {
    var x = DateTime(d.year, month + 1, 0);
    while (x.weekday != weekday) {
      x = x.subtract(const Duration(days: 1));
    }
    return x;
  }

  final start = lastWeekday(4, DateTime.friday), end = lastWeekday(10, DateTime.thursday);
  return (!d.isBefore(start) && !d.isAfter(end)) ? c.utc + 1 : c.utc;
}

double _rad(double d) => d * pi / 180;
double _deg(double r) => r * 180 / pi;

/// يعيد الساعة المحلية (0..24) لكل وقت.
Map<String, double> prayerTimes(DateTime date, double lat, double lng, double tz, String methodId, {bool ramadan = false}) {
  final m = methods[methodId] ?? methods['mwl']!;
  final y = date.year, mo = date.month, d = date.day;
  final a = (14 - mo) ~/ 12, yy = y + 4800 - a, mm = mo + 12 * a - 3;
  final jd = d + (153 * mm + 2) ~/ 5 + 365 * yy + yy ~/ 4 - yy ~/ 100 + yy ~/ 400 - 32045 - 0.5 - lng / 360;

  (double, double) sun(double j) {
    final dd = j - 2451545;
    final g = _rad((357.529 + 0.98560028 * dd) % 360);
    final q = (280.459 + 0.98564736 * dd) % 360;
    final l = _rad((q + 1.915 * sin(g) + 0.020 * sin(2 * g)) % 360);
    final e = _rad(23.439 - 0.00000036 * dd);
    final ra = _deg(atan2(cos(e) * sin(l), cos(l))) / 15;
    return (asin(sin(e) * sin(l)), q / 15 - ((ra % 24) + 24) % 24);
  }

  (double, double) noonAt(double f) {
    final (dec, eqt) = sun(jd + f);
    var n = 12 - eqt;
    n = n - 24 * ((n - 12) / 24).round();
    return (n, dec);
  }

  double t(double ang, double f) {
    final (_, dec) = noonAt(f);
    final v = (-sin(_rad(ang)) - sin(dec) * sin(_rad(lat))) / (cos(dec) * cos(_rad(lat)));
    return _deg(acos(v.clamp(-1.0, 1.0))) / 15;
  }

  double asrT(double f) {
    final (_, dec) = noonAt(f);
    final ang = -_deg(atan(1 / (1 + tan((_rad(lat) - dec).abs()))));
    return t(ang, f);
  }

  final base = noonAt(.5).$1;
  final raw = <String, double>{
    'fajr': base - t(m.fajr, .2),
    'sunrise': base - t(.833, .25),
    'dhuhr': base + 1 / 60,
    'asr': base + asrT(.6),
    'maghrib': base + t(.833, .75),
  };
  raw['isha'] = m.ishaMinutes != null ? raw['maghrib']! + (ramadan ? 120 : m.ishaMinutes!) / 60 : base + t(m.isha!, .8);
  final off = tz - lng / 15;
  return raw.map((k, v) => MapEntry(k, ((v + off) % 24 + 24) % 24));
}

/// اتجاه القبلة بالدرجات من الشمال باتجاه عقارب الساعة.
double qiblaDegrees(double lat, double lng) {
  const kLat = 21.4225, kLng = 39.8262;
  final dl = _rad(kLng - lng);
  final b = atan2(sin(dl), cos(_rad(lat)) * tan(_rad(kLat)) - sin(_rad(lat)) * cos(dl));
  return (_deg(b) + 360) % 360;
}
