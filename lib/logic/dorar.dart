// الدرر السنية (dorar.net) — أوامر الشيخ وحيد (٢٠ ديسمبر ٢٠٢٦، عبر المالك):
// «اذهب الى الدرر السنية وانقل تصحيحه أو تضعيفه» و«إن كتب لك علميا فانقل شرحه من الدرر السنية».
// كل ما يُعرض من الدرر منقول كما هو، مع ذكر المصدر.
import 'package:http/http.dart' as http;
import 'dart:convert';

/// نتيجة واحدة من «الموسوعة الحديثية» في الدرر.
class DorarHit {
  final String text, rawi, muhaddith, source, number, verdict, takhrij;
  final String? sharhId;
  final bool similarSharh; // «شرح حديث مشابه» لا شرح الحديث نفسه
  const DorarHit({
    required this.text,
    required this.rawi,
    required this.muhaddith,
    required this.source,
    required this.number,
    required this.verdict,
    required this.takhrij,
    this.sharhId,
    this.similarSharh = false,
  });

  /// «صححه الألباني» بأسلوب الأمر: الحكم ثم المحدث ثم كتابه ورقمه.
  String get gradeLine => '$verdict — $muhaddith${source.isEmpty ? '' : ' ($source${number.isEmpty ? '' : ' $number'})'}';
}

String _clean(String html) => html
    .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
    .replaceAll(RegExp(r'<[^>]+>'), '')
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&quot;', '"')
    .replaceAll('&amp;', '&')
    .replaceAll('\ufeff', '')
    .replaceAll(RegExp(r'[ \t]+'), ' ')
    .replaceAll(RegExp(r' *\n *'), '\n')
    .replaceAll(RegExp(r'\n{2,}'), '\n')
    .trim();

String _field(String block, String label) {
  final m = RegExp('$label\\s*:?\\s*(?:<[^>]+>\\s*)*([^<]+)').firstMatch(block);
  return m == null ? '' : m.group(1)!.trim();
}

/// يقرأ صفحة نتائج البحث (dorar.net/hadith/search?q=).
List<DorarHit> parseDorarSearch(String html) {
  final out = <DorarHit>[];
  final parts = html.split('<div class="border-bottom py-4');
  for (final b in parts.skip(1)) {
    final h5 = RegExp(r'<h5[^>]*>([\s\S]*?)</h5>').firstMatch(b);
    if (h5 == null) continue;
    final text = _clean(h5.group(1)!).replaceFirst(RegExp(r'^\d+\s*-\s*'), '');
    final x = RegExp(r'xplain="(\d+)"').firstMatch(b);
    final xi = x == null ? -1 : b.indexOf(x.group(0)!);
    final tail = xi < 0 ? '' : b.substring(xi, (xi + 400).clamp(0, b.length));
    out.add(DorarHit(
      text: text,
      rawi: _field(b, 'الراوي'),
      muhaddith: _field(b, '(?<!حكم )المحدث'),
      source: _field(b, 'المصدر'),
      number: _field(b, 'الصفحة أو الرقم'),
      verdict: _field(b, 'خلاصة حكم المحدث'),
      takhrij: _field(b, 'التخريج'),
      sharhId: x?.group(1),
      similarSharh: tail.contains('مشابه'),
    ));
  }
  return out;
}

/// يقرأ نص الشرح من صفحة dorar.net/hadith/sharh/رقم (بعد الحديث وبياناته).
String? parseDorarSharh(String html) {
  final i = html.indexOf('id="sharh-text-content"');
  if (i < 0) return null;
  var seg = html.substring(i);
  final hr = seg.indexOf('<hr');
  if (hr >= 0) seg = seg.substring(hr);
  final end = seg.indexOf('<div class="visible-xs"');
  if (end > 0) seg = seg.substring(0, end);
  seg = seg.replaceFirst(RegExp(r'^<hr[^>]*>\s*</div>'), '');
  final t = _clean(seg);
  return t.length < 20 ? null : t;
}

class Dorar {
  static final _client = http.Client();
  static const _ua = {'User-Agent': 'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/120 Mobile Safari/537.36'};

  static String searchUrl(String q) => 'https://dorar.net/hadith/search?q=${Uri.encodeQueryComponent(q)}';
  static String sharhUrl(String id) => 'https://dorar.net/hadith/sharh/$id';

  static Future<List<DorarHit>> search(String q) async {
    final r = await _client.get(Uri.parse(searchUrl(q)), headers: _ua).timeout(const Duration(seconds: 25));
    if (r.statusCode != 200) throw Exception('dorar ${r.statusCode}');
    return parseDorarSearch(utf8.decode(r.bodyBytes, allowMalformed: true));
  }

  static Future<String?> sharh(String id) async {
    final r = await _client.get(Uri.parse(sharhUrl(id)), headers: _ua).timeout(const Duration(seconds: 25));
    if (r.statusCode != 200) return null;
    return parseDorarSharh(utf8.decode(r.bodyBytes, allowMalformed: true));
  }
}

/// أسماء الكتب كما تُكتب في «رواه …» (أمر الشيخ: «رواه أبو داود مثلا»)، ومفاتيح التعرّف عليها في الدرر.
const finderOrder = <(String key, String searchName, String rawahu, List<String> dorarKeys)>[
  ('bukhari', 'صحيح البخاري', 'البخاري', ['صحيح البخاري']),
  ('muslim', 'صحيح مسلم', 'مسلم', ['صحيح مسلم']),
  ('abudawud', 'سنن أبي داود', 'أبو داود', ['أبي داود', 'أبو داود']),
  ('nasai', 'سنن النسائي', 'النسائي', ['النسائي']),
  ('ibnmajah', 'سنن ابن ماجه', 'ابن ماجه', ['ابن ماجه', 'ابن ماجة']),
  ('ahmad', 'مسند الإمام أحمد', 'أحمد', ['مسند أحمد', 'تخريج المسند']),
  ('darimi', 'سنن الدارمي', 'الدارمي', ['الدارمي']),
];

/// أحكام المحدثين على حديث في كتاب معيّن من نتائج الدرر: الألباني وشعيب الأرناؤوط أولاً (كما في مثال الأمر).
List<DorarHit> gradesFor(List<DorarHit> hits, List<String> bookKeys) {
  // أولاً: ما كان مصدره الكتاب نفسه (مثل «صحيح أبي داود» للألباني)، ثم ما ذُكر الكتاب في تخريجه
  var rel = hits.where((h) => h.verdict.isNotEmpty && bookKeys.any(h.source.contains)).toList();
  if (rel.isEmpty) rel = hits.where((h) => h.verdict.isNotEmpty && bookKeys.any(h.takhrij.contains)).toList();
  int rank(DorarHit h) => h.muhaddith.contains('الألباني') ? 0 : (h.muhaddith.contains('شعيب') ? 1 : 2);
  rel.sort((a, b) => rank(a).compareTo(rank(b)));
  final seen = <String>{};
  return [for (final h in rel) if (seen.add(h.muhaddith)) h].take(3).toList();
}
