import 'dart:math';

import 'package:hijri/hijri_calendar.dart';
import 'places.dart';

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
  'uae': PrayerMethod('الهيئة العامة للشؤون الإسلامية (الإمارات)', 'UAE (GAIAE)', 18.2, isha: 18.2),
  'kuwait': PrayerMethod('وزارة الأوقاف الكويتية', 'Kuwait', 18, isha: 17.5),
  'qatar': PrayerMethod('وزارة الأوقاف القطرية', 'Qatar', 18, ishaMinutes: 90),
  'jordan': PrayerMethod('وزارة الأوقاف الأردنية', 'Jordan', 18, isha: 18),
  'tunisia': PrayerMethod('وزارة الشؤون الدينية التونسية', 'Tunisia', 18, isha: 18),
  'algeria': PrayerMethod('وزارة الشؤون الدينية الجزائرية', 'Algeria', 18, isha: 17),
  'morocco': PrayerMethod('وزارة الأوقاف المغربية', 'Morocco', 19, isha: 17),
  'turkey': PrayerMethod('رئاسة الشؤون الدينية التركية', 'Turkey (Diyanet)', 18, isha: 17),
  'karachi': PrayerMethod('جامعة العلوم الإسلامية بكراتشي', 'Karachi', 18, isha: 18),
  'sea': PrayerMethod('ماليزيا وإندونيسيا', 'Malaysia/Indonesia', 20, isha: 18),
  'isna': PrayerMethod('أمريكا الشمالية', 'ISNA', 15, isha: 15),
};

/// قاعدة التوقيت الصيفي: مصر، أو أوروبا (آخر أحد في مارس إلى آخر أحد في أكتوبر).
enum Dst { none, egypt, eu }

class Country {
  final String id, ar, en, method;
  final double utc;
  final Dst dst;
  const Country(this.id, this.ar, this.en, this.utc, this.method, {this.dst = Dst.none});
}

const countries = <Country>[
  Country('sa', 'السعودية', 'Saudi Arabia', 3, 'umm'),
  Country('eg', 'مصر', 'Egypt', 2, 'egypt', dst: Dst.egypt),
  Country('ae', 'الإمارات', 'UAE', 4, 'uae'),
  Country('kw', 'الكويت', 'Kuwait', 3, 'kuwait'),
  Country('qa', 'قطر', 'Qatar', 3, 'qatar'),
  Country('bh', 'البحرين', 'Bahrain', 3, 'umm'),
  Country('om', 'عُمان', 'Oman', 4, 'mwl'),
  Country('ye', 'اليمن', 'Yemen', 3, 'mwl'),
  Country('jo', 'الأردن', 'Jordan', 3, 'jordan'),
  Country('ps', 'فلسطين', 'Palestine', 2, 'mwl', dst: Dst.eu),
  Country('lb', 'لبنان', 'Lebanon', 2, 'mwl', dst: Dst.eu),
  Country('sy', 'سوريا', 'Syria', 3, 'mwl'),
  Country('iq', 'العراق', 'Iraq', 3, 'mwl'),
  Country('sd', 'السودان', 'Sudan', 2, 'egypt'),
  Country('ly', 'ليبيا', 'Libya', 2, 'egypt'),
  Country('tn', 'تونس', 'Tunisia', 1, 'tunisia'),
  Country('dz', 'الجزائر', 'Algeria', 1, 'algeria'),
  Country('ma', 'المغرب', 'Morocco', 1, 'morocco'),
  Country('mr', 'موريتانيا', 'Mauritania', 0, 'mwl'),
  Country('so', 'الصومال', 'Somalia', 3, 'mwl'),
  Country('dj', 'جيبوتي', 'Djibouti', 3, 'mwl'),
  Country('tr', 'تركيا', 'Turkey', 3, 'turkey'),
  Country('pk', 'باكستان', 'Pakistan', 5, 'karachi'),
  Country('my', 'ماليزيا', 'Malaysia', 8, 'sea'),
  Country('id', 'إندونيسيا', 'Indonesia', 7, 'sea'),
  Country('gb', 'بريطانيا', 'United Kingdom', 0, 'mwl', dst: Dst.eu),
  Country('de', 'ألمانيا', 'Germany', 1, 'mwl', dst: Dst.eu),
  Country('fr', 'فرنسا', 'France', 1, 'mwl', dst: Dst.eu),
];

Country countryById(String id) => countries.firstWhere((c) => c.id == id, orElse: () => countries.first);

class City {
  final String id, ar, en, country;
  final double lat, lng;
  const City(this.id, this.ar, this.en, this.lat, this.lng, this.country);
  Country get c => countryById(country);
  String get method => c.method;
  double get utc => c.utc;
}

const cities = <City>[
  // السعودية
  City('riyadh', 'الرياض', 'Riyadh', 24.7136, 46.6753, 'sa'),
  City('makkah', 'مكة المكرمة', 'Makkah', 21.4225, 39.8262, 'sa'),
  City('madinah', 'المدينة المنورة', 'Madinah', 24.4672, 39.6111, 'sa'),
  City('jeddah', 'جدة', 'Jeddah', 21.5433, 39.1728, 'sa'),
  City('dammam', 'الدمام', 'Dammam', 26.4207, 50.0888, 'sa'),
  City('sa_khobar', 'الخبر', 'Khobar', 26.2172, 50.1971, 'sa'),
  City('sa_jubail', 'الجبيل', 'Jubail', 27.0174, 49.6225, 'sa'),
  City('sa_hofuf', 'الأحساء (الهفوف)', 'Al-Ahsa (Hofuf)', 25.3833, 49.5867, 'sa'),
  City('sa_hafar', 'حفر الباطن', 'Hafar Al-Batin', 28.4328, 45.9708, 'sa'),
  City('sa_taif', 'الطائف', 'Taif', 21.2703, 40.4158, 'sa'),
  City('sa_yanbu', 'ينبع', 'Yanbu', 24.0889, 38.0637, 'sa'),
  City('sa_buraydah', 'بريدة (القصيم)', 'Buraydah', 26.3260, 43.9750, 'sa'),
  City('sa_hail', 'حائل', 'Hail', 27.5114, 41.7208, 'sa'),
  City('sa_tabuk', 'تبوك', 'Tabuk', 28.3838, 36.5550, 'sa'),
  City('sa_arar', 'عرعر', 'Arar', 30.9753, 41.0381, 'sa'),
  City('sa_sakaka', 'سكاكا (الجوف)', 'Sakaka', 29.9697, 40.2064, 'sa'),
  City('sa_qurayyat', 'القريات', 'Qurayyat', 31.3317, 37.3428, 'sa'),
  City('sa_abha', 'أبها', 'Abha', 18.2164, 42.5053, 'sa'),
  City('sa_khamis', 'خميس مشيط', 'Khamis Mushait', 18.3000, 42.7333, 'sa'),
  City('sa_bisha', 'بيشة', 'Bisha', 20.0005, 42.6052, 'sa'),
  City('sa_baha', 'الباحة', 'Al-Baha', 20.0129, 41.4677, 'sa'),
  City('sa_jazan', 'جازان', 'Jazan', 16.8892, 42.5511, 'sa'),
  City('sa_najran', 'نجران', 'Najran', 17.4924, 44.1277, 'sa'),
  // مصر
  City('cairo', 'القاهرة', 'Cairo', 30.0444, 31.2357, 'eg'),
  City('eg_giza', 'الجيزة', 'Giza', 30.0131, 31.2089, 'eg'),
  City('alex', 'الإسكندرية', 'Alexandria', 31.2001, 29.9187, 'eg'),
  City('eg_portsaid', 'بورسعيد', 'Port Said', 31.2653, 32.3019, 'eg'),
  City('eg_suez', 'السويس', 'Suez', 29.9668, 32.5498, 'eg'),
  City('eg_ismailia', 'الإسماعيلية', 'Ismailia', 30.5965, 32.2715, 'eg'),
  City('eg_damietta', 'دمياط', 'Damietta', 31.4165, 31.8133, 'eg'),
  City('eg_mansoura', 'المنصورة (الدقهلية)', 'Mansoura', 31.0409, 31.3785, 'eg'),
  City('eg_tanta', 'طنطا (الغربية)', 'Tanta', 30.7865, 31.0004, 'eg'),
  City('eg_zagazig', 'الزقازيق (الشرقية)', 'Zagazig', 30.5877, 31.5020, 'eg'),
  City('eg_kafrsheikh', 'كفر الشيخ', 'Kafr El Sheikh', 31.1107, 30.9388, 'eg'),
  City('eg_shebin', 'شبين الكوم (المنوفية)', 'Shebin El Kom', 30.5503, 31.0106, 'eg'),
  City('eg_banha', 'بنها (القليوبية)', 'Banha', 30.4660, 31.1858, 'eg'),
  City('eg_damanhur', 'دمنهور (البحيرة)', 'Damanhur', 31.0341, 30.4682, 'eg'),
  City('eg_fayoum', 'الفيوم', 'Faiyum', 29.3084, 30.8428, 'eg'),
  City('eg_benisuef', 'بني سويف', 'Beni Suef', 29.0661, 31.0994, 'eg'),
  City('eg_minya', 'المنيا', 'Minya', 28.1099, 30.7503, 'eg'),
  City('eg_asyut', 'أسيوط', 'Asyut', 27.1810, 31.1837, 'eg'),
  City('eg_sohag', 'سوهاج', 'Sohag', 26.5591, 31.6957, 'eg'),
  City('eg_qena', 'قنا', 'Qena', 26.1551, 32.7160, 'eg'),
  City('eg_luxor', 'الأقصر', 'Luxor', 25.6872, 32.6396, 'eg'),
  City('eg_aswan', 'أسوان', 'Aswan', 24.0889, 32.8998, 'eg'),
  City('eg_hurghada', 'الغردقة (البحر الأحمر)', 'Hurghada', 27.2579, 33.8116, 'eg'),
  City('eg_matrouh', 'مرسى مطروح', 'Marsa Matruh', 31.3543, 27.2373, 'eg'),
  City('eg_arish', 'العريش (شمال سيناء)', 'Arish', 31.1316, 33.7984, 'eg'),
  City('eg_sharm', 'شرم الشيخ (جنوب سيناء)', 'Sharm El Sheikh', 27.9158, 34.3300, 'eg'),
  City('eg_kharga', 'الخارجة (الوادي الجديد)', 'Kharga', 25.4390, 30.5586, 'eg'),
  // الإمارات
  City('ae_abudhabi', 'أبوظبي', 'Abu Dhabi', 24.4539, 54.3773, 'ae'),
  City('dubai', 'دبي', 'Dubai', 25.2048, 55.2708, 'ae'),
  City('ae_sharjah', 'الشارقة', 'Sharjah', 25.3463, 55.4209, 'ae'),
  City('ae_ajman', 'عجمان', 'Ajman', 25.4052, 55.5136, 'ae'),
  City('ae_rak', 'رأس الخيمة', 'Ras Al Khaimah', 25.8007, 55.9762, 'ae'),
  City('ae_fujairah', 'الفجيرة', 'Fujairah', 25.1288, 56.3265, 'ae'),
  City('ae_alain', 'العين', 'Al Ain', 24.2075, 55.7447, 'ae'),
  // الكويت وقطر والبحرين وعُمان واليمن
  City('kuwait', 'مدينة الكويت', 'Kuwait City', 29.3759, 47.9774, 'kw'),
  City('kw_jahra', 'الجهراء', 'Jahra', 29.3375, 47.6581, 'kw'),
  City('kw_ahmadi', 'الأحمدي', 'Ahmadi', 29.0769, 48.0838, 'kw'),
  City('doha', 'الدوحة', 'Doha', 25.2854, 51.5310, 'qa'),
  City('qa_wakrah', 'الوكرة', 'Al Wakrah', 25.1659, 51.5976, 'qa'),
  City('qa_khor', 'الخور', 'Al Khor', 25.6839, 51.5058, 'qa'),
  City('bh_manama', 'المنامة', 'Manama', 26.2285, 50.5860, 'bh'),
  City('om_muscat', 'مسقط', 'Muscat', 23.5880, 58.3829, 'om'),
  City('om_salalah', 'صلالة', 'Salalah', 17.0151, 54.0924, 'om'),
  City('om_sohar', 'صحار', 'Sohar', 24.3470, 56.7090, 'om'),
  City('om_nizwa', 'نزوى', 'Nizwa', 22.9333, 57.5333, 'om'),
  City('ye_sanaa', 'صنعاء', 'Sanaa', 15.3694, 44.1910, 'ye'),
  City('ye_aden', 'عدن', 'Aden', 12.7855, 45.0187, 'ye'),
  City('ye_taiz', 'تعز', 'Taiz', 13.5795, 44.0209, 'ye'),
  City('ye_hodeidah', 'الحديدة', 'Hodeidah', 14.7978, 42.9545, 'ye'),
  City('ye_mukalla', 'المكلا', 'Mukalla', 14.5425, 49.1242, 'ye'),
  // بلاد الشام والعراق
  City('jo_amman', 'عمّان', 'Amman', 31.9454, 35.9284, 'jo'),
  City('jo_irbid', 'إربد', 'Irbid', 32.5556, 35.8500, 'jo'),
  City('jo_zarqa', 'الزرقاء', 'Zarqa', 32.0728, 36.0880, 'jo'),
  City('jo_aqaba', 'العقبة', 'Aqaba', 29.5321, 35.0063, 'jo'),
  City('ps_quds', 'القدس', 'Jerusalem', 31.7683, 35.2137, 'ps'),
  City('ps_gaza', 'غزة', 'Gaza', 31.5017, 34.4668, 'ps'),
  City('ps_nablus', 'نابلس', 'Nablus', 32.2211, 35.2544, 'ps'),
  City('ps_hebron', 'الخليل', 'Hebron', 31.5326, 35.0998, 'ps'),
  City('ps_ramallah', 'رام الله', 'Ramallah', 31.9038, 35.2034, 'ps'),
  City('lb_beirut', 'بيروت', 'Beirut', 33.8938, 35.5018, 'lb'),
  City('lb_tripoli', 'طرابلس (لبنان)', 'Tripoli (Lebanon)', 34.4367, 35.8497, 'lb'),
  City('lb_saida', 'صيدا', 'Sidon', 33.5571, 35.3729, 'lb'),
  City('sy_damascus', 'دمشق', 'Damascus', 33.5138, 36.2765, 'sy'),
  City('sy_aleppo', 'حلب', 'Aleppo', 36.2021, 37.1343, 'sy'),
  City('sy_homs', 'حمص', 'Homs', 34.7324, 36.7137, 'sy'),
  City('sy_latakia', 'اللاذقية', 'Latakia', 35.5317, 35.7901, 'sy'),
  City('iq_baghdad', 'بغداد', 'Baghdad', 33.3152, 44.3661, 'iq'),
  City('iq_basra', 'البصرة', 'Basra', 30.5085, 47.7804, 'iq'),
  City('iq_mosul', 'الموصل', 'Mosul', 36.3350, 43.1189, 'iq'),
  City('iq_erbil', 'أربيل', 'Erbil', 36.1912, 44.0092, 'iq'),
  City('iq_najaf', 'النجف', 'Najaf', 32.0259, 44.3462, 'iq'),
  City('iq_karbala', 'كربلاء', 'Karbala', 32.6160, 44.0249, 'iq'),
  // أفريقيا
  City('sd_khartoum', 'الخرطوم', 'Khartoum', 15.5007, 32.5599, 'sd'),
  City('sd_omdurman', 'أم درمان', 'Omdurman', 15.6445, 32.4777, 'sd'),
  City('sd_portsudan', 'بورتسودان', 'Port Sudan', 19.6158, 37.2164, 'sd'),
  City('ly_tripoli', 'طرابلس (ليبيا)', 'Tripoli (Libya)', 32.8872, 13.1913, 'ly'),
  City('ly_benghazi', 'بنغازي', 'Benghazi', 32.1167, 20.0667, 'ly'),
  City('ly_misrata', 'مصراتة', 'Misrata', 32.3754, 15.0925, 'ly'),
  City('tn_tunis', 'تونس العاصمة', 'Tunis', 36.8065, 10.1815, 'tn'),
  City('tn_sfax', 'صفاقس', 'Sfax', 34.7406, 10.7603, 'tn'),
  City('tn_sousse', 'سوسة', 'Sousse', 35.8256, 10.6360, 'tn'),
  City('dz_algiers', 'الجزائر العاصمة', 'Algiers', 36.7538, 3.0588, 'dz'),
  City('dz_oran', 'وهران', 'Oran', 35.6971, -0.6308, 'dz'),
  City('dz_constantine', 'قسنطينة', 'Constantine', 36.3650, 6.6147, 'dz'),
  City('ma_rabat', 'الرباط', 'Rabat', 34.0209, -6.8416, 'ma'),
  City('ma_casa', 'الدار البيضاء', 'Casablanca', 33.5731, -7.5898, 'ma'),
  City('ma_fes', 'فاس', 'Fes', 34.0181, -5.0078, 'ma'),
  City('ma_marrakesh', 'مراكش', 'Marrakesh', 31.6295, -7.9811, 'ma'),
  City('ma_tangier', 'طنجة', 'Tangier', 35.7595, -5.8340, 'ma'),
  City('mr_nouakchott', 'نواكشوط', 'Nouakchott', 18.0735, -15.9582, 'mr'),
  City('so_mogadishu', 'مقديشو', 'Mogadishu', 2.0469, 45.3182, 'so'),
  City('dj_djibouti', 'جيبوتي', 'Djibouti', 11.5721, 43.1456, 'dj'),
  // آسيا وأوروبا
  City('tr_istanbul', 'إسطنبول', 'Istanbul', 41.0082, 28.9784, 'tr'),
  City('tr_ankara', 'أنقرة', 'Ankara', 39.9334, 32.8597, 'tr'),
  City('pk_karachi', 'كراتشي', 'Karachi', 24.8607, 67.0011, 'pk'),
  City('pk_lahore', 'لاهور', 'Lahore', 31.5204, 74.3587, 'pk'),
  City('pk_islamabad', 'إسلام آباد', 'Islamabad', 33.6844, 73.0479, 'pk'),
  City('my_kl', 'كوالالمبور', 'Kuala Lumpur', 3.1390, 101.6869, 'my'),
  City('id_jakarta', 'جاكرتا', 'Jakarta', -6.2088, 106.8456, 'id'),
  City('gb_london', 'لندن', 'London', 51.5074, -0.1278, 'gb'),
  City('gb_birmingham', 'برمنغهام', 'Birmingham', 52.4862, -1.8904, 'gb'),
  City('de_berlin', 'برلين', 'Berlin', 52.5200, 13.4050, 'de'),
  City('fr_paris', 'باريس', 'Paris', 48.8566, 2.3522, 'fr'),
];

City? cityById(String id) {
  for (final c in cities) {
    if (c.id == id) return c;
  }
  return null;
}

/// أقرب مدينة في القائمة إلى إحداثيات (لمعرفة البلد وطريقة الحساب عند تحديد الموقع تلقائياً).
City nearestCity(double lat, double lng) {
  City best = cities.first;
  var bd = double.infinity;
  for (final c in cities) {
    final dl = c.lat - lat, dn = (c.lng - lng) * cos(lat * pi / 180);
    final d = dl * dl + dn * dn;
    if (d < bd) (bd, best) = (d, c);
  }
  return best;
}

/// المسافة التقريبية بالكيلومتر بين نقطتين.
double kmBetween(double lat1, double lng1, double lat2, double lng2) {
  final dl = (lat2 - lat1) * 111.2, dn = (lng2 - lng1) * 111.2 * cos((lat1 + lat2) / 2 * pi / 180);
  return sqrt(dl * dl + dn * dn);
}

DateTime _lastWeekday(int year, int month, int weekday) {
  var x = DateTime(year, month + 1, 0);
  while (x.weekday != weekday) {
    x = x.subtract(const Duration(days: 1));
  }
  return x;
}

/// فرق التوقيت عن غرينتش للمدينة في يوم معيّن (مع التوقيت الصيفي).
/// مصر: من آخر جمعة في أبريل إلى آخر خميس في أكتوبر. أوروبا: آخر أحد في مارس إلى آخر أحد في أكتوبر.
double cityOffset(City c, DateTime d) {
  // أمر المالك (١٨ ديسمبر): التوقيت من قاعدة التوقيتات العالمية (IANA) فيتبع التوقيت الصيفي الحقيقي لكل دولة؛
  // والقاعدة اليدوية أدناه احتياط فقط.
  final z = countryTz[c.country];
  final o = z == null ? null : tzOffsetHours(z, d);
  if (o != null) return o;
  final k = c.c;
  switch (k.dst) {
    case Dst.none:
      return k.utc;
    case Dst.egypt:
      final start = _lastWeekday(d.year, 4, DateTime.friday), end = _lastWeekday(d.year, 10, DateTime.thursday);
      return (!d.isBefore(start) && !d.isAfter(end)) ? k.utc + 1 : k.utc;
    case Dst.eu:
      final start = _lastWeekday(d.year, 3, DateTime.sunday), end = _lastWeekday(d.year, 10, DateTime.sunday);
      return (!d.isBefore(start) && d.isBefore(end)) ? k.utc + 1 : k.utc;
  }
}

/// تفضيلات المستخدم في حساب المواقيت وعرضها (أمر المالك ١٥ ديسمبر: إعدادات مثل تطبيق «صلاتك»).
/// تُحمَّل من التفضيلات عند بدء التطبيق (AppState) وعند كل تغيير، فتتبعها كل الشاشات والأذان والبطاقة.
class PrayerPrefs {
  /// مذهب العصر: false الجمهور (ظل المثل)، true الحنفي (ظل المثلين).
  static bool hanafi = false;

  /// تعديل يدوي بالدقائق لكل صلاة (−٣٠ إلى +٣٠).
  static Map<String, int> adjust = {};

  /// تعديل التاريخ الهجري بالأيام (−٢ إلى +٢).
  static int hijriAdj = 0;

  /// عرض الأوقات بنظام ٢٤ ساعة بدل ١٢.
  static bool h24 = false;

  static const keys = ['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha'];

  static void load(dynamic prefs) {
    hanafi = prefs.getBool('asr_hanafi') ?? false;
    hijriAdj = prefs.getInt('hijri_adj') ?? 0;
    h24 = prefs.getBool('time_24') ?? false;
    adjust = {for (final k in keys) k: prefs.getInt('adj_$k') ?? 0};
  }
}

/// التاريخ الهجري لليوم، بعد تعديل المستخدم بالأيام.
HijriCalendar hijriToday() => hijriOf(DateTime.now());
HijriCalendar hijriOf(DateTime d) => HijriCalendar.fromDate(d.add(Duration(days: PrayerPrefs.hijriAdj)));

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
    // ظل المثل (الجمهور) أو المثلين (الحنفي)
    final ang = -_deg(atan(1 / ((PrayerPrefs.hanafi ? 2 : 1) + tan((_rad(lat) - dec).abs()))));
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
  // التعديل اليدوي بالدقائق لكل صلاة
  return raw.map((k, v) => MapEntry(k, ((v + off + (PrayerPrefs.adjust[k] ?? 0) / 60) % 24 + 24) % 24));
}

/// اتجاه القبلة بالدرجات من الشمال باتجاه عقارب الساعة.
double qiblaDegrees(double lat, double lng) {
  const kLat = 21.4225, kLng = 39.8262;
  final dl = _rad(kLng - lng);
  final b = atan2(sin(dl), cos(_rad(lat)) * tan(_rad(kLat)) - sin(_rad(lat)) * cos(dl));
  return (_deg(b) + 360) % 360;
}
