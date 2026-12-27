import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../screens/tools.dart' show fmtHour, hijriMonths, gregMonths;
import '../util/arabic.dart';
import 'prayer.dart';

/// قناة أندرويد (android_extra/kotlin/MainActivity.kt): الصامت بعد الأذان، ومصغّرة مواقيت الصلاة.
class NativeBridge {
  static const _ch = MethodChannel('org.waqf/native');
  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<T?> _call<T>(String m, [Map<String, Object?>? a]) async {
    if (!supported) return null;
    try {
      return await _ch.invokeMethod<T>(m, a);
    } catch (_) {
      return null;
    }
  }

  // ===== الصامت بعد الأذان =====
  static bool silentOn(SharedPreferences p) => p.getBool('silent_on') ?? false;
  static int silentMinutes(SharedPreferences p) => p.getInt('silent_min') ?? 60;
  /// بعد كم دقيقة من دخول الوقت يبدأ الصامت (حتى ينتهي الأذان).
  static const afterAdhanMin = 5;

  static Future<bool> hasDnd() async => await _call<bool>('hasDnd') ?? false;
  static Future<void> openDnd() async => _call('openDnd');
  static Future<bool> silentNow(int minutes) async => await _call<bool>('silentNow', {'minutes': minutes}) ?? false;
  static Future<int?> ringerMode() => _call<int>('ringerMode');

  // ===== تثبيت التحديث من داخل التطبيق (أمر المالك ٦ ديسمبر) =====
  static Future<bool> canInstall() async => await _call<bool>('canInstall') ?? false;
  static Future<void> installPermission() async => _call('installPermission');
  static Future<bool> installApk(String path) async => await _call<bool>('installApk', {'path': path}) ?? false;
  /// عدم إطفاء الشاشة أثناء قراءة المصحف.
  static Future<void> keepScreenOn(bool on) async => _call('keepScreenOn', {'on': on});
  /// أمر المالك (١٨ ديسمبر): تبقى التلاوة والشاشة مطفأة — خدمة أمامية مع إشعار «إيقاف التلاوة».
  /// «تحميل المصحف PDF»: حفظ الملف في «التنزيلات» (يعيد رابطه، أو 'perm' إن طُلب إذن التخزين)، ثم فتحه أو مشاركته.
  static Future<String?> pdfSave(String path, String name) async => _call<String>('pdfSave', {'path': path, 'name': name});
  static Future<bool> pdfOpen(String uri) async => await _call<bool>('pdfOpen', {'uri': uri}) ?? false;
  // البطاقات الدعوية: حفظ الصورة في معرض الهاتف ثم مشاركتها
  static Future<String?> imageSave(String path, String name) async => _call<String>('imageSave', {'path': path, 'name': name});
  static Future<bool> imageShare(String uri) async => await _call<bool>('imageShare', {'uri': uri}) ?? false;
  static Future<bool> pdfShare(String uri) async => await _call<bool>('pdfShare', {'uri': uri}) ?? false;
  static Future<void> recitationKeep(bool on, [String title = '']) async => _call('recitationKeep', {'on': on, 'title': title});
  /// يُستدعى حين يضغط المستخدم «إيقاف التلاوة» في الإشعار.
  static void onRecitationStop(void Function() f) {
    _onStop = f;
    _listen();
  }

  static void Function()? _onStop;
  static void Function(String text, bool fin)? _onSpeech;
  static void Function(String state)? _onSpeechState;
  static bool _bound = false;
  // معالج واحد لكل ما يأتي من أندرويد (إيقاف التلاوة، والكلام المسموع)
  static void _listen() {
    if (!supported || _bound) return;
    _bound = true;
    _ch.setMethodCallHandler((c) async {
      if (c.method == 'recitationStop') _onStop?.call();
      if (c.method == 'speech') {
        final m = Map<String, dynamic>.from(c.arguments as Map);
        _onSpeech?.call('${m['text'] ?? ''}', m['final'] == true);
      }
      if (c.method == 'speechState') _onSpeechState?.call('${(c.arguments as Map)['state']}');
      return null;
    });
  }

  /// «سمّعني وصحّح لي» و«ابحث بصوتك»: إذن الميكروفون، ثم الاستماع المستمر بالعربية حتى الإيقاف.
  static Future<bool> micPermission() async => await _call<bool>('micPerm') ?? false;
  static Future<bool> speechStart(void Function(String text, bool fin) onText, void Function(String state) onState) async {
    _onSpeech = onText;
    _onSpeechState = onState;
    _listen();
    return await _call<bool>('speechStart') ?? false;
  }

  static Future<void> speechStop() async {
    await _call('speechStop');
  }
  /// مشاركة نص (آية) عبر قائمة المشاركة في أندرويد.
  static Future<bool> shareText(String text) async => await _call<bool>('shareText', {'text': text}) ?? false;

  /// فترات الصامت للأيام السبعة القادمة: من (الوقت + ٥ دقائق) إلى (ذلك + المدة المختارة).
  static List<(int, int)> silentSlots(SharedPreferences p, ({String name, double lat, double lng, double tz, String method}) place, {DateTime? from}) {
    final now = (from ?? DateTime.now()).toUtc();
    final out = <(int, int)>[];
    final dur = silentMinutes(p);
    for (var d = 0; d < 7; d++) {
      final day = (from ?? DateTime.now()).add(Duration(days: d));
      final t = prayerTimes(day, place.lat, place.lng, place.tz, place.method);
      for (final k in const ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha']) {
        if (!(p.getBool('adhan_$k') ?? true)) continue;
        final at = DateTime.utc(day.year, day.month, day.day).add(Duration(minutes: ((t[k]! - place.tz) * 60).round() + afterAdhanMin));
        final end = at.add(Duration(minutes: dur));
        if (end.isAfter(now)) out.add((at.millisecondsSinceEpoch, end.millisecondsSinceEpoch));
      }
    }
    out.sort((a, b) => a.$1.compareTo(b.$1));
    return out.take(40).toList();
  }

  static Future<int> scheduleSilent(SharedPreferences p, ({String name, double lat, double lng, double tz, String method}) place) async {
    final slots = silentOn(p) ? silentSlots(p, place) : const <(int, int)>[];
    return await _call<int>('silentSchedule', {
          'slots': [for (final s in slots) [s.$1, s.$2]]
        }) ??
        0;
  }

  // ===== مشغّل الأذان (أمر المالك ١٦ ديسمبر ٥:٣٨ م): زر الصوت يرفع الأذان ولا يوقفه =====
  /// يرتّب الأذانات في مشغّل أندرويد؛ يعيد عددها، أو null إن تعذّر (فيُرتَّب الأذان إشعاراً كما كان).
  static Future<int?> adhanSchedule(List<Map<String, Object>> jobs) => _call<int>('adhanSchedule', {'jobs': jsonEncode(jobs)});
  static Future<bool?> adhanNow(Map<String, Object> job, {int seconds = 0}) => _call<bool>('adhanNow', {'job': jsonEncode(job), 'seconds': seconds});
  static Future<bool?> adhanStop() => _call<bool>('adhanStop');
  static Future<int?> adhanCount() => _call<int>('adhanCount');
  // صوت التنبيهات المنطوقة (أمر المالك ٢٧ ديسمبر ١٢:٠٢ م: «اريد في التنبيهات صوت رجل»)
  static Future<List<dynamic>?> ttsVoices() => _call<List<dynamic>>('ttsVoices');
  static Future<bool?> ttsSetVoice(String name) => _call<bool>('ttsSetVoice', {'name': name});
  static Future<bool?> ttsTry(String name, String text) => _call<bool>('ttsTry', {'name': name, 'text': text});

  // ===== مصغّرة مواقيت الصلاة =====
  /// بيانات ٧ أيام بنصوص جاهزة (أرقام عربية)، كما في بطاقة الرئيسية.
  static String widgetJson(({String name, double lat, double lng, double tz, String method}) place, {DateTime? from}) {
    final start = from ?? DateTime.now();
    const keys = ['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha'];
    const ar = {'fajr': 'الفجر', 'sunrise': 'الشروق', 'dhuhr': 'الظهر', 'asr': 'العصر', 'maghrib': 'المغرب', 'isha': 'العشاء'};
    const wd = ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
    final days = [];
    for (var d = 0; d < 7; d++) {
      final day = DateTime(start.year, start.month, start.day).add(Duration(days: d));
      final t = prayerTimes(day, place.lat, place.lng, place.tz, place.method);
      final h = hijriOf(day);
      days.add({
        'd': '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}',
        'hijri': '${digits(h.hDay, true)} ${hijriMonths(true)[h.hMonth - 1]} ${digits(h.hYear, true)}هـ',
        'greg': '${wd[day.weekday - 1]}، ${digits(day.day, true)} ${gregMonths(true)[day.month - 1]} ${digits(day.year, true)}م',
        't': [
          for (final k in keys)
            {
              'k': k,
              'n': ar[k],
              's': fmtHour(t[k]!, true),
              'ms': DateTime.utc(day.year, day.month, day.day).add(Duration(minutes: ((t[k]! - place.tz) * 60).round())).millisecondsSinceEpoch,
            }
        ],
      });
    }
    return jsonEncode({'place': place.name, 'days': days});
  }

  /// يحدّث المصغّرة؛ ويعيد عدد المصغّرات الموضوعة على الشاشة.
  static Future<int> updateWidget(({String name, double lat, double lng, double tz, String method}) place) async =>
      await _call<int>('widgetData', {'json': widgetJson(place)}) ?? 0;
  static Future<int> widgetCount() async => await _call<int>('widgetCount') ?? 0;
}
