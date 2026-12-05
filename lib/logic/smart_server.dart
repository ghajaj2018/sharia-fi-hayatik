import 'dart:convert';
import 'package:http/http.dart' as http;

/// خادم «البحث الذكي» (المرحلة الثالثة): يصوغ جواباً من نصوص المكتبة بمراجعها.
/// عنوانه يُنشر في فرع server-url من المستودع (يحدّثه جهاز الخادم عند تشغيله)،
/// فإن لم يكن متاحاً بقي البحث الذكي يعمل على الجهاز دون إنترنت كما هو.
class SmartServer {
  static const _urlFile = 'https://raw.githubusercontent.com/ghajaj2018/sharia-fi-hayatik/server-url/server.json';
  static String? _url;
  static DateTime? _at;

  static Future<String?> url() async {
    if (_at != null && DateTime.now().difference(_at!) < const Duration(minutes: 10)) return _url;
    try {
      final r = await http.get(Uri.parse(_urlFile)).timeout(const Duration(seconds: 6));
      if (r.statusCode == 200) {
        final u = '${(jsonDecode(utf8.decode(r.bodyBytes)) as Map)['url'] ?? ''}'.trim();
        _url = u.startsWith('https://') ? u.replaceAll(RegExp(r'/+$'), '') : null;
      } else {
        _url = null;
      }
    } catch (_) {
      _url = null;
    }
    _at = DateTime.now();
    return _url;
  }

  static Future<Map<String, dynamic>?> _post(String path, Map<String, Object?> body, Duration timeout) async {
    final u = await url();
    if (u == null) return null;
    try {
      final r = await http.post(Uri.parse('$u$path'), headers: {'Content-Type': 'application/json'}, body: jsonEncode(body)).timeout(timeout);
      if (r.statusCode != 200) return null;
      return jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  /// استرجاع النصوص بالمعنى من الخادم.
  static Future<Map<String, dynamic>?> search(String q) => _post('/search', {'q': q}, const Duration(seconds: 15));

  /// جواب مُصاغ من النصوص المعطاة وحدها، بأرقام مراجعها.
  static Future<Map<String, dynamic>?> answer(String q, List<String> ids) => _post('/answer', {'q': q, 'ids': ids}, const Duration(seconds: 120));
}
