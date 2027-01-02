import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../util/arabic.dart';
import 'desktop_adhan.dart';
import 'native.dart';
import 'prayer.dart';
import '../screens/tools.dart' show fmtHour;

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
  static final _plugin = _Notif();
  static bool _ready = false;
  static const prayers = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
  static const prayerAr = {'fajr': 'الفجر', 'dhuhr': 'الظهر', 'asr': 'العصر', 'maghrib': 'المغرب', 'isha': 'العشاء'};
  static const _base = 7000; // أرقام تنبيهات الأذان 7000–7099، والتجربة 7100

  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  /// الأذان والتنبيهات ممكنة هنا: أندرويد بمنبّه النظام، وويندوز والماك بمؤقّت التطبيق (أمر المالك ٢ يناير ٢٠٢٧)
  static bool get usable => supported || DesktopAdhan.on;

  static bool enabled(SharedPreferences p) => p.getBool('adhan_on') ?? false;
  static bool prayerOn(SharedPreferences p, String k) => p.getBool('adhan_$k') ?? true;
  static Muezzin muezzin(SharedPreferences p) => muezzinById(p.getString('adhan_m'));
  static Muezzin fajrMuezzin(SharedPreferences p) => muezzinById(p.getString('adhan_fm'), fallback: 'makkah_fajr');

  static Future<void> init() async {
    if (!usable || _ready) return;
    tzdata.initializeTimeZones();
    if (DesktopAdhan.on) {
      _ready = true;
      return;
    }
    await _plugin.initialize(const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')));
    _ready = true;
  }

  static AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  /// يطلب إذن التنبيهات وإذن المواعيد الدقيقة (أندرويد 13 فما بعد). يعيد true إن أُذن بالتنبيهات.
  static Future<bool> requestPermissions() async {
    await init();
    if (DesktopAdhan.on) return true;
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

  // ===== خيارات الأذان الجديدة (أمر المالك ١٥ ديسمبر: مثل تطبيق «صلاتك») =====
  /// الأذان في الوضع الصامت: يُرفع بصوت المنبّه وإن كان الهاتف صامتاً (الافتراضي كما كان).
  static bool inSilent(SharedPreferences p) => p.getBool('adhan_in_silent') ?? true;

  /// اهتزاز مع الأذان.
  static bool vibrate(SharedPreferences p) => p.getBool('adhan_vib') ?? false;

  /// مستوى صوت الأذان بالمئة (أمر المالك ١٧ ديسمبر ٧:٣٩ ص): يُضبط صوت الهاتف عليه أثناء الأذان ثم يعود.
  /// ٠ = يتبع صوت الهاتف كما هو.
  static int level(SharedPreferences p) => p.getInt('adhan_level') ?? 100;

  /// الإشعار المستمر: الصلاة القادمة في شريط الإشعارات دائماً.
  static bool ongoingOn(SharedPreferences p) => p.getBool('next_on') ?? false;

  // طلب الشيخ وحيد (٢٥ ديسمبر ٨:٢٨ ص): «عندما يأتي وقت الضحى بالصوت يقول الان حان وقت صلاة الضحى وهكذا كل التنبيهات»
  // كل تنبيه يُقال بصوت الهاتف (محرك الكلام بالعربية)، ويمكن إيقافه من إعدادات التنبيهات.
  static bool sayOn(SharedPreferences p) => p.getBool('say_on') ?? true;
  // أمر المالك (٢٨ ديسمبر ٨:٠٩ م): خيارات تُفتح وتُغلق — إيقاف الأذان بقلب الهاتف أو تحريكه، وإضاءة الشاشة،
  // والتنبيهات المنطوقة في الوضع الصامت
  static bool flipStop(SharedPreferences p) => p.getBool('adhan_flip') ?? true;
  static bool shakeStop(SharedPreferences p) => p.getBool('adhan_shake') ?? true;
  static bool screenWakeOn(SharedPreferences p) => p.getBool('adhan_wake') ?? false;
  static bool remInSilent(SharedPreferences p) => p.getBool('rem_silent') ?? false;
  // صفحة «صوتيات الشيخ وحيد بالي» (أمر المالك ٢٩ ديسمبر ١:٠٥ ص، والصورة المعتمدة): منبّه الاستيقاظ بصوت الشيخ.
  // رنّة الفجر وصلت؛ وقيام الليل والظهر والعصر تُفعَّل حين تصل رنّاتها.
  static bool wakeFajr(SharedPreferences p) => wakeOn(p, 'fajr');
  // أمر الشيخ وحيد (٣١ ديسمبر ١١:٣٦ ص): «تلمس أي صلاة يفتح لك خيارات التنبيه لهذه الصلاة» —
  // لكل صلاة (والشروق) أكثر من منبّه: قبلها بساعة أو بنصف ساعة أو بربع ساعة، وعندها، وبعدها بمدة يحددها المستخدم،
  // بتسجيل من رنّات الشيخ يختاره المستخدم لكل صلاة.
  static const prayerAlarmKeys = ['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha'];
  static const alarmBefore = [60, 30, 15];
  static const alarmAfterChoices = [5, 10, 15, 20, 30, 45, 60];
  static Set<int> prayerAlarms(SharedPreferences p, String k) =>
      {for (final x in p.getStringList('palarm_$k') ?? const <String>[]) if (int.tryParse(x) != null) int.parse(x)};
  static Future<void> setPrayerAlarms(SharedPreferences p, String k, Set<int> v) =>
      p.setStringList('palarm_$k', [for (final x in (v.toList()..sort())) '$x']);
  static int alarmAfter(SharedPreferences p, String k) => p.getInt('palarm_${k}_after') ?? 10;
  static const _palarmDefault = {'fajr': 'waheed_fajr', 'sunrise': 'waheed_ring2', 'dhuhr': 'waheed_ring1', 'asr': 'waheed_asr', 'maghrib': 'waheed_ring4', 'isha': 'waheed_ring2'};
  // بلاغ المالك (١ يناير ٢٠٢٧ ٣:٠٣ م): «أسمع نداءات الشيخ لصلاة الفجر الآن… كل نداء يكون في وقته» —
  // فُرِّغت الرنّات فتبيّن مضمونها: «قم يا عبد الله إلى صلاة الفجر» للفجر وحده، و«إلى صلاة العصر» للعصر وحده،
  // وقيام الليل لقيام الليل، والسحور للسحور؛ والأولى والثانية والرابعة مواعظ عامة تصلح لأي وقت، وأذان المدينة أذان.
  static const generalRings = ['waheed_ring1', 'waheed_ring2', 'waheed_ring4'];
  static const _ringOnlyFor = {
    'waheed_fajr': {'fajr'},
    'waheed_asr': {'asr'},
    'waheed_qiyam': {'qiyam'},
    'waheed_qiyam2': {'qiyam'},
    'waheed_suhoor': {'suhoor'},
    'waheed_madinah': {'fajr', 'dhuhr', 'asr', 'maghrib', 'isha'},
  };
  /// هل تصلح الرنّة لهذا الوقت؟ (k: اسم الصلاة أو qiyam أو suhoor أو jumuah أو '' لتنبيه عام)
  static bool ringFits(String id, String k) => !_ringOnlyFor.containsKey(id) || _ringOnlyFor[id]!.contains(k);
  /// الرنّات التي تصلح لهذا الوقت وحده
  static List<Muezzin> ringsFor(String k) => [for (final m in waheedRings) if (ringFits(m.id, k)) m];
  static String prayerAlarmRingId(SharedPreferences p, String k) {
    final id = p.getString('palarm_${k}_ring') ?? _palarmDefault[k] ?? 'waheed_ring1';
    return waheedRings.any((m) => m.id == id) && ringFits(id, k) ? id : (_palarmDefault[k] ?? 'waheed_ring1');
  }
  static Muezzin prayerAlarmRing(SharedPreferences p, String k) => waheedRings.firstWhere((m) => m.id == prayerAlarmRingId(p, k));
  static String prayerName(String k) => k == 'sunrise' ? 'الشروق' : 'صلاة ${prayerAr[k]}';
  static String alarmTitle(String k, int o) => o < 0
      ? preTitle(-o, k)
      : o == 0
          ? 'الآن حان وقت ${k == 'sunrise' ? 'الشروق' : 'صلاة ${prayerAr[k]}'}'
          : 'مضى ${_mins(o)} على ${k == 'sunrise' ? 'الشروق' : 'أذان ${prayerAr[k]}'}';

  static const suhoorBeforeMin = 45; // منبّه السحور قبل أذان الفجر بخمس وأربعين دقيقة
  static const wakeAfterMin = 5; // بعد أذان الفجر بخمس دقائق، حتى لا يتداخل مع الأذان
  static const waheedFajr = Muezzin('waheed_fajr', 'منبّه الاستيقاظ بصوت الشيخ وحيد بالي', 'Sheikh Waheed Bali wake-up', '', '', 'sa');
  static const wakeTitle = 'قم لصلاة الفجر — منبّه الشيخ وحيد بالي';

  /// رنّات الشيخ وحيد بالي كلها (أرسلها المالك من الشيخ ٣٠ ديسمبر ٥:١٨ م): «جميع الرنات ارسالها لي الشيخ وحيد».
  static const waheedRings = <Muezzin>[
    waheedFajr,
    Muezzin('waheed_qiyam', 'رنّة قيام الليل', 'Night prayer', '', '', 'sa'),
    Muezzin('waheed_qiyam2', 'رنّة قيام الليل (٢)', 'Night prayer 2', '', '', 'sa'),
    Muezzin('waheed_asr', 'رنّة صلاة العصر', 'Asr', '', '', 'sa'),
    Muezzin('waheed_ring1', 'الرنّة الأولى', 'Ringtone 1', '', '', 'sa'),
    Muezzin('waheed_ring2', 'الرنّة الثانية', 'Ringtone 2', '', '', 'sa'),
    Muezzin('waheed_ring4', 'الرنّة الرابعة', 'Ringtone 4', '', '', 'sa'),
    // الدفعة الثانية (٣٠ ديسمبر ٥:٢٧ م): «منبه السحور» و«آذان المدينة»، وحُذف المكرر
    Muezzin('waheed_suhoor', 'منبّه السحور', 'Suhoor', '', '', 'sa'),
    Muezzin('waheed_madinah', 'أذان المدينة', 'Madinah adhan', '', '', 'sa'),
  ];

  /// منبّهات الاستيقاظ بصوت الشيخ: قيام الليل والفجر والظهر والعصر، لكلٍّ رنّته (يختارها المستخدم من رنّات الشيخ)
  // أمر الشيخ وحيد (رسالة واتساب للمالك ٣٠ ديسمبر ٧:٠٣ م): قيام الليل والجمعة يضبط المستخدم ساعتهما بنفسه،
  // والمنبّهات الأخرى تعمل للجميع، ولكل منبّه إغلاقه وحده، ولا زرّ إغلاق للجميع.
  static const wakeKeys = ['qiyam', 'jumuah', 'suhoor', 'fajr', 'dhuhr', 'asr'];
  static const wakeTimed = {'qiyam', 'jumuah'};
  static const _wakeMinDefault = {'qiyam': 3 * 60, 'jumuah': 10 * 60};
  /// الساعة التي ضبطها المستخدم (دقائق من منتصف الليل بتوقيت المدينة).
  static int wakeMin(SharedPreferences p, String k) => p.getInt('wake_${k}_min') ?? _wakeMinDefault[k]!;
  static const qiyamWakeBody = 'قال رسول الله ﷺ: «يَنْزِلُ رَبُّنَا تَبَارَكَ وَتَعَالَى كُلَّ لَيْلَةٍ إِلَى السَّمَاءِ الدُّنْيَا حِينَ يَبْقَى ثُلُثُ اللَّيْلِ الآخِرُ، يَقُولُ: مَنْ يَدْعُونِي فَأَسْتَجِيبَ لَهُ، مَنْ يَسْأَلُنِي فَأُعْطِيَهُ، مَنْ يَسْتَغْفِرُنِي فَأَغْفِرَ لَهُ» متفق عليه (البخاري ١١٤٥، مسلم ٧٥٨).';
  static const wakeNames = {'jumuah': 'التبكير إلى صلاة الجمعة', 'suhoor': 'السحور', 'qiyam': 'قيام الليل', 'fajr': 'صلاة الفجر', 'dhuhr': 'صلاة الظهر', 'asr': 'صلاة العصر'};
  static const _wakeDefault = {'jumuah': 'waheed_ring2', 'suhoor': 'waheed_suhoor', 'qiyam': 'waheed_qiyam', 'fajr': 'waheed_fajr', 'dhuhr': 'waheed_ring1', 'asr': 'waheed_asr'};
  static bool wakeOn(SharedPreferences p, String k) => p.getBool('wake_$k') ?? !(wakeTimed.contains(k) || k == 'suhoor'); // السحور يفتحه المستخدم حين يصوم (أمر المالك ٧:١٧ م)
  static Muezzin wakeRing(SharedPreferences p, String k) {
    var id = p.getString('wake_${k}_ring') ?? _wakeDefault[k]!;
    if (!ringFits(id, k)) id = _wakeDefault[k]!;
    return waheedRings.firstWhere((m) => m.id == id, orElse: () => waheedRings.firstWhere((m) => m.id == _wakeDefault[k]));
  }

  static String wakeTitleFor(String k) => k == 'fajr' ? wakeTitle : k == 'jumuah' ? 'بكِّر إلى صلاة الجمعة — منبّه الشيخ وحيد بالي' : 'قم ل${wakeNames[k]} — منبّه الشيخ وحيد بالي';

  /// زر «استمع للرنّة»: يشغّل منبّه الشيخ الآن بمشغّل الأذان نفسه (يتوقف بقلب الهاتف أو تحريكه).
  static Future<void> testWake(SharedPreferences p, [String k = 'fajr', Muezzin? ring]) async {
    if (!usable) return;
    await init();
    loadOpts(p);
    if (DesktopAdhan.on) {
      await DesktopAdhan.play(_job(ring ?? wakeRing(p, k), wakeTitleFor(k), 'تجربة الرنّة'));
      return;
    }
    await NativeBridge.adhanNow(_job(ring ?? wakeRing(p, k), wakeTitleFor(k), 'تجربة الرنّة'));
  }
  static bool _flip = true, _shake = true, _wake = false, _remSilent = false;
  static bool _say = true;
  static final List<Map<String, Object>> _spoken = [];
  /// تسجيل المالك بصوته «اقترب موعد الصلاة» (٢٩ ديسمبر ٢٠٢٦)
  static const ownerPre = 'adhan_owner_pre';
  static void _soundAt(DateTime at, String title, String sound) {
    if (!_say) return;
    final clip = clipFor(title);
    // بتسجيل الشيخ: صوته وحده هو التنبيه؛ وما لا تسجيل له يُسمع برنّته
    _spoken.add({'at': at.millisecondsSinceEpoch, 'sound': clip == null ? sound : '', if (clip != null) 'clip': clip, 'say': '', 'title': title, 'body': '', 'alarm': _remSilent, 'vib': false, 'level': _level, 'quiet': true});
  }

  /// تسجيلات الشيخ وحيد بصوته (أرسلها المالك ١ يناير ٢٠٢٧): اسم التسجيل لكل عبارة تنبيه، أو null إن لم يُسجَّل.
  static String? clipFor(String title) {
    for (final k in prayers) {
      if (title == 'الآن حان وقت صلاة ${prayerAr[k]}') return 'adhan_say_$k';
      if (title == preTitle(15, k)) return 'adhan_say_pre15_$k';
    }
    if (title == sunriseTitle) return 'adhan_say_sunrise';
    if (title == duhaTitle) return 'adhan_say_duha';
    if (title == qiyamTitle) return 'adhan_say_qiyam';
    if (title == fridayTitle) return 'adhan_say_friday';
    for (final r in reminders) {
      // «الآن حان وقت الحفظ» بصوت الشيخ في تسجيل لم يصل بعد: حتى يصل تُسمع الرنّة لا تسجيل «التحفيظ»
      if (title == remTitle(r.$1, r.$2)) return r.$1 == 'hifz' ? null : 'adhan_say_${r.$1}';
    }
    for (final d in dhikrChoices) {
      if (title == d.$2) return 'adhan_say_dk_${d.$1}';
    }
    return null;
  }

  // أمر المالك (٣١ ديسمبر ٨:٤٦ ص): «نزل التنبيهات اللي ارسلها الشيخ وحيد بدلا منه» — بدل الناطق الآلي
  // تُسمع رنّة الشيخ وحيد مع كل تنبيه: قيام الليل برنّة قيام الليل، وسائر التنبيهات والأذكار بالرنّة التي يختارها المستخدم.
  // أمر المالك (٣١ ديسمبر ٢:٤٦ م): «نوّع التنبيهات للشيخ وحيد، عندك تنبيهات كثيرة» —
  // «منوّعة» (الافتراضي): لكل تنبيه رنّة مختلفة من رنّات الشيخ، وتتناوب رنّات الأذكار؛ أو رنّة واحدة يختارها المستخدم للجميع.
  static const alertMixed = 'mixed';
  static String alertRingId(SharedPreferences p) {
    final id = p.getString('alert_ring') ?? alertMixed;
    return id == alertMixed || generalRings.contains(id) ? id : alertMixed; // للتنبيهات العامة رنّات المواعظ العامة وحدها
  }
  static const _alertByTitle = {
    sunriseTitle: 'waheed_ring2',
    duhaTitle: 'waheed_ring4',
    fridayTitle: 'waheed_ring1',
  };
  static const _remRing = {'wird': 'waheed_ring2', 'kahf': 'waheed_ring4', 'mulk': 'waheed_ring1', 'hifz': 'waheed_ring2'};
  static const dhikrRings = generalRings; // لا رنّة خاصة بصلاة بعينها مع الأذكار
  static String _snd(String id) => 'adhan_$id';
  static bool _mixed = true;
  static Muezzin alertRing(SharedPreferences p) => waheedRings.firstWhere((m) => m.id == (alertRingId(p) == alertMixed ? 'waheed_ring1' : alertRingId(p)));
  static String _alertSnd = 'adhan_waheed_ring1';
  static String alertSoundFor(String title) {
    if (title == qiyamTitle) return 'adhan_waheed_qiyam';
    if (!_mixed) return _alertSnd;
    final t = _alertByTitle[title];
    if (t != null) return _snd(t);
    for (final r in reminders) {
      if (title == remTitle(r.$1, r.$2)) return _snd(_remRing[r.$1] ?? 'waheed_ring1');
    }
    return _alertSnd;
  }
  /// رنّة الذكر رقم i: تتناوب رنّات الشيخ القصيرة في الوضع «منوّعة»
  static String dhikrSoundAt(int i) => _mixed ? _snd(dhikrRings[i % dhikrRings.length]) : _alertSnd;

  static void _speakAt(DateTime at, String title, [String? say]) => _soundAt(at, title, alertSoundFor(title));

  // أمر المالك (٢٨ ديسمبر ٥:٢٣ م): «اريد في التنبيهات صوت رجل يتكلم باللغة العربية الفصحى».
  // النص المنطوق مشكول كاملاً حتى ينطقه محرك الكلام بالفصحى لا باللهجة.
  static const _vowel = {
    'الآن': 'الآنَ', 'حان': 'حانَ', 'وقت': 'وَقْتُ', 'صلاة': 'صَلاةِ', 'الفجر': 'الفَجْرِ', 'الظهر': 'الظُّهْرِ',
    'العصر': 'العَصْرِ', 'المغرب': 'المَغْرِبِ', 'العشاء': 'العِشاءِ', 'الجمعة': 'الجُمُعَةِ', 'آخر': 'آخِرِ',
    'ساعة': 'ساعَةٍ', 'من': 'مِنْ', 'يوم': 'يَوْمِ', 'الشروق': 'الشُّرُوقِ', 'الضحى': 'الضُّحى', 'قيام': 'قِيامِ',
    'الليل': 'اللَّيْلِ', 'قراءة': 'قِراءَةِ', 'سورة': 'سُورَةِ', 'الكهف': 'الكَهْفِ', 'الملك': 'المُلْكِ',
    'الورد': 'الوِرْدِ', 'اليومي': 'اليَوْمِيِّ', 'التحفيظ': 'التَّحْفِيظِ', 'بقي': 'بَقِيَ', 'على': 'عَلى', 'أذان': 'أَذانِ',
    'تجربة': 'تَجْرِبَةُ', 'الأذان': 'الأَذانِ',
  };
  static String fusha(String t) => t.split(' ').map((w) => _vowel[w] ?? w).join(' ');


  /// المدة منطوقة بالفصحى (التمييز والإعراب صحيحان): «بَقِيَ عَشْرُ دَقائِقَ».
  static String minsSay(int m) => switch (m) {
        1 => 'دَقِيقَةٌ واحِدَةٌ',
        2 => 'دَقِيقَتانِ',
        3 => 'ثَلاثُ دَقائِقَ',
        4 => 'أَرْبَعُ دَقائِقَ',
        5 => 'خَمْسُ دَقائِقَ',
        6 => 'سِتُّ دَقائِقَ',
        7 => 'سَبْعُ دَقائِقَ',
        8 => 'ثَمانِي دَقائِقَ',
        9 => 'تِسْعُ دَقائِقَ',
        10 => 'عَشْرُ دَقائِقَ',
        15 => 'رُبْعُ ساعَةٍ',
        20 => 'عِشْرُونَ دَقِيقَةً',
        25 => 'خَمْسٌ وَعِشْرُونَ دَقِيقَةً',
        30 => 'نِصْفُ ساعَةٍ',
        45 => 'خَمْسٌ وَأَرْبَعُونَ دَقِيقَةً',
        60 => 'ساعَةٌ',
        _ => '$m دَقِيقَةً',
      };
  static String preSay(int m, String prayer) => 'بَقِيَ ${minsSay(m)} عَلى أَذانِ ${_vowel[prayer] ?? prayer}';

  static bool _inSilent = true, _vib = false;
  static int _level = 100;
  static void loadOpts(SharedPreferences p) {
    _inSilent = inSilent(p);
    _vib = vibrate(p);
    _level = level(p);
    _say = sayOn(p);
    _mixed = alertRingId(p) == alertMixed;
    _alertSnd = alertRing(p).sound;
    _flip = flipStop(p);
    _shake = shakeStop(p);
    _wake = screenWakeOn(p);
    _remSilent = remInSilent(p);
  }

  /// لكل مؤذن قناة (صوت القناة لا يتغيّر بعد إنشائها)، ولكل خيار من الصامت والاهتزاز قناة أيضاً.
  static NotificationDetails _details(Muezzin m) {
    final plain = _inSilent && !_vib;
    return NotificationDetails(
      android: AndroidNotificationDetails(
        plain ? 'adhan_v1_${m.id}' : 'adhan_v2_${m.id}_${_inSilent ? 'a' : 'n'}${_vib ? 'v' : ''}',
        'الأذان: ${m.ar}${_inSilent ? '' : ' (يتبع الصامت)'}${_vib ? ' مع اهتزاز' : ''}',
        channelDescription: 'تنبيه دخول وقت الصلاة بصوت الأذان',
        importance: Importance.max,
        priority: Priority.max,
        category: _inSilent ? AndroidNotificationCategory.alarm : AndroidNotificationCategory.reminder,
        sound: RawResourceAndroidNotificationSound(m.sound),
        // صوت المنبّه يُسمع في الوضع الصامت، وصوت الإشعارات يتبع الصامت
        audioAttributesUsage: _inSilent ? AudioAttributesUsage.alarm : AudioAttributesUsage.notification,
        enableVibration: _vib,
        vibrationPattern: _vib ? Int64List.fromList([0, 600, 400, 600, 400, 600]) : null,
        playSound: true,
        ticker: 'الأذان',
      ),
    );
  }

  // ===== الإشعار المستمر بالصلاة القادمة =====
  static const _nextBase = 7600; // 7600–7640
  static const _nextDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'next_prayer_v1',
      'الصلاة القادمة',
      channelDescription: 'إشعار دائم يبيّن الصلاة القادمة ووقتها',
      importance: Importance.low,
      priority: Priority.low,
      ongoing: true,
      autoCancel: false,
      onlyAlertOnce: true,
      playSound: false,
      enableVibration: false,
      showWhen: false,
    ),
  );

  static Future<void> _scheduleNext(SharedPreferences p, ({String name, double lat, double lng, double tz, String method}) place, AndroidScheduleMode mode) async {
    for (final x in await _plugin.pendingNotificationRequests()) {
      if (x.id > _nextBase && x.id < _nextBase + 41) await _plugin.cancel(x.id);
    }
    if (!ongoingOn(p)) await _plugin.cancel(_nextBase); // الإشعار الظاهر نفسه
    if (!ongoingOn(p)) return;
    final now = DateTime.now().toUtc();
    final list = <(DateTime, String, double)>[];
    for (var d = 0; d < 8; d++) {
      final day = DateTime.now().add(Duration(days: d));
      final t = prayerTimes(day, place.lat, place.lng, place.tz, place.method);
      for (final k in prayers) {
        list.add((DateTime.utc(day.year, day.month, day.day).add(Duration(minutes: ((t[k]! - place.tz) * 60).round())), k, t[k]!));
      }
    }
    final i0 = list.indexWhere((x) => x.$1.isAfter(now));
    if (i0 < 0) return;
    String title(int i) => 'الصلاة القادمة: ${prayerAr[list[i].$2]} ${fmtHour(list[i].$3, true)}';
    final body = 'حسب توقيت ${place.name}';
    // الآن: الصلاة القادمة، ثم عند كل أذان تُستبدل بالتي بعدها (الرقم نفسه فيبقى إشعاراً واحداً)
    await _plugin.show(_nextBase, title(i0), body, _nextDetails);
    var n = 1;
    for (var i = i0; i < list.length - 1 && n < 41; i++, n++) {
      await _plugin.zonedSchedule(_nextBase + n, title(i + 1), body, tz.TZDateTime.from(list[i].$1.add(const Duration(minutes: 1)), tz.UTC), _nextDetails,
          androidScheduleMode: mode);
    }
  }

  // ===== التنبيه قبل الأذان (أمر المالك ٣ ديسمبر) =====
  static const _preBase = 7200; // 7200–7299
  static bool preOn(SharedPreferences p) => p.getBool('pre_on') ?? true;
  static int preMinutes(SharedPreferences p) => p.getInt('pre_min') ?? 15;
  static const _preDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'prayer_pre_v1',
      'التنبيه قبل الأذان',
      channelDescription: 'تذكير قبل دخول وقت الصلاة',
      importance: Importance.high,
      priority: Priority.high,
      ticker: 'قرب الأذان',
    ),
  );

  // ===== تنبيه آخر ساعة من يوم الجمعة (أمر المالك ٥ ديسمبر) =====
  // «فالتمسوها آخر ساعة بعد العصر» رواه أبو داود (١٠٤٨)
  static const _friBase = 7400; // 7400–7406
  static bool fridayOn(SharedPreferences p) => p.getBool('fri_on') ?? true;
  // أمر الشيخ وحيد (٢٥ ديسمبر ٧:٥٤ ص): كل التنبيهات تبدأ بـ«الآن حان وقت…»
  static const fridayTitle = 'الآن حان وقت آخر ساعة من يوم الجمعة';
  static const fridayBody = 'بقيت ساعة على أذان المغرب، وهي ساعة يُرجى فيها قبول الدعاء؛ فأكثِر من الدعاء والذكر والصلاة على النبي ﷺ. «فالتمسوها آخر ساعة بعد العصر» رواه أبو داود (١٠٤٨)';
  static const _friDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'friday_hour_v1',
      'آخر ساعة من الجمعة',
      channelDescription: 'تذكير بساعة الإجابة قبل مغرب الجمعة',
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: BigTextStyleInformation(fridayBody),
      ticker: 'ساعة الجمعة',
    ),
  );

  // ===== تنبيه الشروق (أمر المالك ١٦ ديسمبر ٦:٤٧ ص: «اريد التنبيه عند الشروق») =====
  // تنبيه بصوت الإشعار العادي لا بالأذان، لأن الشروق ليس وقت صلاة.
  static const _sunBase = 7420; // 7420–7427
  static bool sunriseOn(SharedPreferences p) => p.getBool('sunrise_on') ?? true;
  static const sunriseTitle = 'الآن حان وقت الشروق';
  static const sunriseBody = 'طلعت الشمس وانتهى وقت صلاة الفجر. ويبدأ وقت صلاة الضحى بعد ارتفاع الشمس قِيدَ رُمح (نحو ربع ساعة).';
  static const _sunDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'sunrise_v1',
      'تنبيه الشروق',
      channelDescription: 'تنبيه عند طلوع الشمس',
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: BigTextStyleInformation(sunriseBody),
      ticker: 'الشروق',
    ),
  );

  // ===== تنبيه الضحى (أمر الشيخ وحيد ٢٥ ديسمبر ٧:٥٤ ص: «عندما يأتي وقت الضحى يقول الان حان وقت صلاة الضحى») =====
  // بعد الشروق بربع ساعة (ارتفاع الشمس قِيدَ رُمح كما في تنبيه الشروق)، ويعمل مع تنبيه الشروق.
  static const _duhaBase = 7440; // 7440–7447
  static const duhaTitle = 'الآن حان وقت صلاة الضحى';
  static const _duhaDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'duha_v1',
      'تنبيه الضحى',
      channelDescription: 'تنبيه عند دخول وقت صلاة الضحى',
      importance: Importance.high,
      priority: Priority.high,
      ticker: 'الضحى',
    ),
  );

  // ===== تنبيه قيام الليل (أمر المالك ١٦ ديسمبر ١٠:٤٧ ص) =====
  // الوقت: أول الثلث الأخير من الليل (بين المغرب والفجر)، أو قبل الفجر بساعة أو بنصف ساعة.
  static const _qiyBase = 7430; // 7430–7437
  static bool qiyamOn(SharedPreferences p) => p.getBool('qiyam_on') ?? false;
  /// ٠ = أول الثلث الأخير، وغيره = دقائق قبل الفجر.
  static int qiyamMode(SharedPreferences p) => p.getInt('qiyam_mode') ?? 0;
  static const qiyamTitle = 'الآن حان وقت قيام الليل';
  static const qiyamBody = 'دخل الثلث الأخير من الليل. قال رسول الله ﷺ: «يَنْزِلُ رَبُّنَا تَبَارَكَ وَتَعَالَى كُلَّ لَيْلَةٍ إِلَى السَّمَاءِ الدُّنْيَا حِينَ يَبْقَى ثُلُثُ اللَّيْلِ الآخِرُ، يَقُولُ: مَنْ يَدْعُونِي فَأَسْتَجِيبَ لَهُ، مَنْ يَسْأَلُنِي فَأُعْطِيَهُ، مَنْ يَسْتَغْفِرُنِي فَأَغْفِرَ لَهُ» متفق عليه (البخاري ١١٤٥، مسلم ٧٥٨).';
  static String qiyamBodyFor(int mode) => mode == 0
      ? qiyamBody
      : qiyamBody.replaceFirst('دخل الثلث الأخير من الليل.', 'بقي على أذان الفجر ${_mins(mode)}، وهذا من الثلث الأخير من الليل.');
  static const _qiyDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'qiyam_v1',
      'قيام الليل',
      channelDescription: 'تنبيه لقيام الليل في الثلث الأخير',
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: BigTextStyleInformation(qiyamBody),
      ticker: 'قيام الليل',
    ),
  );

  /// وقت التنبيه لليلة التي تبدأ بمغرب [mg] وتنتهي بفجر [fj] (بالتوقيت العالمي).
  static DateTime qiyamAt(DateTime mg, DateTime fj, int mode) =>
      mode == 0 ? fj.subtract(Duration(minutes: (fj.difference(mg).inMinutes / 3).round())) : fj.subtract(Duration(minutes: mode));

  static Future<void> testQiyam(SharedPreferences p) async {
    if (!supported) return;
    await init();
    await _plugin.show(_qiyBase + 7, qiyamTitle, qiyamBodyFor(qiyamMode(p)), _qiyDetails);
  }

  static Future<void> testSunrise() async {
    if (!supported) return;
    await init();
    await _plugin.show(_sunBase + 7, sunriseTitle, sunriseBody, _sunDetails);
  }

  // ===== التحكم بالإشعارات (أمر المالك ٩ ديسمبر، كالصورة المرسلة) =====
  // الورد اليومي، وسورة الكهف يوم الجمعة، وسورة الملك، والتحفيظ — لكل منها تشغيل ووقت.
  static const _remBase = 7500; // 7500–7527
  static const reminders = <(String key, String title, String body, bool fridayOnly, int defMin)>[
    ('wird', 'الورد اليومي', 'حان وقت وردك اليومي من القرآن الكريم، افتح المصحف على صفحتك الأخيرة.', false, 18 * 60),
    ('kahf', 'سورة الكهف', 'اليوم الجمعة: تذكير بقراءة سورة الكهف.', true, 11 * 60),
    ('mulk', 'سورة الملك', 'تذكير بقراءة سورة الملك قبل النوم.', false, 22 * 60),
    ('hifz', 'الحفظ', 'حان وقت الحفظ: افتح «التحفيظ» وراجع آياتك.', false, 15 * 60),
  ];
  /// عنوان التذكير في الإشعار: «الآن حان وقت…» (أمر الشيخ وحيد ٢٥ ديسمبر)
  // طلب الشيخ وحيد (١ يناير ٢٠٢٧): «حان وقت الحفظ» بدل «حان وقت التحفيظ»
  static String remTitle(String k, String label) => 'الآن حان وقت ${const {'kahf': 'قراءة سورة الكهف', 'mulk': 'قراءة سورة الملك', 'hifz': 'الحفظ'}[k] ?? label}';
  static bool remOn(SharedPreferences p, String k) => p.getBool('rem_${k}_on') ?? false;
  static int remMinute(SharedPreferences p, String k) => p.getInt('rem_${k}_min') ?? reminders.firstWhere((r) => r.$1 == k).$5;
  static const _remDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'quran_reminders_v1',
      'تذكير القرآن',
      channelDescription: 'الورد اليومي وسورة الكهف وسورة الملك والتحفيظ',
      importance: Importance.high,
      priority: Priority.high,
      ticker: 'تذكير',
    ),
  );

  /// ترتيب تذكيرات الأيام السبعة القادمة بالتوقيت المحلي للهاتف.
  static Future<void> _scheduleReminders(SharedPreferences p, AndroidScheduleMode mode) async {
    for (final x in await _plugin.pendingNotificationRequests()) {
      if (x.id >= _remBase && x.id < _remBase + 28) await _plugin.cancel(x.id);
    }
    final now = DateTime.now();
    for (final (ri, r) in reminders.indexed) {
      if (!remOn(p, r.$1)) continue;
      final m = remMinute(p, r.$1);
      for (var d = 0; d < 7; d++) {
        final day = now.add(Duration(days: d));
        if (r.$4 && day.weekday != DateTime.friday) continue;
        final at = DateTime(day.year, day.month, day.day, m ~/ 60, m % 60);
        if (!at.isAfter(now.add(const Duration(seconds: 30)))) continue;
        await _plugin.zonedSchedule(_remBase + ri * 7 + d, remTitle(r.$1, r.$2), r.$3, tz.TZDateTime.from(at.toUtc(), tz.UTC), _remDetails, androidScheduleMode: mode);
        _speakAt(at.toUtc(), remTitle(r.$1, r.$2));
      }
    }
  }

  // ===== تذكير بالصيام والمناسبات (أمر المالك ٢ يناير ٢٠٢٧ ١١:١٣ ص، من مراجعة النواقص) =====
  // تذكير في الليلة السابقة للصيام: الاثنين والخميس، والأيام البيض، وعرفة، وتاسوعاء وعاشوراء، وستٍّ من شوال، واقتراب رمضان.
  // لا تذكير بصيام يوم يحرم صومه (العيدان وأيام التشريق) ولا بالاثنين والخميس في رمضان.
  static const _fastBase = 7900; // 7900–7959
  static const fastKinds = <(String key, String label)>[
    ('monthu', 'صيام الاثنين والخميس'),
    ('white', 'صيام الأيام البيض (١٣ و١٤ و١٥ من الشهر الهجري)'),
    ('arafah', 'صيام يوم عرفة'),
    ('ashura', 'صيام تاسوعاء وعاشوراء'),
    ('shawwal', 'صيام ستٍّ من شوال'),
    ('ramadan', 'اقتراب شهر رمضان'),
  ];
  static bool fastOn(SharedPreferences p, String k) => p.getBool('fast_${k}_on') ?? false;
  static int fastMinute(SharedPreferences p) => p.getInt('fast_min') ?? 21 * 60;

  /// نص تذكير الليلة السابقة لليوم [next] (بالتقويم الهجري المعتمد في التطبيق)، أو null
  static (String, String)? fastReminderFor(SharedPreferences p, DateTime next) {
    final h = hijriOf(next);
    final m = h.hMonth, d = h.hDay;
    final forbidden = (m == 10 && d == 1) || (m == 12 && d >= 10 && d <= 13);
    if (forbidden) return null;
    if (fastOn(p, 'arafah') && m == 12 && d == 9) return ('غداً يوم عرفة', 'تذكير بصيام يوم عرفة غداً.');
    if (fastOn(p, 'ashura') && m == 1 && (d == 9 || d == 10)) return (d == 9 ? 'غداً تاسوعاء' : 'غداً عاشوراء', 'تذكير بصيام ${d == 9 ? 'تاسوعاء' : 'عاشوراء'} غداً.');
    if (fastOn(p, 'white') && m != 9 && d >= 13 && d <= 15) return ('غداً من الأيام البيض', 'تذكير بصيام الأيام البيض: غداً ${digits(d, true)} من الشهر الهجري.');
    if (fastOn(p, 'monthu') && m != 9 && (next.weekday == DateTime.monday || next.weekday == DateTime.thursday)) {
      final w = next.weekday == DateTime.monday ? 'الاثنين' : 'الخميس';
      return ('غداً $w', 'تذكير بصيام يوم $w غداً.');
    }
    if (fastOn(p, 'shawwal') && m == 10 && d == 2) return ('صيام ستٍّ من شوال', 'تذكير بصيام ستٍّ من شوال، تبدأ من الغد.');
    if (fastOn(p, 'ramadan') && m == 8 && d == 29) return ('اقترب شهر رمضان', 'غداً أو بعد غدٍ أول رمضان بحسب رؤية الهلال.');
    return null;
  }

  static Future<void> _scheduleFasting(SharedPreferences p, AndroidScheduleMode mode) async {
    for (final x in await _plugin.pendingNotificationRequests()) {
      if (x.id >= _fastBase && x.id < _fastBase + 60) await _plugin.cancel(x.id);
    }
    if (!fastKinds.any((k) => fastOn(p, k.$1))) return;
    final now = DateTime.now();
    final m = fastMinute(p);
    for (var d = 0; d < 21; d++) {
      final day = now.add(Duration(days: d));
      final r = fastReminderFor(p, DateTime(day.year, day.month, day.day, 12).add(const Duration(days: 1)));
      if (r == null) continue;
      final at = DateTime(day.year, day.month, day.day, m ~/ 60, m % 60);
      if (!at.isAfter(now.add(const Duration(seconds: 30)))) continue;
      await _plugin.zonedSchedule(_fastBase + d, r.$1, r.$2, tz.TZDateTime.from(at.toUtc(), tz.UTC), _remDetails, androidScheduleMode: mode);
    }
  }

  // ===== تذكير بالأذكار طوال اليوم (أمر المالك ٢٨ ديسمبر ١:١٤ م) =====
  // «تنبيهات اذكار للمستخدم مثل سبحان الله والحمدلله والله أكبر او استغفار او الصلاة على النبي…»
  // إشعار فيه الذكر ويُنطق بصوت رجل، كل مدة يختارها المستخدم بين ساعتين يحددهما، والأذكار تتناوب بالترتيب.
  static const _dhkBase = 7700; // 7700–7764 (كان 7600 فيتداخل مع إشعار الصلاة القادمة 7600–7640)
  static const _dhkMax = 64;
  static const dhikrChoices = <(String id, String text)>[
    ('subhan', 'سُبْحَانَ اللَّهِ'),
    ('hamd', 'الْحَمْدُ لِلَّهِ'),
    ('akbar', 'اللَّهُ أَكْبَرُ'),
    ('istighfar', 'أَسْتَغْفِرُ اللَّهَ'),
    ('salat', 'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ'),
    ('tahlil', 'لَا إِلَهَ إِلَّا اللَّهُ'),
    ('hawqala', 'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ'),
    ('subhanbihamdih', 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ'),
    // أذكار سجّلها الشيخ وحيد بصوته (١ يناير ٢٠٢٧)، ونصّها كما قالها في التسجيل — أمر المالك: «ضع كل شيء كما قال في التسجيل الصوتي»
    ('baqiyat', 'سُبْحَانَ اللَّهِ، وَالْحَمْدُ لِلَّهِ، وَلَا إِلَهَ إِلَّا اللَّهُ، وَاللَّهُ أَكْبَرُ'),
    ('tawbah', 'رَبِّ اغْفِرْ لِي وَتُبْ عَلَيَّ، إِنَّكَ أَنْتَ التَّوَّابُ الرَّحِيمُ'),
    ('zalamtu', 'اللَّهُمَّ إِنِّي ظَلَمْتُ نَفْسِي ظُلْمًا كَثِيرًا، وَلَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ، فَاغْفِرْ لِي مَغْفِرَةً مِنْ عِنْدِكَ، إِنَّكَ أَنْتَ الْغَفُورُ الرَّحِيمُ'),
    ('tawakkul', 'اللَّهُمَّ عَلَيْكَ تَوَكَّلْتُ'),
    ('hayy', 'يَا حَيُّ يَا قَيُّومُ، بِرَحْمَتِكَ أَسْتَغِيثُ، أَصْلِحْ لِي شَأْنِي كُلَّهُ، وَلَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ'),
  ];
  static const dhkEveryChoices = [15, 30, 60, 120, 180];
  static bool dhkOn(SharedPreferences p) => p.getBool('dhk_on') ?? false;
  static int dhkEvery(SharedPreferences p) => p.getInt('dhk_every') ?? 30;
  static int dhkFrom(SharedPreferences p) => p.getInt('dhk_from') ?? 8 * 60;
  static int dhkTo(SharedPreferences p) => p.getInt('dhk_to') ?? 22 * 60;
  static bool dhkSay(SharedPreferences p) => p.getBool('dhk_say') ?? true;
  static bool dhkCustom(SharedPreferences p) => p.getBool('dhk_custom') ?? false;
  static List<String> dhkPicked(SharedPreferences p) => p.getStringList('dhk_list') ?? const ['subhan', 'hamd', 'akbar', 'istighfar', 'salat'];

  /// نصوص الأذكار المختارة بالترتيب، ومعها أذكار المسبحة التي أضافها المستخدم إن اختارها.
  static List<String> dhkTexts(SharedPreferences p) {
    final picked = dhkPicked(p);
    final l = [for (final d in dhikrChoices) if (picked.contains(d.$1)) d.$2];
    if (dhkCustom(p)) {
      try {
        for (final j in jsonDecode(p.getString('tasbih_items') ?? '[]') as List) {
          if (j is Map && j['custom'] == true && (j['text'] as String? ?? '').trim().isNotEmpty) l.add((j['text'] as String).trim());
        }
      } catch (_) {}
    }
    return l;
  }

  static const _dhkDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'dhikr_reminders_v1',
      'تذكير بالأذكار',
      channelDescription: 'تذكير بذكر الله طوال اليوم',
      importance: Importance.high,
      priority: Priority.high,
      ticker: 'ذكر',
    ),
  );
  static const dhkTitle = 'اذكر الله';

  /// أوقات التذكير القادمة (٦٤ على الأكثر) بين الساعتين المختارتين، والذكر يتناوب بحسب الوقت.
  static List<(DateTime, String)> dhkTimes(SharedPreferences p, DateTime now) {
    final texts = dhkTexts(p);
    if (!dhkOn(p) || texts.isEmpty) return const [];
    final every = dhkEvery(p).clamp(5, 24 * 60), from = dhkFrom(p), to = dhkTo(p);
    final out = <(DateTime, String)>[];
    for (var d = 0; d < 4 && out.length < _dhkMax; d++) {
      final day = DateTime(now.year, now.month, now.day).add(Duration(days: d));
      final end = to > from ? to : to + 24 * 60; // إن كانت النهاية بعد منتصف الليل
      for (var m = from; m <= end && out.length < _dhkMax; m += every) {
        final at = day.add(Duration(minutes: m));
        if (!at.isAfter(now.add(const Duration(seconds: 30)))) continue;
        final k = (at.millisecondsSinceEpoch ~/ 60000 ~/ every) % texts.length;
        out.add((at, texts[k]));
      }
    }
    return out;
  }

  static Future<void> _scheduleDhikr(SharedPreferences p, AndroidScheduleMode mode) async {
    for (final x in await _plugin.pendingNotificationRequests()) {
      if (x.id >= _dhkBase && x.id < _dhkBase + _dhkMax) await _plugin.cancel(x.id);
    }
    final say = dhkSay(p);
    for (final (i, (at, text)) in dhkTimes(p, DateTime.now()).indexed) {
      await _plugin.zonedSchedule(_dhkBase + i, dhkTitle, text, tz.TZDateTime.from(at.toUtc(), tz.UTC), _dhkDetails, androidScheduleMode: mode);
      if (say) _spoken.add({'at': at.toUtc().millisecondsSinceEpoch, 'sound': clipFor(text) == null ? dhikrSoundAt(i) : '', if (clipFor(text) != null) 'clip': clipFor(text)!, 'say': '', 'title': text, 'body': '', 'alarm': _remSilent, 'vib': false, 'level': _level, 'quiet': true});
    }
  }

  static Future<int> dhkPendingCount() async {
    if (!supported) return 0;
    await init();
    final l = await _plugin.pendingNotificationRequests();
    return l.where((x) => x.id >= _dhkBase && x.id < _dhkBase + _dhkMax).length;
  }

  /// زر «جرّب التذكير الآن»: إشعار بالذكر الأول، ونطقه بصوت رجل إن كان النطق مفعّلاً.
  static Future<void> testDhikr(SharedPreferences p) async {
    final texts = dhkTexts(p);
    final text = texts.isEmpty ? dhikrChoices.first.$2 : texts.first;
    if (!supported) return;
    await init();
    await _plugin.show(_dhkBase + _dhkMax, dhkTitle, text, _dhkDetails);
    if (dhkSay(p)) {
      loadOpts(p);
      await NativeBridge.adhanNow({'sound': clipFor(text) == null ? _alertSnd : '', if (clipFor(text) != null) 'clip': clipFor(text)!, 'say': '', 'title': text, 'body': '', 'alarm': _remSilent, 'vib': false, 'level': _level, 'quiet': true});
    }
  }

  /// عدد التذكيرات المرتّبة.
  static Future<int> remPendingCount() async {
    if (!supported) return 0;
    await init();
    final l = await _plugin.pendingNotificationRequests();
    return l.where((x) => x.id >= _remBase && x.id < _remBase + 28).length;
  }

  /// يرتّب تنبيهات الأيام السبعة القادمة: الأذان (٣٥ على الأكثر)، والتنبيه قبله،
  /// ثم الصامت بعده، ويحدّث مصغّرة المواقيت. يعيد عدد تنبيهات الأذان.
  static Future<int> reschedule(SharedPreferences p, ({String name, double lat, double lng, double tz, String method}) place) async {
    if (!usable) return 0;
    await init();
    if (DesktopAdhan.on) DesktopAdhan.clearText();
    // إن لم يتغيّر شيء منذ آخر ترتيب اليوم (المكان والإعدادات والتنبيهات باقية) فلا يُعاد الترتيب:
    // كل تنبيه يُرتَّب يعيد كتابة قائمة التنبيهات المحفوظة، فإعادة الترتيب عند كل فتح لشاشة الأذان
    // كانت تشغل الهاتف عشرات الثواني فلا تتحرك الصفحة (اختبار الإصدار ٤٧)
    final today = DateTime.now();
    final keys = p.getKeys().where((k) => RegExp(r'^(adhan_|pre_|fri_|sunrise_|qiyam_|rem_|dhk_|wake_|tasbih_items|next_on|asr_hanafi|adj_|silent_|palarm_|fast_)').hasMatch(k)).toList()..sort();
    // بلاغ المالك (١ يناير ٢٠٢٧ ١٠:٠٢ م): سُمع نداء الفجر في غير وقته بعد التحديث — كانت تنبيهات الإصدار السابق
    // تبقى مرتَّبة يومَ التحديث لأن التوقيع لا يتغيّر؛ فصار رقم البناء جزءاً من التوقيع ليُعاد الترتيب بقواعد الإصدار الجديد فور فتحه
    final sig = jsonEncode(["v2-native", const String.fromEnvironment('APP_BUILD', defaultValue: 'dev'), today.year, today.month, today.day, place.lat, place.lng, place.tz, place.method, for (final k in keys) [k, p.get(k)]]);
    final pendNow = (await _plugin.pendingNotificationRequests()).length;
    if (!DesktopAdhan.on && p.getString('sched_sig') == sig && pendNow >= (p.getInt('sched_pending') ?? 1 << 30)) {
      await NativeBridge.updateWidget(place);
      return p.getInt('sched_n') ?? 0;
    }
    // يُلغى المرتَّب فعلاً فقط (لا ٢١٤ إلغاءً): كل إلغاء يعيد كتابة قائمة التنبيهات المحفوظة،
    // فكان الإلغاء الكامل يشغل الهاتف ثواني فلا تتحرك الصفحة (اختبار الإصدار ٤٦)
    final pend = {for (final x in await _plugin.pendingNotificationRequests()) x.id};
    bool mine(int id) => (id >= _base && id < _base + 100) || (id >= _preBase && id < _preBase + 100) || (id >= _friBase && id < _friBase + 7) || (id >= _sunBase && id < _sunBase + 7) || (id >= _qiyBase && id < _qiyBase + 7) || (id >= _duhaBase && id < _duhaBase + 7);
    for (final id in pend.where(mine)) {
      await _plugin.cancel(id);
    }
    final mode = (await exactAllowed()) ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle;
    loadOpts(p);
    final now = DateTime.now().toUtc();
    final pre = preMinutes(p);
    final jobs = <(int, DateTime, Muezzin, String, String)>[];
    _spoken.clear();
    var n = 0;
    for (var d = 0; d < 7; d++) {
      final day = DateTime.now().add(Duration(days: d));
      final t = prayerTimes(day, place.lat, place.lng, place.tz, place.method);
      if (day.weekday == DateTime.friday && fridayOn(p)) {
        final mg = DateTime.utc(day.year, day.month, day.day).add(Duration(minutes: ((t['maghrib']! - place.tz) * 60).round()));
        final at = mg.subtract(const Duration(hours: 1));
        if (at.isAfter(now.add(const Duration(seconds: 30)))) {
          await _plugin.zonedSchedule(_friBase + d, fridayTitle, fridayBody, tz.TZDateTime.from(at, tz.UTC), _friDetails, androidScheduleMode: mode);
          _speakAt(at, fridayTitle);
        }
      }
      if (qiyamOn(p)) {
        final next = day.add(const Duration(days: 1));
        final t2 = prayerTimes(next, place.lat, place.lng, place.tz, place.method);
        final mg = DateTime.utc(day.year, day.month, day.day).add(Duration(minutes: ((t['maghrib']! - place.tz) * 60).round()));
        final fj = DateTime.utc(next.year, next.month, next.day).add(Duration(minutes: ((t2['fajr']! - place.tz) * 60).round()));
        final at = qiyamAt(mg, fj, qiyamMode(p));
        if (qiyamOn(p) && at.isAfter(now.add(const Duration(seconds: 30)))) {
          await _plugin.zonedSchedule(_qiyBase + d, qiyamTitle, qiyamBodyFor(qiyamMode(p)), tz.TZDateTime.from(at, tz.UTC), _qiyDetails, androidScheduleMode: mode);
          _speakAt(at, qiyamTitle);
        }
      }
      if (sunriseOn(p)) {
        final sr = DateTime.utc(day.year, day.month, day.day).add(Duration(minutes: ((t['sunrise']! - place.tz) * 60).round()));
        if (sr.isAfter(now.add(const Duration(seconds: 30)))) {
          await _plugin.zonedSchedule(_sunBase + d, sunriseTitle, '$sunriseBody\nحسب توقيت ${place.name}', tz.TZDateTime.from(sr, tz.UTC), _sunDetails,
              androidScheduleMode: mode);
          _speakAt(sr, sunriseTitle);
        }
        final du = sr.add(const Duration(minutes: 15));
        if (du.isAfter(now.add(const Duration(seconds: 30)))) {
          await _plugin.zonedSchedule(_duhaBase + d, duhaTitle, 'حسب توقيت ${place.name}', tz.TZDateTime.from(du, tz.UTC), _duhaDetails, androidScheduleMode: mode);
          _speakAt(du, duhaTitle);
        }
      }
      // منبّه قيام الليل والتبكير إلى الجمعة: في الساعة التي ضبطها المستخدم
      DateTime localAt(int m) => DateTime.utc(day.year, day.month, day.day).add(Duration(minutes: (m - place.tz * 60).round()));
      if (wakeOn(p, 'qiyam')) {
        final at = localAt(wakeMin(p, 'qiyam'));
        if (at.isAfter(now.add(const Duration(seconds: 30)))) jobs.add((100 + d * 4 + 3, at, wakeRing(p, 'qiyam'), wakeTitleFor('qiyam'), qiyamWakeBody));
      }
      if (day.weekday == DateTime.friday && wakeOn(p, 'jumuah')) {
        final at = localAt(wakeMin(p, 'jumuah'));
        if (at.isAfter(now.add(const Duration(seconds: 30)))) jobs.add((97, at, wakeRing(p, 'jumuah'), wakeTitleFor('jumuah'), 'حان وقت التبكير إلى صلاة الجمعة'));
      }
      // منبّهات كل صلاة كما اختارها المستخدم (عند الأذان للصلوات هو الأذان نفسه)
      for (final (ki, k) in prayerAlarmKeys.indexed) {
        final offs = prayerAlarms(p, k).where((o) => o != 0 || k == 'sunrise').toList()..sort();
        if (offs.isEmpty) continue;
        final base = DateTime.utc(day.year, day.month, day.day).add(Duration(minutes: ((t[k]! - place.tz) * 60).round()));
        for (final (oi, o) in offs.take(6).indexed) {
          final at = base.add(Duration(minutes: o));
          if (at.isAfter(now.add(const Duration(seconds: 30)))) {
            jobs.add((200 + d * 40 + ki * 6 + oi, at, prayerAlarmRing(p, k), alarmTitle(k, o), 'منبّه ${prayerName(k)} – حسب توقيت ${place.name}'));
          }
        }
      }
      for (final k in prayers) {
        // منبّه السحور يعمل ولو أُطفئ أذان الفجر
        if (k == 'fajr' && wakeOn(p, 'suhoor')) {
          final fa = DateTime.utc(day.year, day.month, day.day).add(Duration(minutes: ((t[k]! - place.tz) * 60).round()));
          final suhoorAt = fa.subtract(const Duration(minutes: suhoorBeforeMin));
          if (suhoorAt.isAfter(now.add(const Duration(seconds: 30)))) {
            jobs.add((100 + d * 4, suhoorAt, wakeRing(p, 'suhoor'), wakeTitleFor('suhoor'), 'قبل أذان الفجر بـ$suhoorBeforeMin دقيقة – حسب توقيت ${place.name}'));
          }
        }
        if (!prayerOn(p, k)) continue;
        final at = DateTime.utc(day.year, day.month, day.day).add(Duration(minutes: ((t[k]! - place.tz) * 60).round()));
        final id = d * 5 + prayers.indexOf(k);
        if (enabled(p) && at.isAfter(now.add(const Duration(seconds: 30)))) {
          final m = k == 'fajr' ? fajrMuezzin(p) : muezzin(p);
          jobs.add((id, at, m, 'الآن حان وقت صلاة ${prayerAr[k]}', 'حسب توقيت ${place.name} – ${m.ar}'));
          n++;
        }
        final wakeAt = at.add(const Duration(minutes: wakeAfterMin));
        if ((k == 'fajr' || k == 'dhuhr' || k == 'asr') && wakeOn(p, k) && wakeAt.isAfter(now.add(const Duration(seconds: 30)))) {
          jobs.add((k == 'fajr' ? 90 + d : 100 + d * 4 + (k == 'dhuhr' ? 1 : 2), wakeAt, wakeRing(p, k), wakeTitleFor(k), 'حسب توقيت ${place.name}'));
        }
        final before = at.subtract(Duration(minutes: pre));
        if (preOn(p) && before.isAfter(now.add(const Duration(seconds: 30)))) {
          await _plugin.zonedSchedule(
            _preBase + id,
            preTitle(pre, k),
            'استعدّ للصلاة: توضّأ وتهيّأ – حسب توقيت ${place.name}',
            tz.TZDateTime.from(before, tz.UTC),
            _preDetails,
            androidScheduleMode: mode,
          );
          // أمر الشيخ وحيد (١ يناير ٢٠٢٧ ٥:٢٨ ص): «باقي ربع ساعة على صلاة كذا أفضل من اقترب موعد الصلاة» —
          // نص التنبيه بعدد الدقائق واسم الصلاة، ورنّة الشيخ لهذه الصلاة بدل تسجيل «اقترب موعد الصلاة»
          _soundAt(before, preTitle(pre, k), prayerAlarmRing(p, k).sound);
        }
      }
    }
    // الأذان بمشغّل أندرويد (زر الصوت يرفعه ولا يوقفه)، وإن تعذّر فإشعار بصوت الأذان كما كان
    await _scheduleReminders(p, mode);
    await _scheduleFasting(p, mode);
    await _scheduleDhikr(p, mode);
    // الأذان والتنبيهات المنطوقة مرتّبة بالوقت، فالأقرب أولاً
    final all = [for (final j in jobs) _job(j.$3, j.$4, j.$5, at: j.$2), ..._spoken]..sort((a, b) => (a['at'] as int).compareTo(b['at'] as int));
    // على الكمبيوتر: يرفعها مؤقّت التطبيق بالأصوات نفسها
    final native = DesktopAdhan.on ? DesktopAdhan.setJobs(all) : await NativeBridge.adhanSchedule(all);
    if (native == null) {
      for (final j in jobs) {
        await _plugin.zonedSchedule(_base + j.$1, j.$4, j.$5, tz.TZDateTime.from(j.$2, tz.UTC), _details(j.$3), androidScheduleMode: mode);
      }
    }
    await _scheduleNext(p, place, mode);
    await NativeBridge.scheduleSilent(p, place);
    await NativeBridge.updateWidget(place);
    await p.setString('sched_sig', sig);
    await p.setInt('sched_n', n);
    // ما بقي مرتَّباً الآن، ناقص هامش لما يُطلق من التنبيهات خلال اليوم قبل الفتح التالي
    await p.setInt('sched_pending', ((await _plugin.pendingNotificationRequests()).length - 12).clamp(0, 1 << 30));
    return n;
  }

  /// «ربع ساعة» و«نصف ساعة» و«ساعة» بدل الأرقام حيث يصلح (أمر الشيخ وحيد ١ يناير ٢٠٢٧)
  static String span(int m) => m == 15 ? 'ربع ساعة' : m == 30 ? 'نصف ساعة' : m == 45 ? 'ثلاثة أرباع ساعة' : m == 60 ? 'ساعة' : _mins(m);
  /// «باقي ربع ساعة على صلاة الظهر»
  static String preTitle(int m, String k) => 'باقي ${span(m)} على ${k == 'sunrise' ? 'الشروق' : 'صلاة ${prayerAr[k]}'}';

  static String _mins(int m) => m == 1
      ? 'دقيقة'
      : m == 2
          ? 'دقيقتان'
          : m <= 10
              ? '${digits(m, true)} دقائق'
              : m == 15
                  ? 'ربع ساعة'
                  : m == 30
                      ? 'نصف ساعة'
                      : '${digits(m, true)} دقيقة';

  /// عدد تنبيهات «قبل الأذان» المرتّبة.
  static Future<int> prePendingCount() async {
    if (!supported) return 0;
    await init();
    final l = await _plugin.pendingNotificationRequests();
    return l.where((x) => x.id >= _preBase && x.id < _preBase + 100).length;
  }

  /// عدد تنبيهات «آخر ساعة من الجمعة» المرتّبة.
  static Future<int> fridayPendingCount() async {
    if (!supported) return 0;
    await init();
    final l = await _plugin.pendingNotificationRequests();
    return l.where((x) => x.id >= _friBase && x.id < _friBase + 7).length;
  }

  /// تجربة تنبيه الجمعة فوراً.
  static Future<void> testFriday() async {
    if (!supported) return;
    await init();
    await _plugin.show(_friBase + 7, fridayTitle, fridayBody, _friDetails);
  }

  /// مهمة لمشغّل الأذان في أندرويد: الصوت والنص، ويُسمع في الصامت إن اختار ذلك المستخدم، ومع الاهتزاز إن اختاره.
  static Map<String, Object> _job(Muezzin m, String title, String body, {DateTime? at}) => {
        if (at != null) 'at': at.millisecondsSinceEpoch,
        'sound': m.sound,
        if (clipFor(title) != null) 'clip': clipFor(title)!,
        'title': title,
        'body': body,
        'alarm': _inSilent,
        'flip': _flip,
        'shake': _shake,
        'wake': _wake,
        'vib': _vib,
        'level': _level,
      };

  /// تجربة: أذان بعد [seconds] ثانية (أو فوراً) بصوت المؤذن المختار.
  static Future<void> test(Muezzin m, {int seconds = 0}) async {
    if (!usable) return;
    await init();
    if (DesktopAdhan.on) {
      final j = _job(m, 'تجربة الأذان', m.ar);
      if (seconds <= 0) {
        await DesktopAdhan.play(j);
      } else {
        Future.delayed(Duration(seconds: seconds), () => DesktopAdhan.play(j));
      }
      return;
    }
    if (await NativeBridge.adhanNow(_job(m, 'تجربة الأذان', '${m.ar} — اضغط زر رفع الصوت: يعلو الأذان ولا يتوقف'), seconds: seconds) == true) return;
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
    if (DesktopAdhan.on) return DesktopAdhan.stop();
    if (!supported) return;
    await NativeBridge.adhanStop();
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
    // الأذانات في مشغّل أندرويد، وما بقي منها إشعاراتٍ (إن تعذّر المشغّل)
    return l.where((x) => x.id >= _base && x.id < _base + 100).length + (await NativeBridge.adhanCount() ?? 0);
  }
}


/// واجهة التنبيهات: في أندرويد إضافة التنبيهات كما كانت، وعلى الكمبيوتر تُسلَّم التنبيهات النصّية لمؤقّت التطبيق
class _Notif {
  final _p = FlutterLocalNotificationsPlugin();
  bool get _desk => DesktopAdhan.on;
  // إشعار «الصلاة القادمة» الدائم خاص بالهاتف
  bool _skip(int id) => id >= 7600 && id < 7650;

  Future<bool?> initialize(InitializationSettings s) => _desk ? Future.value(true) : _p.initialize(s);
  T? resolvePlatformSpecificImplementation<T extends FlutterLocalNotificationsPlatform>() => _desk ? null : _p.resolvePlatformSpecificImplementation<T>();
  Future<List<PendingNotificationRequest>> pendingNotificationRequests() async => _desk ? const [] : _p.pendingNotificationRequests();
  Future<void> cancel(int id) async {
    if (!_desk) await _p.cancel(id);
  }

  Future<void> show(int id, String? title, String? body, NotificationDetails? d) async {
    if (!_desk) return _p.show(id, title, body, d);
    if (_skip(id)) return;
    await DesktopAdhan.play({'title': title ?? '', 'body': body ?? '', 'sound': '', 'clip': Adhan.clipFor(title ?? '') ?? ''});
  }

  Future<void> zonedSchedule(int id, String? title, String? body, tz.TZDateTime at, NotificationDetails d, {required AndroidScheduleMode androidScheduleMode}) async {
    if (!_desk) return _p.zonedSchedule(id, title, body, at, d, androidScheduleMode: androidScheduleMode);
    if (_skip(id)) return;
    DesktopAdhan.addText(DateTime.fromMillisecondsSinceEpoch(at.millisecondsSinceEpoch), title ?? '', body ?? '');
  }
}
