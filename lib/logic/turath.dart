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
  /// التنبيه الثابت بنصّ الشيخ وحيد (الضابط الخامس، ١٥ ديسمبر ٢٠٢٦).
  static const notice = 'هذه نصوصٌ تراثيةٌ إضافيةٌ للاستئناس والمراجعة العلمية من مكتبة قاف، وليست فتوى صادرة عن التطبيق، '
      'ولا تُغني عن مراجعة درجة الأحاديث والقول الراجح عند أهل العلم';

  /// عنوان القسم تحت جواب البحث الذكي (الضابط الثاني).
  static const sectionTitle = 'من كتب التراث – مكتبة قاف';

  static const closed = 'البحث في كتب التراث في مرحلة تجريبية للمراجعة العلمية، ويُفتح للجميع قريباً بإذن الله.';

  /// أمر الشيخ وحيد (٢٩ ديسمبر ١:١٨ م): «نعم نقل البحث على خادم» — خادم دائم على كلاود فلير.
  /// عنوانه (وليس سرياً) في فرع turath-url من المستودع؛ فإن لم يوجد بقي البحث عبر خادم اللابتوب كما كان.
  static const _turathFile = 'https://raw.githubusercontent.com/ghajaj2018/sharia-fi-hayatik/turath-url/turath.json';
  static String? _base;
  static DateTime? _baseAt;

  /// الضابط السادس للشيخ وحيد (١٥ ديسمبر): مرحلة تجريبية مغلقة للعامة حتى يوافق على النماذج.
  /// يُفتح بوضع "open": true في turath.json (فرع turath-url) دون تحديث التطبيق.
  static bool _permOpen = false;

  /// عنوان الخادم الدائم إن وُجد (يُحفظ ساعة).
  static Future<String?> permanent() async {
    if (_baseAt != null && DateTime.now().difference(_baseAt!) < const Duration(hours: 1)) return _base;
    String? u;
    try {
      final r = await http.get(Uri.parse(_turathFile)).timeout(const Duration(seconds: 6));
      if (r.statusCode == 200) {
        final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map;
        u = '${j['url'] ?? ''}'.trim();
        _permOpen = j['open'] == true;
      }
    } catch (_) {}
    _base = (u != null && u.startsWith('https://')) ? u.replaceAll(RegExp(r'/+$'), '') : null;
    _baseAt = DateTime.now();
    return _base;
  }

  static bool? _open;
  static DateTime? _openAt;

  /// هل فُتحت الخدمة للعامة؟ (الضابط السادس: مرحلة تجريبية مغلقة حتى يأذن الشيخ). يُحفظ الجواب عشر دقائق.
  static Future<bool> isOpen() async {
    if (_openAt != null && DateTime.now().difference(_openAt!) < const Duration(minutes: 10)) return _open ?? false;
    bool? open;
    Future<bool?> ask(String u) async {
      try {
        final r = await http.get(Uri.parse('$u/turath/status')).timeout(const Duration(seconds: 6));
        if (r.statusCode == 200) return (jsonDecode(utf8.decode(r.bodyBytes)) as Map)['open'] == true;
        return false;
      } catch (_) {
        return null; // لم يصل: ربما تغيّر العنوان
      }
    }
    final p = await permanent();
    if (p != null) {
      // الخادم الدائم موجود: الفتح للعامة بإذن الشيخ وحده (turath.json)
      _open = _permOpen && (await ask(p) ?? false);
      _openAt = DateTime.now();
      return _open!;
    }
    final u = await SmartServer.url();
    if (u != null) {
      open = await ask(u);
      if (open == null) {
        final u2 = await SmartServer.refreshed(u);
        if (u2 != null) open = await ask(u2);
      }
    }
    _open = open ?? false;
    // إن لم يصل الخادم لا يُحفظ «مغلق» عشر دقائق، بل يُعاد السؤال بعد دقيقة
    _openAt = open == null ? DateTime.now().subtract(const Duration(minutes: 9)) : DateTime.now();
    return _open!;
  }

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
    // مرحلة تجريبية مغلقة
    if (status == 423) return const TurathResult([], closed);
    // رسالة الخادم تُعرض إن كانت عربية، وإلا رسالة واضحة
    final detail = j?['detail'];
    return TurathResult(const [], detail is String && RegExp('[ء-ي]').hasMatch(detail) ? detail : offline);
  }

  static Future<TurathResult> search(String q, {int limit = 4}) async {
    q = q.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (q.length < 2) return const TurathResult([], 'اكتب كلمتين أو أكثر للبحث.');
    Future<TurathResult?> go(String base) async {
      try {
        final r = await http
            .post(Uri.parse('$base/turath'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({'q': q, 'limit': limit}))
            .timeout(const Duration(seconds: 40));
        return parse(r.statusCode, utf8.decode(r.bodyBytes));
      } catch (_) {
        return null;
      }
    }
    final p = await permanent();
    if (p != null) {
      if (!_permOpen) return const TurathResult([], closed);
      final r = await go(p);
      if (r != null) return r;
    }
    final u = await SmartServer.url();
    if (u == null) return const TurathResult([], offline);
    final first = await go(u);
    if (first != null) return first;
    // لم يصل: ربما تغيّر عنوان الخادم، فيُجلب الجديد ويُعاد مرة
    final u2 = await SmartServer.refreshed(u);
    return (u2 == null ? null : await go(u2)) ?? const TurathResult([], offline);
  }
}
