import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../util/arabic.dart';

/// «البحث الذكي» (أمر الشيخ وحيد، المرحلة الثانية): يكتب المستخدم مشكلته بلغته،
/// فيُفهم موضوعها من خريطة مواضيع (assets/smart/topics.json)، ثم يُبحث بمصطلحاتها
/// في نص الآيات و«التفسير الإيماني العملي» كله (assets/smart/ayat.json) على الجهاز دون إنترنت.
/// لا يُعرض إلا نص موجود في مكتبة التطبيق بمصدره: آية برقمها، وحديث بتخريجه ودرجته.

class SmartHadith {
  final String book, bookAr, n, text, grade;
  const SmartHadith(this.book, this.bookAr, this.n, this.text, this.grade);
  factory SmartHadith.fromJson(Map<String, dynamic> j) => SmartHadith('${j['book']}', '${j['bookAr']}', '${j['n']}', '${j['text']}', '${j['grade']}');
}

class SmartTopic {
  final String id, title;
  final List<String> triggers, terms, lessons;
  final List<(int, int)> ayat;
  final List<SmartHadith> hadith;
  final List<int> adab;
  const SmartTopic(this.id, this.title, this.triggers, this.terms, this.ayat, this.hadith, this.adab, this.lessons);
  factory SmartTopic.fromJson(Map<String, dynamic> j) => SmartTopic(
        '${j['id']}',
        '${j['title']}',
        [for (final x in j['triggers'] as List) '$x'],
        [for (final x in j['terms'] as List) '$x'],
        [for (final x in j['ayat'] as List) ((x as List)[0] as int, x[1] as int)],
        [for (final x in j['hadith'] as List) SmartHadith.fromJson(x as Map<String, dynamic>)],
        [for (final x in j['adab'] as List) x as int],
        [for (final x in j['lessons'] as List) '$x'],
      );
}

/// نتيجة البحث: المواضيع المفهومة، والمقاطع (سورة، من آية، إلى آية) مرتّبة، والمصطلحات المستعملة.
class SmartResult {
  final List<SmartTopic> topics;
  final List<(int, int, int)> units;
  final List<String> words;
  const SmartResult(this.topics, this.units, this.words);
  bool get isEmpty => topics.isEmpty && units.isEmpty;
}

/// توحيد للبحث الذكي: [normalizeArabic] ثم حذف ما ليس حرفاً عربياً.
String smartNorm(String s) => normalizeArabic(s).replaceAll(RegExp('[^ء-ي ]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();

const _stop = {
  'في', 'من', 'علي', 'الي', 'عن', 'ان', 'او', 'ما', 'لا', 'هو', 'هي', 'هذا', 'هذه', 'ذلك', 'التي', 'الذي', 'الذين', 'كان', 'يكون', 'قد', 'ثم', 'كل',
  'بعض', 'عند', 'مع', 'اذا', 'لم', 'لن', 'لقد', 'اني', 'انا', 'انت', 'نحن', 'هل', 'كيف', 'ماذا', 'لماذا', 'اريد', 'اشعر', 'شيء', 'جدا', 'اكثر',
  'ايضا', 'بل', 'حتي', 'لكن', 'لان', 'كي', 'وانا', 'ولا', 'فما', 'عندي', 'عندنا', 'لي', 'لدي', 'كثيرا', 'دايما', 'داءما', 'احيانا', 'ابغي', 'اعرف',
  'طريقه', 'صحيحه', 'علاج', 'حل', 'مشكله', 'استطيع', 'يا', 'رب', 'الله', 'افعل', 'اعمل', 'يجب', 'ينبغي', 'نفسي', 'شديد', 'كثير', 'كثيره',
};

/// جذع تقريبي للكلمة: حذف «ال» وحروف العطف والجر في أولها، والضمائر في آخرها.
/// لا تُحذف الهاء في آخرها لأنها قد تكون تاء مربوطة بعد التوحيد.
String smartCore(String w) {
  var done = false;
  for (final p in const ['وبال', 'فبال', 'وال', 'فال', 'بال', 'كال', 'لل', 'ال']) {
    if (w.startsWith(p) && w.length - p.length >= 3) {
      w = w.substring(p.length);
      done = true;
      break;
    }
  }
  if (!done && w.length > 4 && 'وفب'.contains(w[0])) w = w.substring(1);
  for (final s in const ['كما', 'هما', 'هم', 'ها', 'كم', 'نا', 'ني', 'ي', 'ك']) {
    if (w.endsWith(s) && w.length - s.length >= 3) {
      w = w.substring(0, w.length - s.length);
      break;
    }
  }
  return w;
}

/// المواضيع التي يدل عليها السؤال.
List<SmartTopic> detectTopics(String query, List<SmartTopic> all) {
  final q = smartNorm(query);
  final ws = q.split(' ').where((w) => w.isNotEmpty).toList();
  final cores = [for (final w in ws) smartCore(w)];
  final out = <SmartTopic>[];
  for (final t in all) {
    var hit = false;
    for (final tr in t.triggers) {
      if (tr.contains(' ')) {
        if (' $q '.contains(' $tr ')) hit = true;
      } else {
        final ct = smartCore(tr);
        for (var i = 0; i < ws.length && !hit; i++) {
          if (ws[i] == tr || cores[i] == tr || cores[i] == ct || (tr.length >= 4 && cores[i].startsWith(tr))) hit = true;
        }
      }
      if (hit) break;
    }
    if (hit) out.add(t);
  }
  return out;
}

/// كلمات السؤال المفيدة للبحث (بعد حذف الكلمات العامة).
List<String> queryWords(String query) {
  final out = <String>[];
  for (final w in smartNorm(query).split(' ')) {
    if (w.isEmpty || _stop.contains(w)) continue;
    final c = smartCore(w);
    if (c.length >= 3 && !_stop.contains(c) && !out.contains(c)) out.add(c);
  }
  return out;
}

int _count(String text, String term) {
  var n = 0, i = 0;
  while (true) {
    i = text.indexOf(term, i);
    if (i < 0) return n;
    n++;
    i += term.length;
  }
}

/// ترتيب المقاطع: لكل مصطلح وزنٌ بقدر ندرته في التفسير كله، ويزيد بتكراره في المقطع.
/// [docs]: (سورة، من، إلى، النص الموحّد). يُستدعى في خيط منفصل حتى لا تتجمّد الواجهة.
List<(int, int, int)> rankUnits(List<(int, int, int, String)> docs, Map<String, double> terms, {int limit = 12}) {
  if (terms.isEmpty) return const [];
  final n = docs.length;
  final df = <String, int>{};
  final counts = List.generate(docs.length, (_) => <String, int>{});
  for (var i = 0; i < docs.length; i++) {
    for (final t in terms.keys) {
      final c = _count(docs[i].$4, t);
      if (c > 0) {
        counts[i][t] = c;
        df[t] = (df[t] ?? 0) + 1;
      }
    }
  }
  final scored = <(double, int)>[];
  for (var i = 0; i < docs.length; i++) {
    var s = 0.0;
    counts[i].forEach((t, c) => s += terms[t]! * log((n + 1) / (df[t]! + 0.5)) * (1 + log(c)));
    if (s > 0) scored.add((s, i));
  }
  scored.sort((a, b) => b.$1.compareTo(a.$1));
  return [for (final x in scored.take(limit)) (docs[x.$2].$1, docs[x.$2].$2, docs[x.$2].$3)];
}

List<(int, int, int)> _rankIsolate((List<(int, int, int, String)>, Map<String, double>) a) => rankUnits(a.$1, a.$2);

class SmartSearch {
  static List<SmartTopic>? _topics;
  static List<(int, int, int, String)>? _docs;

  static Future<List<SmartTopic>> topics() async => _topics ??= [
        for (final t in (jsonDecode(await rootBundle.loadString('assets/smart/topics.json')) as Map<String, dynamic>)['topics'] as List)
          SmartTopic.fromJson(t as Map<String, dynamic>)
      ];

  static Future<List<(int, int, int, String)>> _load() async {
    if (_docs != null) return _docs!;
    try {
      final raw = await rootBundle.loadString('assets/smart/ayat.json');
      _docs = await compute(_parse, raw);
    } catch (_) {
      _docs = const [];
    }
    return _docs!;
  }

  static List<(int, int, int, String)> _parse(String raw) => [
        for (final r in jsonDecode(raw) as List) ((r as List)[0] as int, r[1] as int, r[2] as int, ' ${r[3]} ')
      ];

  /// يبحث: الآيات الأصلية للموضوع أولاً، ثم أقرب المقاطع بالمصطلحات.
  static Future<SmartResult> search(String query, {int maxUnits = 6}) async {
    final all = await topics();
    final tops = detectTopics(query, all);
    final words = queryWords(query);
    final terms = <String, double>{for (final w in words) w: 1.0};
    for (final t in tops) {
      for (final x in t.terms) {
        terms.putIfAbsent(x, () => 0.8);
      }
    }
    final docs = await _load();
    final ranked = docs.isEmpty ? const <(int, int, int)>[] : await compute(_rankIsolate, (docs, terms));
    // الآيات الأصلية للموضوع (من خريطة المواضيع) ثم الأعلى ترتيباً، بلا تكرار للمقطع نفسه
    (int, int, int)? unitOf(int s, int a) {
      for (final d in docs) {
        if (d.$1 == s && a >= d.$2 && a <= d.$3) return (d.$1, d.$2, d.$3);
      }
      return docs.isEmpty ? (s, a, a) : null;
    }

    final units = <(int, int, int)>[];
    for (final t in tops) {
      for (final (s, a) in t.ayat.take(4)) {
        final u = unitOf(s, a);
        if (u != null && !units.contains(u)) units.add(u);
      }
    }
    for (final u in ranked) {
      if (units.length >= maxUnits + (tops.isEmpty ? 0 : 2)) break;
      if (!units.contains(u)) units.add(u);
    }
    return SmartResult(tops, units, words);
  }
}
