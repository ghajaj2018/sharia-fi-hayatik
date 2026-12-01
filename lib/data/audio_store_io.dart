import 'dart:io';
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
