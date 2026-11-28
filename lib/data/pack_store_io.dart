import 'dart:io';
import 'package:path_provider/path_provider.dart';

/// حفظ الحزمة ملفاً في مجلد بيانات التطبيق (أندرويد، iOS، ويندوز).
Future<File> _file() async => File('${(await getApplicationSupportDirectory()).path}/content_pack_ar.json');

Future<String?> read() async {
  try {
    final f = await _file();
    return await f.exists() ? await f.readAsString() : null;
  } catch (_) {
    return null;
  }
}

/// يكتب في ملف مؤقت ثم يعيد التسمية، فلا تبقى حزمة نصف مكتوبة إن انقطع التشغيل.
Future<void> write(String body) async {
  final f = await _file();
  final tmp = File('${f.path}.tmp');
  await tmp.writeAsString(body, flush: true);
  await tmp.rename(f.path);
}

/// ملفات أخرى بالاسم (سور المصحف المنزَّلة).
Future<File> _keyFile(String key) async => File('${(await getApplicationSupportDirectory()).path}/$key.json');

Future<String?> readKey(String key) async {
  try {
    final f = await _keyFile(key);
    return await f.exists() ? await f.readAsString() : null;
  } catch (_) {
    return null;
  }
}

Future<void> writeKey(String key, String body) async {
  final f = await _keyFile(key);
  final tmp = File('${f.path}.tmp');
  await tmp.writeAsString(body, flush: true);
  await tmp.rename(f.path);
}
