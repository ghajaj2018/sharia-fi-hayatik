import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';
import 'pack_store_stub.dart' if (dart.library.io) 'pack_store_io.dart' as store;

/// مزامنة «حزمة المحتوى» مع الخادم.
/// الخادم: الدالتان app_content_version و app_content_pack في db/content_pack.sql.
/// الحزمة تُحفظ على الجهاز، فيعمل التطبيق بها دون اتصال حتى تصل أحدث منها.
class ContentSync {
  final http.Client _client;
  ContentSync({http.Client? client}) : _client = client ?? http.Client();

  Map<String, String> get _headers => {
        'apikey': Server.anonKey,
        if (Server.anonKey.startsWith('eyJ')) 'Authorization': 'Bearer ${Server.anonKey}',
        'Content-Type': 'application/json',
        'Content-Profile': Server.schema, // مخطط rushd بدل public
        'Accept-Profile': Server.schema,
      };

  Uri _rpc(String fn) => Uri.parse('${Server.url}/rest/v1/rpc/$fn');

  Future<Map<String, dynamic>?> readCached() async {
    final raw = await store.read();
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  /// يعيد الحزمة إن كانت على الخادم أحدث من [current]، وإلا null.
  /// أي خطأ شبكة أو خادم يعيد null بصمت: البيانات الحالية تبقى كما هي.
  Future<Map<String, dynamic>?> fetchIfNewer(String? current) async {
    if (!Server.enabled) return null;
    try {
      if (current != null) {
        final v = await _client.post(_rpc('app_content_version'), headers: _headers, body: '{}').timeout(const Duration(seconds: 8));
        if (v.statusCode != 200) return null;
        final remote = jsonDecode(v.body).toString();
        if (remote == '0' || remote == current) return null;
      }
      final r = await _client
          .post(_rpc('app_content_pack'), headers: _headers, body: jsonEncode({'p_lang': 'ar'}))
          .timeout(const Duration(seconds: 60));
      if (r.statusCode != 200) return null;
      final body = utf8.decode(r.bodyBytes);
      final pack = jsonDecode(body) as Map<String, dynamic>;
      if (pack['format'] != 1) return null;
      await store.write(body);
      return pack;
    } catch (_) {
      return null;
    }
  }
}
