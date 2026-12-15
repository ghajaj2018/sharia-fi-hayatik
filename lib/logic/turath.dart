import 'dart:convert';
import 'package:http/http.dart' as http;
import 'smart_server.dart';

/// البحث في كتب التراث عبر مكتبة «قاف» (أمر الشيخ وحيد ١٤ ديسمبر ٢٠٢٦):
/// «نعمل أيقونة داخل التطبيق بحث في كتب التراث ونربطها بمكتبة قاف».
/// التطبيق يسأل خادم اللابتوب، والخادم يسأل قاف بمفتاحه المحفوظ عنده (لا يوضع المفتاح في التطبيق).
/// النصوص تُعرض كما هي بكتابها ومؤلفها وجزئها وصفحتها، ولا يُكتب منها جواب.

/// نص واحد من كتب التراث.
class TurathHit {
  final String id, text, title, book, author, url, printedUrl;
  final List<(int?, int?)> pages; // (الجزء، الصفحة)
  const TurathHit({required this.id, required this.text, required this.title, required this.book, required this.author, required this.url, required this.printedUrl, required this.pages});

  factory TurathHit.fromJson(Map<String, dynamic> j) {
    int? n(Object? v) => v is int ? v : int.tryParse('${v ?? ''}');
    return TurathHit(
      id: '${j['id'] ?? ''}',
      text: '${j['text'] ?? ''}'.trim(),
      // العنوان يُعرض إن كان عربياً فقط (قاف قد يرسله بحروف لاتينية)
      title: RegExp('[\u0600-\u06FF]').hasMatch('${j['title'] ?? ''}') ? '${j['title']}'.trim() : '',
      book: '${j['book'] ?? ''}'.trim(),
      author: '${j['author'] ?? ''}'.trim(),
      url: '${j['url'] ?? ''}',
      printedUrl: '${j['turathUrl'] ?? ''}',
      pages: [
        for (final p in (j['pages'] as List? ?? const []))
          if (p is Map) (n(p['vol']), n(p['page']))
      ],
    );
  }

  /// موضع النص: «ج ٢ ص ١٤٥» (والصفحات المتعددة: «ص ١٤٥–١٤٦»).
  String get place {
    if (pages.isEmpty) return '';
    String d(int v) => v.toString().replaceAllMapped(RegExp(r'\d'), (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m[0]!)]);
    final vol = pages.first.$1;
    final ps = [for (final p in pages) if (p.$2 != null) p.$2!];
    final page = ps.isEmpty ? '' : (ps.length == 1 || ps.first == ps.last ? 'ص ${d(ps.first)}' : 'ص ${d(ps.first)}–${d(ps.last)}');
    return [if (vol != null && vol > 0) 'ج ${d(vol)}', if (page.isNotEmpty) page].join(' ');
  }

  /// سطر المصدر الذي يُنسخ مع النص.
  String get source => [if (book.isNotEmpty) book, if (author.isNotEmpty) author, if (place.isNotEmpty) place].join(' — ');

  /// الرابط المفتوح: صفحة النص في قاف، وإلا الصفحة المطبوعة. ولا يُقبل إلا https.
  String? get link {
    for (final u in [url, printedUrl]) {
      if (u.startsWith('https://')) return u;
    }
    return null;
  }
}

/// نتيجة البحث: النصوص، أو رسالة توضح سبب عدم وجودها.
class TurathResult {
  final List<TurathHit> hits;
  final String? error;
  const TurathResult(this.hits, [this.error]);
}

class TurathSearch {
  static const offline = 'البحث في كتب التراث يحتاج الاتصال بالإنترنت وتشغيل خادم البحث الذكي. حاول بعد قليل.';
  static const needsUpdate = 'البحث في كتب التراث يحتاج تحديث خادم البحث الذكي. حاول لاحقاً بإذن الله.';

  /// يحوّل جواب الخادم إلى نتيجة (مفصول للاختبار).
  static TurathResult parse(int status, String body) {
    Map<String, dynamic>? j;
    try {
      j = jsonDecode(body) as Map<String, dynamic>;
    } catch (_) {}
    if (status == 200 && j != null) {
      final hits = [
        for (final x in (j['results'] as List? ?? const []))
          if (x is Map<String, dynamic>) TurathHit.fromJson(x)
      ].where((h) => h.text.isNotEmpty).toList();
      return TurathResult(hits);
    }
    // خادم قديم لم يُحدَّث بعد (لا يعرف هذه الخدمة)
    if (status == 404) return const TurathResult([], needsUpdate);
    // رسالة الخادم تُعرض إن كانت عربية، وإلا رسالة واضحة
    final detail = j?['detail'];
    return TurathResult(const [], detail is String && RegExp('[ء-ي]').hasMatch(detail) ? detail : offline);
  }

  static Future<TurathResult> search(String q) async {
    q = q.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (q.length < 2) return const TurathResult([], 'اكتب كلمتين أو أكثر للبحث.');
    final u = await SmartServer.url();
    if (u == null) return const TurathResult([], offline);
    try {
      final r = await http
          .post(Uri.parse('$u/turath'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({'q': q, 'limit': 8}))
          .timeout(const Duration(seconds: 40));
      return parse(r.statusCode, utf8.decode(r.bodyBytes));
    } catch (_) {
      return const TurathResult([], offline);
    }
  }
}
