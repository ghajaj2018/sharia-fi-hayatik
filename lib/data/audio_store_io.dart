import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// ملفات الصوت المحمّلة على الجهاز (التلاوات وصوت الأذكار) في مجلد التطبيق الخاص.
Future<Directory> _root() async => Directory('${(await getApplicationSupportDirectory()).path}/audio');

Future<String?> localAudio(String rel) async {
  final f = File('${(await _root()).path}/$rel');
  return await f.exists() ? f.path : null;
}

Future<void> saveAudio(String rel, List<int> bytes) async {
  final f = File('${(await _root()).path}/$rel');
  await f.parent.create(recursive: true);
  final tmp = File('${f.path}.part');
  await tmp.writeAsBytes(bytes, flush: true);
  await tmp.rename(f.path);
}

/// أسماء الملفات المحمّلة في مجلد (مثل recitations/Husary_64kbps).
Future<Set<String>> audioNames(String dir) async {
  final d = Directory('${(await _root()).path}/$dir');
  if (!await d.exists()) return {};
  return {await for (final e in d.list()) if (e is File && e.path.endsWith('.mp3')) e.uri.pathSegments.last};
}

Future<int> audioSize([String dir = '']) async {
  final d = Directory('${(await _root()).path}/$dir');
  if (!await d.exists()) return 0;
  var n = 0;
  await for (final e in d.list(recursive: true)) {
    if (e is File) n += await e.length();
  }
  return n;
}

Future<void> deleteAudio(String rel) async {
  final p = '${(await _root()).path}/$rel';
  if (await File(p).exists()) await File(p).delete();
  if (await Directory(p).exists()) await Directory(p).delete(recursive: true);
}

const audioSupported = true;

/// قراءة ملف محمّل (صفحة مصحف، ملف بيانات…).
Future<List<int>?> readLocal(String rel) async {
  final p = await localAudio(rel);
  return p == null ? null : File(p).readAsBytes();
}

/// عدد الملفات في مجلد محمّل.
Future<int> countFiles(String dir) async {
  final d = Directory('${(await _root()).path}/$dir');
  if (!await d.exists()) return 0;
  var n = 0;
  await for (final e in d.list()) {
    if (e is File && !e.path.endsWith('.part')) n++;
  }
  return n;
}

/// مسار الحفظ لملف (يُستعمل للتحميل المتدفّق للملفات الكبيرة).
Future<String> pathFor(String rel) async => '${(await _root()).path}/$rel';

/// تحميل ملف كبير (كتاب أو ملف بيانات) مباشرة إلى الجهاز مع التقدّم بالبايت، دون حمله كله في الذاكرة.
Future<bool> fetchTo(String url, String rel, void Function(int got, int total) onProgress, bool Function() cancelled) async {
  final f = File('${(await _root()).path}/$rel');
  await f.parent.create(recursive: true);
  final tmp = File('${f.path}.part');
  final client = http.Client();
  try {
    final r = await client.send(http.Request('GET', Uri.parse(url))).timeout(const Duration(seconds: 30));
    if (r.statusCode != 200) return false;
    final total = r.contentLength ?? 0;
    var got = 0;
    final sink = tmp.openWrite();
    try {
      await for (final chunk in r.stream.timeout(const Duration(seconds: 60))) {
        if (cancelled()) {
          await sink.close();
          await tmp.delete();
          return false;
        }
        sink.add(chunk);
        got += chunk.length;
        onProgress(got, total);
      }
    } finally {
      await sink.close();
    }
    if (got < 500 || (total > 0 && got != total)) return false;
    await tmp.rename(f.path);
    return true;
  } catch (_) {
    return false;
  } finally {
    client.close();
  }
}
