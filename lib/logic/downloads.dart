import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import '../data/audio_store_stub.dart' if (dart.library.io) '../data/audio_store_io.dart' as audio;
import 'recitation.dart';
import '../config.dart';

/// اسم ملف الآية في EveryAyah وعلى الجهاز: 001007.mp3
String ayahFile(int s, int a) => '${s.toString().padLeft(3, '0')}${a.toString().padLeft(3, '0')}.mp3';
String reciterDir(Reciter r) => 'recitations/${r.folder}';

/// مصدر صوت الآية: الملف المحمّل إن وُجد، وإلا من الإنترنت.
Future<Uri> ayahSource(Reciter r, int s, int a) async {
  final p = await audio.localAudio('${reciterDir(r)}/${ayahFile(s, a)}');
  return p != null ? Uri.file(p) : ayahAudio(r, s, a);
}

/// أوقات آيات سورة لقارئ mp3quran: {آية: (بداية، نهاية)} بالميلي ثانية؛ من الجهاز إن حُمّلت، وإلا من الإنترنت.
final _timings = <String, Map<int, (int, int)>>{};
Future<Map<int, (int, int)>> surahTimings(Reciter r, int s) async {
  final k = '${r.id}:$s';
  if (_timings[k] != null) return _timings[k]!;
  final rel = '${reciterDir(r)}/${s.toString().padLeft(3, '0')}.json';
  var raw = await audio.readLocal(rel);
  if (raw == null) {
    final res = await http.get(timingUrl(r, s)).timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) throw Exception('timing ${res.statusCode}');
    raw = res.bodyBytes;
  }
  final m = <int, (int, int)>{};
  for (final x in jsonDecode(utf8.decode(raw)) as List) {
    final a = (x['ayah'] as num).toInt();
    if (a >= 1) m[a] = ((x['start_time'] as num).toInt(), (x['end_time'] as num).toInt());
  }
  if (m.isEmpty) throw Exception('no timing');
  return _timings[k] = m;
}

/// مصدر صوت الآية للمشغّل: ملف الآية (EveryAyah)، أو مقطع الآية من ملف السورة بأوقاتها (mp3quran).
Future<AudioSource> ayahAudioSource(Reciter r, int s, int a) async {
  if (!r.timed) return AudioSource.uri(await ayahSource(r, s, a));
  final t = (await surahTimings(r, s))[a];
  if (t == null) throw Exception('no ayah timing');
  final p = await audio.localAudio('${reciterDir(r)}/${s.toString().padLeft(3, '0')}.mp3');
  final u = p != null ? Uri.file(p) : surahAudio(r, s);
  return ClippingAudioSource(child: AudioSource.uri(u), start: Duration(milliseconds: t.$1), end: Duration(milliseconds: t.$2));
}

/// صوت ذكر أو باب من «حصن المسلم»: محلّي إن حُمّل.
String adhkarRel(String url) => 'adhkar/${Uri.parse(url).pathSegments.last}';
Future<Uri> adhkarSource(String url) async {
  final p = await audio.localAudio(adhkarRel(url));
  return p != null ? Uri.file(p) : Uri.parse(url);
}

/// مدير التحميل: مهمة واحدة في كل مرة (تلاوة سورة، أو المصحف كله لقارئ، أو صوت الأذكار)،
/// مع التقدّم والإلغاء. الملفات الموجودة لا تُحمَّل مرة أخرى، فالتحميل يُستأنف من حيث توقف.
class Downloads extends ChangeNotifier {
  Downloads._();
  static final instance = Downloads._();
  final _client = http.Client();

  String? task; // وصف المهمة الحالية
  String? key; // مفتاحها: rec:<id>:<سورة> أو rec:<id>:all أو adhkar
  int done = 0, total = 0, failed = 0;
  bool _cancel = false;
  String? lastError;

  bool get busy => key != null;
  /// التقدّم بالبايت (للملف الكبير الواحد) بدلاً من عدد الملفات.
  bool bytes = false;
  /// رقم الخادم الحالي (٠ الأول، ١ الاحتياطي) وعدد مرات إعادة المحاولة، لعرضها للمستخدم.
  int server = 0, retries = 0;
  double get progress => total == 0 ? 0 : done / total;

  void cancel() => _cancel = true;

  Future<bool> _run(String k, String title, List<(String url, String rel)> files) async {
    if (busy) return false;
    key = k;
    task = title;
    bytes = false;
    done = 0;
    failed = 0;
    total = files.length;
    _cancel = false;
    lastError = null;
    notifyListeners();
    var i = 0;
    Future<void> worker() async {
      while (!_cancel) {
        final j = i++;
        if (j >= files.length) return;
        final (url, rel) = files[j];
        if (await audio.localAudio(rel) == null) {
          var ok = false;
          final urls = Flavor.mirrors(url);
          for (var attempt = 0; attempt < 3 && !ok && !_cancel; attempt++) {
            for (final u in urls) {
              if (ok) break;
              try {
                // ملف سورة كاملة (قرّاء mp3quran) أكبر بكثير من ملف آية
                final r = await _client.get(Uri.parse(u)).timeout(Duration(seconds: u.contains('mp3quran.net/audio/') ? 900 : 60));
                if (r.statusCode == 200 && r.bodyBytes.length > 500) {
                  await audio.saveAudio(rel, r.bodyBytes);
                  ok = true;
                } else {
                  lastError = 'HTTP ${r.statusCode}';
                }
              } catch (e) {
                lastError = '$e';
              }
            }
          }
          if (!ok) failed++;
        }
        done++;
        if (done % 3 == 0 || done == total) notifyListeners();
      }
    }

    await Future.wait([for (var w = 0; w < 4; w++) worker()]);
    final ok = !_cancel && failed == 0;
    key = null;
    task = null;
    notifyListeners();
    return ok;
  }

  /// ملفات سورة للتحميل: ملف لكل آية، أو لقرّاء mp3quran ملف السورة مع أوقات آياتها.
  List<(String, String)> _surahFiles(Reciter r, int s, int ayahs) => r.timed
      ? [
          (surahAudio(r, s).toString(), '${reciterDir(r)}/${s.toString().padLeft(3, '0')}.mp3'),
          (timingUrl(r, s).toString(), '${reciterDir(r)}/${s.toString().padLeft(3, '0')}.json'),
        ]
      : [for (var a = 1; a <= ayahs; a++) (ayahAudio(r, s, a).toString(), '${reciterDir(r)}/${ayahFile(s, a)}')];

  Future<bool> surah(Reciter r, int s, int ayahs, String name) {
    final q = reciterFor(r, s);
    return _run('rec:${q.id}:$s', 'سورة $name – ${q.ar}', _surahFiles(q, s, ayahs));
  }

  Future<bool> wholeQuran(Reciter r, List<int> ayahCounts) => _run('rec:${r.id}:all', 'المصحف كاملاً – ${r.ar}', [
        for (var s = 1; s <= 114; s++)
          if (r.hasSurah(s)) ..._surahFiles(r, s, ayahCounts[s - 1]),
      ]);

  Future<bool> adhkar(List<String> urls) => _run('adhkar', 'صوت الأذكار والأدعية', [for (final u in urls) (u, adhkarRel(u))]);

  /// ملف كبير واحد (كتاب، أو الكتب الستة) بالتقدّم بالبايت.
  Future<bool> bigFile(String k, String title, String url, String rel) async {
    if (busy) return false;
    key = k;
    task = title;
    bytes = true;
    done = 0;
    total = 0;
    failed = 0;
    _cancel = false;
    lastError = null;
    notifyListeners();
    var last = DateTime.now();
    var ok = false;
    final urls = Flavor.mirrors(url);
    // يستمر ما دام التحميل يتقدّم؛ وعند التعثّر ينتقل إلى الخادم الآخر، ويتوقف بعد ٤ تعثّرات متتالية لكل خادم.
    var i = 0, stalls = 0;
    while (!ok && !_cancel && stalls < 4 * urls.length) {
      final before = await audio.partSize(rel);
      server = i % urls.length;
      ok = await audio.fetchTo(urls[i % urls.length], rel, (g, t) {
        done = g;
        total = t;
        if (DateTime.now().difference(last).inMilliseconds > 250) {
          last = DateTime.now();
          notifyListeners();
        }
      }, () => _cancel);
      if (!ok && !_cancel) {
        final after = await audio.partSize(rel);
        if (after > before) {
          stalls = 0; // تقدّم ثم انقطع: نستكمل من نفس الخادم
        } else {
          stalls++;
          i++;
          retries++;
          notifyListeners();
          await Future<void>.delayed(const Duration(seconds: 2));
        }
      }
    }
    server = 0;
    retries = 0;
    if (!ok) failed = 1;
    key = null;
    task = null;
    bytes = false;
    notifyListeners();
    return ok && !_cancel;
  }

  /// صفحات مصحف المدينة (للنسخة الخفيفة): 604 صورة.
  static String mushafRel(int p, String ext) => 'mushaf/page${p.toString().padLeft(3, '0')}.$ext';
  static String mushafUrl(int p, String ext) => '${Flavor.raw}assets/mushaf/pages/page${p.toString().padLeft(3, '0')}.$ext';
  Future<bool> mushafPages([String ext = 'jpg']) =>
      _run('mushaf', 'صفحات المصحف', [for (var p = 1; p <= 604; p++) (mushafUrl(p, ext), mushafRel(p, ext))]);
  static Future<int> mushafCount() => audio.countFiles('mushaf');

  /// الكتب الستة (للنسخة الخفيفة): ملف واحد للبحث دون إنترنت.
  static const sixRel = 'data/six_books.json';
  Future<bool> sixBooks() => bigFile('six', 'الكتب الستة', '${Flavor.raw}assets/data/six_books.json', sixRel);
  static Future<bool> hasSix() async => await audio.localAudio(sixRel) != null;

  /// كتب الشيخ وحيد بالي (PDF).
  static String bookRel(String id) => 'books/$id.pdf';
  static String bookUrl(String id) => '${Flavor.raw}books/waheed/$id.pdf';
  Future<bool> book(String id, String title) => bigFile('book:$id', title, bookUrl(id), bookRel(id));
  /// مسار الكتاب على الجهاز؛ والكتب الصغيرة المضمّنة في التطبيق تُنسخ من داخله فوراً دون إنترنت.
  static Future<String?> bookPath(String id) async {
    final p = await audio.localAudio(bookRel(id));
    if (p != null) return p;
    try {
      final d = await rootBundle.load('assets/books/pdf/$id.pdf');
      await audio.saveAudio(bookRel(id), d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes));
      return audio.localAudio(bookRel(id));
    } catch (_) {
      return null;
    }
  }
  static Future<bool> bookBundled(String id) async {
    try {
      await rootBundle.load('assets/books/pdf/$id.pdf');
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<List<int>?> readLocal(String rel) => audio.readLocal(rel);
  static Future<void> saveLocal(String rel, List<int> b) => audio.saveAudio(rel, b);

  /// عدد آيات كل سورة المحمّلة لقارئ.
  static Future<Map<int, int>> reciterStatus(Reciter r, [List<int>? ayahCounts]) async {
    final names = await audio.audioNames(reciterDir(r));
    final m = <int, int>{};
    if (r.timed) {
      // سورة مكتملة = ملفها وأوقاتها؛ تُعدّ آياتها كلها محمّلة
      for (final n in names.where((n) => n.endsWith('.mp3'))) {
        final s = int.tryParse(n.substring(0, 3));
        if (s != null && names.contains('${n.substring(0, 3)}.json')) m[s] = ayahCounts != null ? ayahCounts[s - 1] : 1;
      }
      return m;
    }
    for (final n in names) {
      final s = int.tryParse(n.substring(0, 3));
      if (s != null) m[s] = (m[s] ?? 0) + 1;
    }
    return m;
  }

  static Future<int> adhkarCount() async => (await audio.audioNames('adhkar')).length;
  static Future<int> sizeOf([String dir = '']) => audio.audioSize(dir);
  static Future<void> delete(String rel) => audio.deleteAudio(rel);
  static bool get supported => audio.audioSupported;
}
