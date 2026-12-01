import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'prayer.dart';

/// مؤذن: ملف صوته داخل التطبيق في android/app/src/main/res/raw/adhan_<id>.mp3
/// (يُنسخ من android_extra/res/raw عند البناء)، فيعمل الأذان دون إنترنت.
class Muezzin {
  final String id, ar, en, place, placeEn;
  final String group; // sa: الحرمان والسعودية، eg: مصر
  final bool fajr; // أذان الفجر خاصة (فيه «الصلاة خير من النوم»)
  const Muezzin(this.id, this.ar, this.en, this.place, this.placeEn, this.group, {this.fajr = false});
  String get sound => 'adhan_$id';
}

const muezzins = <Muezzin>[
  // الحرمان الشريفان والسعودية
  Muezzin('makkah', 'الشيخ علي بن أحمد ملا', 'Sheikh Ali Ahmad Mulla', 'المسجد الحرام – مكة المكرمة', 'Masjid al-Haram, Makkah', 'sa'),
  Muezzin('makkah_fajr', 'أذان الفجر من المسجد الحرام', 'Fajr adhan, Masjid al-Haram', 'مكة المكرمة', 'Makkah', 'sa', fajr: true),
  Muezzin('hadrawi', 'الشيخ فاروق عبد الرحمن حضراوي', 'Sheikh Farouq Hadrawi', 'المسجد الحرام – مكة المكرمة', 'Masjid al-Haram, Makkah', 'sa'),
  Muezzin('bukhari', 'الشيخ عاصم بخراري', 'Sheikh Assem Bukhrari', 'المسجد الحرام – مكة المكرمة', 'Masjid al-Haram, Makkah', 'sa'),
  Muezzin('fedah', 'الشيخ نايف فداح', 'Sheikh Nayef Fedah', 'المسجد الحرام – مكة المكرمة', 'Masjid al-Haram, Makkah', 'sa'),
  Muezzin('madinah', 'أذان المسجد النبوي', 'Adhan of the Prophet’s Mosque', 'المدينة المنورة', 'Madinah', 'sa'),
  Muezzin('madinah_fajr', 'أذان الفجر من المسجد النبوي', 'Fajr adhan, Prophet’s Mosque', 'المدينة المنورة', 'Madinah', 'sa', fajr: true),
  Muezzin('surayhi', 'الشيخ عبد المجيد السريحي', 'Sheikh Abdulmajeed Al-Surayhi', 'المسجد النبوي – المدينة المنورة', 'Prophet’s Mosque, Madinah', 'sa'),
  Muezzin('qatami', 'الشيخ ناصر القطامي', 'Sheikh Nasser Al-Qatami', 'الرياض', 'Riyadh', 'sa'),
  Muezzin('rajhi', 'أذان جامع الراجحي', 'Al-Rajhi Mosque adhan', 'الرياض', 'Riyadh', 'sa'),
  // مصر
  Muezzin('abdulbasit', 'الشيخ عبد الباسط عبد الصمد', 'Sheikh Abdul Basit Abdus Samad', 'مصر', 'Egypt', 'eg'),
  Muezzin('refaat', 'الشيخ محمد رفعت', 'Sheikh Muhammad Refaat', 'القاهرة', 'Cairo', 'eg'),
  Muezzin('hussary', 'الشيخ محمود خليل الحصري', 'Sheikh Mahmoud Khalil Al-Hussary', 'القاهرة', 'Cairo', 'eg'),
  Muezzin('minshawi', 'الشيخ محمد صديق المنشاوي', 'Sheikh Muhammad Siddiq Al-Minshawi', 'مصر', 'Egypt', 'eg'),
  Muezzin('mustafa_ismail', 'الشيخ مصطفى إسماعيل', 'Sheikh Mustafa Ismail', 'مصر', 'Egypt', 'eg'),
  Muezzin('banna', 'الشيخ محمود علي البنا', 'Sheikh Mahmoud Ali Al-Banna', 'القاهرة', 'Cairo', 'eg'),
  Muezzin('shuaisha', 'الشيخ أبو العينين شعيشع', 'Sheikh Abul-Ainain Shuaisha', 'القاهرة', 'Cairo', 'eg'),
  Muezzin('nuinaa', 'الشيخ أحمد نعينع', 'Sheikh Ahmed Nuinaa', 'مصر', 'Egypt', 'eg'),
  Muezzin('cairo_fajr', 'أذان الفجر من القاهرة', 'Fajr adhan, Cairo', 'القاهرة', 'Cairo', 'eg', fajr: true),
];

Muezzin muezzinById(String? id, {String fallback = 'makkah'}) =>
    muezzins.firstWhere((m) => m.id == id, orElse: () => muezzins.firstWhere((m) => m.id == fallback));

/// إعدادات الأذان وجدولته: تنبيه عند كل صلاة بصوت المؤذن المختار، لسبعة أيام قادمة،
/// ويُعاد ترتيبه كلما فُتح التطبيق أو تغيّرت المدينة أو المؤذن.
class Adhan {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static const prayers = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
  static const prayerAr = {'fajr': 'الفجر', 'dhuhr': 'الظهر', 'asr': 'العصر', 'maghrib': 'المغرب', 'isha': 'العشاء'};
  static const _base = 7000; // أرقام تنبيهات الأذان 7000–7099، والتجربة 7100

  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static bool enabled(SharedPreferences p) => p.getBool('adhan_on') ?? false;
  static bool prayerOn(SharedPreferences p, String k) => p.getBool('adhan_$k') ?? true;
  static Muezzin muezzin(SharedPreferences p) => muezzinById(p.getString('adhan_m'));
  static Muezzin fajrMuezzin(SharedPreferences p) => muezzinById(p.getString('adhan_fm'), fallback: 'makkah_fajr');

  static Future<void> init() async {
    if (!supported || _ready) return;
    tzdata.initializeTimeZones();
    await _plugin.initialize(const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')));
    _ready = true;
  }

  static AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  /// يطلب إذن التنبيهات وإذن المواعيد الدقيقة (أندرويد 13 فما بعد). يعيد true إن أُذن بالتنبيهات.
  static Future<bool> requestPermissions() async {
    await init();
    final a = _android;
    if (a == null) return false;
    final notif = await a.requestNotificationsPermission() ?? true;
    if ((await a.canScheduleExactNotifications()) == false) await a.requestExactAlarmsPermission();
    return notif;
  }

  static Future<bool> exactAllowed() async {
    await init();
    return await _android?.canScheduleExactNotifications() ?? true;
  }

  static NotificationDetails _details(Muezzin m) => NotificationDetails(
        android: AndroidNotificationDetails(
          'adhan_v1_${m.id}', // لكل مؤذن قناة، لأن صوت القناة لا يتغيّر بعد إنشائها
          'الأذان: ${m.ar}',
          channelDescription: 'تنبيه دخول وقت الصلاة بصوت الأذان',
          importance: Importance.max,
          priority: Priority.max,
          category: AndroidNotificationCategory.alarm,
          sound: RawResourceAndroidNotificationSound(m.sound),
          audioAttributesUsage: AudioAttributesUsage.alarm,
          playSound: true,
          ticker: 'الأذان',
        ),
      );

  /// يرتّب تنبيهات الأيام السبعة القادمة (35 تنبيهاً على الأكثر).
  static Future<int> reschedule(SharedPreferences p, ({String name, double lat, double lng, double tz, String method}) place) async {
    if (!supported) return 0;
    await init();
    for (var i = 0; i < 100; i++) {
      await _plugin.cancel(_base + i);
    }
    if (!enabled(p)) return 0;
    final mode = (await exactAllowed()) ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle;
    final now = DateTime.now().toUtc();
    var n = 0;
    for (var d = 0; d < 7; d++) {
      final day = DateTime.now().add(Duration(days: d));
      final t = prayerTimes(day, place.lat, place.lng, place.tz, place.method);
      for (final k in prayers) {
        if (!prayerOn(p, k)) continue;
        final at = DateTime.utc(day.year, day.month, day.day).add(Duration(minutes: ((t[k]! - place.tz) * 60).round()));
        if (!at.isAfter(now.add(const Duration(seconds: 30)))) continue;
        final m = k == 'fajr' ? fajrMuezzin(p) : muezzin(p);
        await _plugin.zonedSchedule(
          _base + d * 5 + prayers.indexOf(k),
          'حان الآن موعد أذان ${prayerAr[k]}',
          'حسب توقيت ${place.name} – ${m.ar}',
          tz.TZDateTime.from(at, tz.UTC),
          _details(m),
          androidScheduleMode: mode,
        );
        n++;
      }
    }
    return n;
  }

  /// تجربة: أذان بعد [seconds] ثانية (أو فوراً) بصوت المؤذن المختار.
  static Future<void> test(Muezzin m, {int seconds = 0}) async {
    if (!supported) return;
    await init();
    if (seconds <= 0) {
      await _plugin.show(_base + 100, 'تجربة الأذان', m.ar, _details(m));
    } else {
      await _plugin.zonedSchedule(
        _base + 100,
        'تجربة الأذان',
        m.ar,
        tz.TZDateTime.from(DateTime.now().toUtc().add(Duration(seconds: seconds)), tz.UTC),
        _details(m),
        androidScheduleMode: (await exactAllowed()) ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  static Future<void> stop() async {
    if (!supported) return;
    await init();
    for (final id in [_base + 100]) {
      await _plugin.cancel(id);
    }
    final active = await _android?.getActiveNotifications() ?? [];
    for (final a in active) {
      if (a.id != null && a.id! >= _base && a.id! <= _base + 100) await _plugin.cancel(a.id!);
    }
  }

  /// عدد التنبيهات المرتّبة الآن (لصفحة الأذان وللاختبار).
  static Future<int> pendingCount() async {
    if (!supported) return 0;
    await init();
    final l = await _plugin.pendingNotificationRequests();
    return l.where((x) => x.id >= _base && x.id < _base + 100).length;
  }
}
