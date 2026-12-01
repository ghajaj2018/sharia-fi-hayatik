import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../data/audio_store_stub.dart' if (dart.library.io) '../data/audio_store_io.dart' as audio;
import 'recitation.dart';

/// اسم ملف الآية في EveryAyah وعلى الجهاز: 001007.mp3
String ayahFile(int s, int a) => '${s.toString().padLeft(3, '0')}${a.toString().padLeft(3, '0')}.mp3';
String reciterDir(Reciter r) => 'recitations/${r.folder}';

/// مصدر صوت الآية: الملف المحمّل إن وُجد، وإلا من الإنترنت.
Future<Uri> ayahSource(Reciter r, int s, int a) async {
  final p = await audio.localAudio('${reciterDir(r)}/${ayahFile(s, a)}');
  return p != null ? Uri.file(p) : ayahAudio(r, s, a);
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
  double get progress => total == 0 ? 0 : done / total;

  void cancel() => _cancel = true;

  Future<bool> _run(String k, String title, List<(String url, String rel)> files) async {
    if (busy) return false;
    key = k;
    task = title;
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
          for (var attempt = 0; attempt < 3 && !ok && !_cancel; attempt++) {
            try {
              final r = await _client.get(Uri.parse(url)).timeout(const Duration(seconds: 60));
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

  Future<bool> surah(Reciter r, int s, int ayahs, String name) => _run('rec:${r.id}:$s', 'سورة $name – ${r.ar}', [
        for (var a = 1; a <= ayahs; a++) (ayahAudio(r, s, a).toString(), '${reciterDir(r)}/${ayahFile(s, a)}'),
      ]);

  Future<bool> wholeQuran(Reciter r, List<int> ayahCounts) => _run('rec:${r.id}:all', 'المصحف كاملاً – ${r.ar}', [
        for (var s = 1; s <= 114; s++)
          for (var a = 1; a <= ayahCounts[s - 1]; a++) (ayahAudio(r, s, a).toString(), '${reciterDir(r)}/${ayahFile(s, a)}'),
      ]);

  Future<bool> adhkar(List<String> urls) => _run('adhkar', 'صوت الأذكار والأدعية', [for (final u in urls) (u, adhkarRel(u))]);

  /// عدد آيات كل سورة المحمّلة لقارئ.
  static Future<Map<int, int>> reciterStatus(Reciter r) async {
    final names = await audio.audioNames(reciterDir(r));
    final m = <int, int>{};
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
