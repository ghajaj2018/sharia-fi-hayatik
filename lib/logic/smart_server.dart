import 'dart:convert';
import 'package:http/http.dart' as http;

/// خادم «البحث الذكي» (المرحلة الثالثة): يصوغ جواباً من نصوص المكتبة بمراجعها.
/// عنوانه يُنشر في فرع server-url من المستودع (يحدّثه جهاز الخادم عند تشغيله)،
/// فإن لم يكن متاحاً بقي البحث الذكي يعمل على الجهاز دون إنترنت كما هو.
class SmartServer {
  static const _urlFile = 'https://raw.githubusercontent.com/ghajaj2018/sharia-fi-hayatik/server-url/server.json';
  static String? _url;
  static DateTime? _at;

  /// العنوان الجديد يتأخر في raw.githubusercontent.com نحو ٥ دقائق، فعند فشل الاتصال
  /// يُقرأ من واجهة GitHub مباشرة (بلا تأخير) ويُعاد الطلب مرة (أمر المالك ١٦ ديسمبر ٧:٥٤ ص).
  static const _apiFile = 'https://api.github.com/repos/ghajaj2018/sharia-fi-hayatik/contents/server.json?ref=server-url';

  static String? _parse(String body) {
    final u = '${(jsonDecode(body) as Map)['url'] ?? ''}'.trim();
    return u.startsWith('https://') ? u.replaceAll(RegExp(r'/+$'), '') : null;
  }

  static Future<String?> url({bool fresh = false}) async {
    if (!fresh && _at != null && DateTime.now().difference(_at!) < const Duration(minutes: 10)) return _url;
    String? u;
    if (fresh) {
      try {
        final r = await http.get(Uri.parse(_apiFile), headers: {'Accept': 'application/vnd.github.raw'}).timeout(const Duration(seconds: 6));
        if (r.statusCode == 200) u = _parse(utf8.decode(r.bodyBytes));
      } catch (_) {}
    }
    if (u == null) {
      try {
        final r = await http.get(Uri.parse(_urlFile)).timeout(const Duration(seconds: 6));
        if (r.statusCode == 200) u = _parse(utf8.decode(r.bodyBytes));
      } catch (_) {}
    }
    _url = u;
    _at = DateTime.now();
    return _url;
  }

  /// بعد فشل الاتصال بالعنوان [old]: يجلب العنوان الجديد، ويعيده إن تغيّر (وإلا null).
  static Future<String?> refreshed(String old) async {
    final u = await url(fresh: true);
    return (u != null && u != old) ? u : null;
  }

  static Future<Map<String, dynamic>?> _post(String path, Map<String, Object?> body, Duration timeout) async {
    final u = await url();
    if (u == null) return null;
    try {
      final r = await http.post(Uri.parse('$u$path'), headers: {'Content-Type': 'application/json'}, body: jsonEncode(body)).timeout(timeout);
      if (r.statusCode != 200) return null;
      return jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      final u2 = await refreshed(u);
      if (u2 == null) return null;
      try {
        final r = await http.post(Uri.parse('$u2$path'), headers: {'Content-Type': 'application/json'}, body: jsonEncode(body)).timeout(timeout);
        if (r.statusCode != 200) return null;
        return jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      } catch (_) {
        return null;
      }
    }
  }

  /// استرجاع النصوص بالمعنى من الخادم.
  static Future<Map<String, dynamic>?> search(String q) => _post('/search', {'q': q}, const Duration(seconds: 15));

  /// جواب مُصاغ من النصوص المعطاة وحدها، بأرقام مراجعها.
  static Future<Map<String, dynamic>?> answer(String q, List<String> ids) => _post('/answer', {'q': q, 'ids': ids}, const Duration(seconds: 120));

  /// أمر الشيخ وحيد (٦): شرح إيماني على طريقة موسوعة صحيح البخاري لحديث ليس فيها.
  /// يعيد الأقسام الستة إن كان خادم اللابتوب يدعمها، وإلا null.
  static Future<Map<String, dynamic>?> sharhImani(String matn, String source) =>
      _post('/sharh_imani', {'matn': matn, 'source': source}, const Duration(seconds: 180));
}
