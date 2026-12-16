import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';
import '../logic/smart_server.dart';

/// مصدر استند إليه الجواب. [ref] رابط داخل التطبيق (ayah:S:A، hadith:ID) أو null.
class AskSource {
  final int n;
  final String title, excerpt;
  final String? ref;
  AskSource.fromJson(Map<String, dynamic> j)
      : n = (j['n'] as num).toInt(),
        title = '${j['title']}',
        excerpt = '${j['excerpt'] ?? ''}',
        ref = j['ref'] as String?;
}

class AskResult {
  final bool answered;
  final String answer;
  final List<AskSource> sources;
  final int? logId;
  AskResult.fromJson(Map<String, dynamic> j)
      : answered = j['answered'] == true,
        answer = '${j['answer']}',
        sources = [for (final s in (j['sources'] as List? ?? const [])) AskSource.fromJson(Map<String, dynamic>.from(s))],
        logId = (j['log_id'] as num?)?.toInt();
}

/// خطأ يُعرض للمستخدم كما هو.
class AskError implements Exception {
  final String key; // مفتاح نص الواجهة في l10n
  const AskError(this.key);
}

/// عميل دالة الخادم ask (server/functions/ask). لا يرسل أي بيانات تعريفية بالمستخدم.
class AskClient {
  final http.Client _client;
  AskClient({http.Client? client}) : _client = client ?? http.Client();

  Uri get _url => Uri.parse('${Server.url}/functions/v1/ask');
  Map<String, String> get _headers => {
        'apikey': Server.anonKey,
        if (Server.anonKey.startsWith('eyJ')) 'Authorization': 'Bearer ${Server.anonKey}',
        'Content-Type': 'application/json',
      };

  /// أمر المالك (١٦ ديسمبر ١١:٣٢ ص): يسأل خادم اللابتوب أولاً (مكتبة التطبيق وجوابها المصوغ بمراجعه)،
  /// فإن تعذّر سأل دالة Supabase كما كان.
  Future<AskResult?> _laptop(String question, {required bool ar}) async {
    final u = await SmartServer.url();
    if (u == null) return null;
    Future<AskResult?> go(String base) async {
      try {
        final r = await _client
            .post(Uri.parse('$base/ask'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({'question': question, 'lang': ar ? 'ar' : 'en'}))
            .timeout(const Duration(seconds: 120));
        if (r.statusCode != 200) return null;
        return AskResult.fromJson(jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>);
      } catch (_) {
        return null;
      }
    }
    final first = await go(u);
    if (first != null) return first;
    final u2 = await SmartServer.refreshed(u);
    return u2 == null ? null : go(u2);
  }

  Future<AskResult> ask(String question, {required bool ar}) async {
    if (question.trim().length >= 3) {
      final l = await _laptop(question, ar: ar);
      if (l != null) return l;
    }
    if (!Server.enabled) throw const AskError('askOff');
    final http.Response r;
    try {
      r = await _client
          .post(_url, headers: _headers, body: jsonEncode({'question': question, 'lang': ar ? 'ar' : 'en'}))
          .timeout(const Duration(seconds: 45));
    } catch (_) {
      throw const AskError('askNet');
    }
    if (r.statusCode == 400) throw const AskError('askShort');
    if (r.statusCode != 200) throw const AskError('askFail');
    return AskResult.fromJson(jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>);
  }

  /// بلاغ عن جواب خاطئ. يعيد true إن وصل البلاغ.
  Future<bool> flag(int logId, String note) async {
    if (!Server.enabled) return false;
    try {
      final r = await _client
          .post(_url, headers: _headers, body: jsonEncode({'flag': logId, 'note': note}))
          .timeout(const Duration(seconds: 15));
      return r.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
