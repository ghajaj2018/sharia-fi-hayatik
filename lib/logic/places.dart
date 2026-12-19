import 'dart:math';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/services.dart' show rootBundle;
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'prayer.dart';

/// أمر المالك (١٨ ديسمبر ٤:٥٤ م): «معالجة الموقع حسب الدول والمدن وجميع الأماكن كل حسب توقيته».
/// دول العالم ومدنه (من قاعدة GeoNames، أكثر من ٦٠ ألف مدينة ومنطقة) — يولّدها tools/gen_places.py —
/// ولكل مدينة منطقتها الزمنية العالمية (IANA) فيُحسب توقيتها والتوقيت الصيفي تلقائياً،
/// حتى في الدول التي فيها أكثر من توقيت (إندونيسيا، أمريكا، روسيا، أستراليا...).

class WorldCountry {
  final String id, ar, en;
  const WorldCountry(this.id, this.ar, this.en);
  String name(bool isAr) => isAr ? ar : en;
}

class WorldCity {
  final int id;
  final String ar, en, region, cc, tzId;
  final double lat, lng;
  final int pop;
  const WorldCity(this.id, this.ar, this.en, this.region, this.lat, this.lng, this.cc, this.tzId, this.pop);
  String name(bool isAr) => isAr && ar.isNotEmpty ? ar : en;
}

/// المنطقة الزمنية لدول القائمة القديمة (مدنها كلها في منطقة واحدة).
const countryTz = <String, String>{
  'sa': 'Asia/Riyadh', 'eg': 'Africa/Cairo', 'ae': 'Asia/Dubai', 'kw': 'Asia/Kuwait', 'qa': 'Asia/Qatar',
  'bh': 'Asia/Bahrain', 'om': 'Asia/Muscat', 'ye': 'Asia/Aden', 'jo': 'Asia/Amman', 'ps': 'Asia/Hebron',
  'lb': 'Asia/Beirut', 'sy': 'Asia/Damascus', 'iq': 'Asia/Baghdad', 'sd': 'Africa/Khartoum', 'ly': 'Africa/Tripoli',
  'tn': 'Africa/Tunis', 'dz': 'Africa/Algiers', 'ma': 'Africa/Casablanca', 'mr': 'Africa/Nouakchott',
  'so': 'Africa/Mogadishu', 'dj': 'Africa/Djibouti', 'tr': 'Europe/Istanbul', 'pk': 'Asia/Karachi',
  'my': 'Asia/Kuala_Lumpur', 'id': 'Asia/Jakarta', 'gb': 'Europe/London', 'de': 'Europe/Berlin', 'fr': 'Europe/Paris',
};

/// طريقة الحساب المعتادة في كل دولة (دول القائمة القديمة من جدولها، وغيرها هنا، والباقي رابطة العالم الإسلامي).
String methodForCountry(String cc) {
  for (final k in countries) {
    if (k.id == cc) return k.method;
  }
  return switch (cc) {
    'us' || 'ca' => 'isna',
    'in' || 'bd' || 'af' => 'karachi',
    'sg' || 'bn' => 'sea',
    _ => 'mwl',
  };
}

bool _tzReady = false;
void ensureTz() {
  if (_tzReady) return;
  tzdata.initializeTimeZones();
  _tzReady = true;
}

/// فرق التوقيت عن غرينتش (بالساعات) لمنطقة زمنية في يوم معيّن، مع التوقيت الصيفي.
double? tzOffsetHours(String tzId, DateTime d) {
  try {
    ensureTz();
    final loc = tz.getLocation(tzId);
    return tz.TZDateTime.from(d.toUtc(), loc).timeZoneOffset.inMinutes / 60;
  } catch (_) {
    return null;
  }
}

/// «غرينتش +٨» أو «UTC+8».
String gmtLabel(double h, bool isAr) {
  final sign = h >= 0 ? '+' : '−';
  final a = h.abs();
  final hh = a.floor(), mm = ((a - hh) * 60).round();
  final v = mm == 0 ? '$hh' : '$hh:${mm.toString().padLeft(2, '0')}';
  if (!isAr) return 'UTC$sign$v';
  const d = '٠١٢٣٤٥٦٧٨٩';
  final arv = v.split('').map((c) => c.codeUnitAt(0) >= 48 && c.codeUnitAt(0) <= 57 ? d[c.codeUnitAt(0) - 48] : c).join();
  return 'غرينتش $sign$arv';
}

/// تطبيع النص العربي للبحث: حذف التشكيل، وتوحيد الألف والتاء المربوطة والياء.
String normalizePlace(String s) {
  var t = s.toLowerCase().replaceAll(RegExp(r'[\u064B-\u0652\u0640]'), '');
  t = t.replaceAll(RegExp('[أإآٱ]'), 'ا').replaceAll('ة', 'ه').replaceAll('ى', 'ي').replaceAll('ؤ', 'و').replaceAll('ئ', 'ي');
  return t.trim();
}

class Places {
  static List<WorldCountry> countriesAll = const [];
  static List<WorldCity> citiesAll = const [];
  static Future<void>? _loading;
  static bool get ready => citiesAll.isNotEmpty;

  static Future<void> load() => _loading ??= _load();

  static Future<void> _load() async {
    try {
      final cs = await rootBundle.loadString('assets/places/countries.tsv');
      final ct = await rootBundle.loadString('assets/places/cities.tsv');
      // التحليل في خيط خلفي (compute) حتى لا تتجمد الشاشة على الهواتف القديمة عند أول تشغيل
      final r = await compute(_parse, (cs, ct));
      countriesAll = r.$1;
      citiesAll = r.$2;
    } catch (_) {
      _loading = null;
    }
  }

  static (List<WorldCountry>, List<WorldCity>) _parse((String, String) d) {
    final countries = <WorldCountry>[];
    for (final l in d.$1.split('\n')) {
      final p = l.split('\t');
      if (p.length >= 3) countries.add(WorldCountry(p[0], p[1], p[2]));
    }
    final out = <WorldCity>[];
    for (final l in d.$2.split('\n')) {
      final p = l.split('\t');
      if (p.length < 9) continue;
      out.add(WorldCity(int.parse(p[0]), p[1], p[2], p[3], double.parse(p[4]), double.parse(p[5]), p[6], p[7], int.tryParse(p[8]) ?? 0));
    }
    return (countries, out);
  }

  /// الدول للاختيار: دول القائمة القديمة أولاً (العربية والمسلمة الأكثر استعمالاً)، ثم بقية العالم بالترتيب الأبجدي.
  static List<WorldCountry> countryList(bool isAr) {
    final first = [for (final k in countries) WorldCountry(k.id, k.ar, k.en)];
    final ids = first.map((c) => c.id).toSet();
    final rest = countriesAll.where((c) => !ids.contains(c.id)).toList()..sort((a, b) => a.name(isAr).compareTo(b.name(isAr)));
    return [...first, ...rest];
  }

  static WorldCountry? country(String cc) {
    for (final k in countries) {
      if (k.id == cc) return WorldCountry(k.id, k.ar, k.en);
    }
    for (final c in countriesAll) {
      if (c.id == cc) return c;
    }
    return null;
  }

  static WorldCity? byId(int id) {
    for (final c in citiesAll) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// مدن الدولة من القاعدة العالمية، بلا تكرار لمدن القائمة القديمة (أقرب من ١٥ كم في نفس الدولة).
  static List<WorldCity> citiesOf(String cc) {
    final curated = cities.where((c) => c.country == cc).toList();
    return [
      for (final w in citiesAll)
        if (w.cc == cc && !curated.any((c) => kmBetween(c.lat, c.lng, w.lat, w.lng) < 15)) w,
    ];
  }

  /// أقرب مدينة في القاعدة العالمية (لمعرفة توقيت موقع GPS ودولته).
  static WorldCity? nearest(double lat, double lng) {
    WorldCity? best;
    var bd = double.infinity;
    final k = cos(lat * pi / 180);
    for (final c in citiesAll) {
      final dl = c.lat - lat, dn = (c.lng - lng) * k;
      final d = dl * dl + dn * dn;
      if (d < bd) (bd, best) = (d, c);
    }
    return best;
  }
}
