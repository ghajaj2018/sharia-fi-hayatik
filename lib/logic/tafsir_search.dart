import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import '../data/pack_store_stub.dart' if (dart.library.io) '../data/pack_store_io.dart' as store;
import 'extra_texts.dart';

/// البحث في كل التفاسير بكل اللغات (أمر المالك ١٠ ديسمبر ١٠:٤٠ ص):
/// «يجب البحث في جميع التفاسير بجميع اللغات، والأهم تفسير الشيخ وحيد».
///
/// الترتيب: ١) «التفسير الإيماني العملي» للشيخ وحيد بالي كاملاً (مدمج في التطبيق، دون إنترنت)،
/// ٢) كل تفسير وترجمة ومعاني الكلمات فيما حُمِّل على الجهاز،
/// ٣) وما لم يُحمَّل من مصادر Al-Quran Cloud يُبحث فيه عبر الإنترنت إن وُجد اتصال.

class TafsirHit {
  final int surah, from, to;
  final String snippet; // مقتطف حول الكلمة
  final int at, len; // موضع الكلمة في المقتطف لتلوينها
  const TafsirHit(this.surah, this.from, this.to, this.snippet, this.at, this.len);
}

class TafsirGroup {
  final String title;
  final ExtraSource? source; // null = تفسير الشيخ وحيد
  final List<TafsirHit> hits;
  final int total;
  final bool online;
  const TafsirGroup(this.title, this.source, this.hits, this.total, {this.online = false});
  bool get manar => source == null;
}

/// حدث أثناء البحث: اسم المصدر الجاري، أو مجموعة نتائج، أو مصادر لم يُبحث فيها.
class TafsirSearchEvent {
  final String? searching;
  final TafsirGroup? group;
  final List<ExtraSource> skipped;
  const TafsirSearchEvent({this.searching, this.group, this.skipped = const []});
}

const _manarTitle = 'التفسير الإيماني العملي — الشيخ وحيد بالي ود. إبراهيم متولي';
const perSourceCap = 60;

// ── التوحيد مع حفظ مواضع الحروف في النص الأصلي، لتلوين الكلمة في المقتطف ──
bool _isDrop(int c) =>
    (c >= 0x0610 && c <= 0x061A) || (c >= 0x064B && c <= 0x065F) || c == 0x0670 || (c >= 0x06D6 && c <= 0x06ED) || c == 0x0640;

String _mapChar(String c) {
  switch (c) {
    case 'أ':
    case 'إ':
    case 'آ':
    case 'ٱ':
      return 'ا';
    case 'ى':
      return 'ي';
    case 'ة':
      return 'ه';
    case 'ؤ':
    case 'ئ':
      return 'ء';
  }
  return c.toLowerCase();
}

/// النص الموحّد، ولكل حرف فيه موضعه في الأصل.
(String, List<int>) normWithIndex(String raw) {
  final b = StringBuffer();
  final idx = <int>[];
  var lastSpace = true;
  for (var i = 0; i < raw.length; i++) {
    if (_isDrop(raw.codeUnitAt(i))) continue;
    final c = raw[i];
    if (c.trim().isEmpty) {
      if (lastSpace) continue;
      b.write(' ');
      idx.add(i);
      lastSpace = true;
      continue;
    }
    b.write(_mapChar(c));
    idx.add(i);
    lastSpace = false;
  }
  return (b.toString(), idx);
}

String normQuery(String q) => normWithIndex(q.trim()).$1.trim();

final _tags = RegExp(r'<[^>]*>');
String cleanText(String t) => t.replaceAll(_tags, ' ').replaceAll('&nbsp;', ' ');

/// مقتطف حول أول موضع للكلمة، أو null إن لم توجد.
(String, int, int)? snippetFor(String raw, String nq) {
  if (nq.isEmpty) return null;
  final (n, idx) = normWithIndex(raw);
  final p = n.indexOf(nq);
  if (p < 0) return null;
  final rs = idx[p];
  var re = idx[p + nq.length - 1] + 1;
  while (re < raw.length && _isDrop(raw.codeUnitAt(re))) {
    re++; // تشكيل الحرف الأخير يُلوَّن معه
  }
  var start = rs - 70 < 0 ? 0 : rs - 70;
  var end = re + 110 > raw.length ? raw.length : re + 110;
  while (start > 0 && start < rs && raw[start - 1].trim().isNotEmpty) {
    start++;
  }
  while (end < raw.length && end > re && raw[end].trim().isNotEmpty) {
    end--;
  }
  final pre = start > 0 ? '… ' : '';
  final post = end < raw.length ? ' …' : '';
  final body = raw.substring(start, end);
  final lead = body.length - body.trimLeft().length;
  final s = '$pre${body.trim()}$post';
  final at = pre.length + rs - start - lead;
  return (s, at < 0 || at + re - rs > s.length ? 0 : at, re - rs);
}

/// يعمل في خيط منفصل حتى لا يتجمّد الهاتف أثناء البحث في نصوص كبيرة.
/// المدخل: q (موحّد)، manar (bool)، bodies (نصوص JSON)، surahs (رقم سورة كل نص).
/// المخرج: [المجموع، ثم لكل نتيجة: سورة، من، إلى، المقتطف، الموضع، الطول].
List<Object> searchBodies(Map<String, Object> a) {
  final nq = a['q'] as String;
  final manar = a['manar'] as bool;
  final raw = a['bodies'] as List;
  final bodies = [for (final b in raw) b is Uint8List ? utf8.decode(b, allowMalformed: true) : b as String];
  final surahs = (a['surahs'] as List).cast<int>();
  final out = <Object>[0];
  var total = 0;
  void add(int s, int f, int t, String text) {
    final r = snippetFor(text, nq);
    if (r == null) return;
    total++;
    if (total <= perSourceCap) out.addAll([s, f, t, r.$1, r.$2, r.$3]);
  }

  for (var i = 0; i < bodies.length; i++) {
    final s = surahs[i];
    try {
      final j = jsonDecode(bodies[i]);
      if (manar) {
        for (final u in ((j as Map)['u'] as List? ?? const [])) {
          final apps = (u[4] as List?)?.join('\n') ?? '';
          add(s, (u[0] as num).toInt(), (u[1] as num).toInt(), '${u[2]}\n${u[3]}\n$apps');
        }
      } else {
        final m = j as Map;
        final keys = m.keys.map((k) => int.tryParse('$k') ?? 0).toList()..sort();
        for (final k in keys) {
          add(s, k, k, cleanText('${m['$k']}'));
        }
      }
    } catch (_) {}
  }
  out[0] = total;
  return out;
}

List<TafsirHit> _hits(List<Object> r) => [
      for (var i = 1; i + 5 < r.length; i += 6)
        TafsirHit(r[i] as int, r[i + 1] as int, r[i + 2] as int, r[i + 3] as String, r[i + 4] as int, r[i + 5] as int)
    ];

class TafsirSearch {
  static List<Object>? _manarBodies;
  static final _client = http.Client();

  /// نصوص تفسير الشيخ وحيد للسور كلها (النسخة المصحَّحة المحفوظة إن وُجدت، وإلا المدمجة).
  /// تُقرأ ملفات السور بايتات (دون فكّها هنا)، ويُفكّ نصها داخل خيط البحث، فأول بحث سريع أيضاً.
  static Future<List<Object>> _manar() async {
    if (_manarBodies != null) return _manarBodies!;
    final saved = await store.keys();
    final l = <Object>[];
    for (var s = 1; s <= 114; s++) {
      final n = s.toString().padLeft(3, '0');
      Object? b;
      if (saved.contains('manar_$n')) b = await store.readKey('manar_$n');
      if (b == null) {
        try {
          final d = await rootBundle.load('assets/manar/$n.json');
          b = d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes);
        } catch (_) {}
      }
      l.add(b ?? '{}');
    }
    return _manarBodies = l;
  }

  /// بحث سريع للبحث الذكي (أمر المالك ١٦ ديسمبر): تفسير الشيخ وحيد ثم التفاسير المحمَّلة على الهاتف فقط،
  /// بلا إنترنت ولا ترجمات. يعيد حتى [max] نتيجة: (اسم التفسير، المصدر أو null لتفسير الشيخ، الموضع).
  static Future<List<(String, ExtraSource?, TafsirHit)>> quick(String phrase, {int max = 4}) async {
    final nq = normQuery(phrase);
    if (nq.length < 2) return const [];
    final out = <(String, ExtraSource?, TafsirHit)>[];
    final mb = await _manar();
    final r = await compute(searchBodies, <String, Object>{'q': nq, 'manar': true, 'bodies': mb, 'surahs': [for (var s = 1; s <= 114; s++) s]});
    for (final h in _hits(r).take(2)) {
      out.add((_manarTitle, null, h));
    }
    final saved = await store.keys();
    for (final x in extraTafsirs) {
      if (out.length >= max) break;
      final bodies = <String>[], surahs = <int>[];
      for (var s = 1; s <= 114; s++) {
        if (!saved.contains(ExtraTexts.keyOf(x, s))) continue;
        final b = await store.readKey(ExtraTexts.keyOf(x, s));
        if (b != null) {
          bodies.add(b);
          surahs.add(s);
        }
      }
      if (bodies.isEmpty) continue;
      final rr = await compute(searchBodies, <String, Object>{'q': nq, 'manar': false, 'bodies': bodies, 'surahs': surahs});
      final hs = _hits(rr);
      if (hs.isNotEmpty) out.add((x.ar, x, hs.first));
    }
    return out.take(max).toList();
  }

  static Stream<TafsirSearchEvent> run(String query) async* {
    final nq = normQuery(query);
    if (nq.length < 2) return;

    // ١) تفسير الشيخ وحيد أولاً
    yield const TafsirSearchEvent(searching: 'التفسير الإيماني العملي (الشيخ وحيد بالي)');
    final mb = await _manar();
    final r = await compute(searchBodies, <String, Object>{'q': nq, 'manar': true, 'bodies': mb, 'surahs': [for (var s = 1; s <= 114; s++) s]});
    yield TafsirSearchEvent(group: TafsirGroup(_manarTitle, null, _hits(r), r[0] as int));

    // ٢) بقية التفاسير ثم معاني الكلمات ثم الترجمات بكل اللغات
    final skipped = <ExtraSource>[];
    final saved = await store.keys(); // قراءة المجلد مرة واحدة
    for (final x in [...extraTafsirs, extraGharib, ...extraTranslations]) {
      yield TafsirSearchEvent(searching: x.ar);
      final bodies = <String>[], surahs = <int>[];
      for (var s = 1; s <= 114; s++) {
        if (!saved.contains(ExtraTexts.keyOf(x, s))) continue;
        final b = await store.readKey(ExtraTexts.keyOf(x, s));
        if (b != null) {
          bodies.add(b);
          surahs.add(s);
        }
      }
      var hits = <TafsirHit>[];
      var total = 0;
      if (bodies.isNotEmpty) {
        final rr = await compute(searchBodies, <String, Object>{'q': nq, 'manar': false, 'bodies': bodies, 'surahs': surahs});
        hits = _hits(rr);
        total = rr[0] as int;
      }
      var online = false;
      if (surahs.length < 114 && x.alq) {
        // ٣) ما لم يُحمَّل: البحث عبر الإنترنت في Al-Quran Cloud
        final got = await _online(x, query, nq, surahs.toSet());
        if (got != null) {
          online = got.isNotEmpty;
          total += got.length;
          hits = [...hits, ...got.take(perSourceCap - hits.length < 0 ? 0 : perSourceCap - hits.length)];
        } else if (bodies.isEmpty) {
          skipped.add(x);
          continue;
        }
      } else if (bodies.isEmpty) {
        skipped.add(x);
        continue;
      }
      if (hits.isNotEmpty) {
        hits.sort((a, b) => a.surah != b.surah ? a.surah - b.surah : a.from - b.from);
        yield TafsirSearchEvent(group: TafsirGroup(x.ar, x, hits, total, online: online));
      }
    }
    yield TafsirSearchEvent(skipped: skipped);
  }

  /// بحث Al-Quran Cloud في السور غير المحمّلة؛ null إن تعذّر الاتصال.
  static Future<List<TafsirHit>?> _online(ExtraSource x, String query, String nq, Set<int> saved) async {
    try {
      final url = 'https://api.alquran.cloud/v1/search/${Uri.encodeComponent(query.trim())}/all/${x.id}';
      final res = await _client.get(Uri.parse(url)).timeout(const Duration(seconds: 12));
      if (res.statusCode == 404) return const [];
      if (res.statusCode != 200) return null;
      final j = jsonDecode(utf8.decode(res.bodyBytes));
      final out = <TafsirHit>[];
      for (final m in ((j as Map)['data']?['matches'] as List? ?? const [])) {
        final s = ((m['surah'] as Map)['number'] as num).toInt();
        if (saved.contains(s)) continue;
        final a = (m['numberInSurah'] as num).toInt();
        final t = cleanText('${m['text']}');
        final sn = snippetFor(t, nq);
        out.add(sn == null ? TafsirHit(s, a, a, t, 0, 0) : TafsirHit(s, a, a, sn.$1, sn.$2, sn.$3));
      }
      return out;
    } catch (_) {
      return null;
    }
  }
}
