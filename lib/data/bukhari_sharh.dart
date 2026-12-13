import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'pack_store_stub.dart' if (dart.library.io) 'pack_store_io.dart' as store;
import '../util/arabic.dart';
import '../util/gz_stub.dart' if (dart.library.io) '../util/gz_io.dart' as gz;

/// «موسوعة الشرح الإيماني لصحيح البخاري» لفضيلة الشيخ وحيد عبد السلام بالي (أمر المالك ١٢ ديسمبر ٢٠٢٦).
///
/// النص كما في ملفات Word التي أرسلها الشيخ حرفاً حرفاً، بتنسيقه: كل فقرة إما نص، أو أجزاء [نص، نوع]،
/// والنوع: b غامق، n أزرق العناوين، r أحمر، g أخضر المتن (مثل: «bn» غامق أزرق).
/// الفهرس (الكتب والأبواب وأرقام الأحاديث) داخل التطبيق، وكل كتاب ملف يُنزَّل مرة واحدة من الفرع bukhari-data
/// ثم يُحفظ في الهاتف فيعمل دون إنترنت.
class BkRow {
  final String bab;
  final List<int> nums;
  final String snip;
  const BkRow(this.bab, this.nums, this.snip);
  bool get isHadith => nums.isNotEmpty;
}

class BkBook {
  final int n;
  final String title;
  final List<BkRow> rows;
  final int size;
  final String sha;
  const BkBook(this.n, this.title, this.rows, this.size, this.sha);
  int get hadiths => rows.where((r) => r.isHadith).length;
  int get babs => rows.where((r) => r.bab.isNotEmpty).length;
}

class BkUnit {
  final List<Object> head;
  final Object? mark;
  final List<Object> sharh;
  const BkUnit(this.head, this.mark, this.sharh);
}

/// جزء من فقرة: النص ونوع التنسيق.
typedef BkRun = (String text, String kind);

List<BkRun> bkRuns(Object p) => p is String ? [(p, '')] : [for (final r in p as List) ((r as List)[0] as String, r[1] as String)];
String bkText(Object p) => p is String ? p : [for (final r in p as List) (r as List)[0]].join();

class BukhariSharh {
  static const title = 'موسوعة الشرح الإيماني لصحيح البخاري';
  static const by = 'فضيلة الشيخ وحيد عبد السلام بالي';
  static const remote = 'https://raw.githubusercontent.com/ghajaj2018/sharia-fi-hayatik/bukhari-data/';

  static List<BkBook>? _index;
  static Future<List<BkBook>>? _loadingIndex;
  static final Map<int, (int, int)> _byNum = {};
  static final Map<int, List<BkUnit>> _books = {};
  static final Map<int, Future<List<BkUnit>>> _loading = {};

  static String key(int n) => 'bukhari_${n.toString().padLeft(2, '0')}';

  static Future<List<BkBook>> index() => _loadingIndex ??= _readIndex();

  static Future<List<BkBook>> _readIndex() async {
    final j = jsonDecode(await rootBundle.loadString('assets/data/bukhari_index.json')) as Map<String, dynamic>;
    final out = <BkBook>[];
    for (final b in j['books'] as List) {
      final rows = [
        for (final r in b['u'] as List) BkRow(r[0] as String, [for (final x in r[1] as List) x as int], r[2] as String),
      ];
      out.add(BkBook(b['n'] as int, b['t'] as String, rows, b['size'] as int, b['sha'] as String));
    }
    for (final b in out) {
      for (var i = 0; i < b.rows.length; i++) {
        for (final n in b.rows[i].nums) {
          _byNum.putIfAbsent(n, () => (b.n, i));
        }
      }
    }
    return _index = out;
  }

  /// موضع الحديث برقمه في صحيح البخاري: (رقم الكتاب، رقم الوحدة).
  static Future<(int, int)?> locate(int number) async {
    await index();
    return _byNum[number];
  }

  static BkBook? book(int n) => _index?.firstWhere((b) => b.n == n, orElse: () => _index!.first);

  static bool isLoaded(int n) => _books.containsKey(n);

  /// الكتب المحفوظة في الهاتف.
  static Future<Set<int>> saved() async {
    final k = await store.keys();
    return {for (var n = 0; n < 98; n++) if (k.contains(key(n)) || _books.containsKey(n)) n};
  }

  /// يحمّل الكتاب: من الذاكرة، ثم من الهاتف، ثم من الإنترنت (مع نسبة التقدّم).
  static Future<List<BkUnit>> load(int n, {void Function(double)? progress}) {
    final m = _books[n];
    if (m != null) return Future.value(m);
    return _loading[n] ??= _load(n, progress).whenComplete(() {
      // بقوسين: لو أُعيدت قيمة remove (وهي هذا الوعد نفسه) لانتظر نفسه إلى الأبد
      _loading.remove(n);
    });
  }

  static Future<List<BkUnit>> _load(int n, void Function(double)? progress) async {
    String? body;
    try {
      body = await store.readKey(key(n));
    } catch (_) {}
    if (body != null) {
      final u = await compute(parseBook, (n, body));
      if (u != null) return _books[n] = u;
    }
    body = await _download(n, progress);
    final u = await compute(parseBook, (n, body));
    debugPrint('BUKHARI: parsed $n (${u?.length} units)');
    if (u == null) throw const FormatException('ملف الكتاب غير سليم');
    await store.writeKey(key(n), body);
    debugPrint('BUKHARI: saved $n');
    return _books[n] = u;
  }

  static Future<String> _download(int n, void Function(double)? progress) async {
    // تنزيل عادي كبقية التطبيق (الملف صغير: من عشرات الكيلوبايت إلى ميجا ونصف)
    final url = '$remote${n.toString().padLeft(2, '0')}.json.gz';
    final r = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 90));
    if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
    progress?.call(1);
    debugPrint('BUKHARI: downloaded $n (${r.bodyBytes.length} bytes)');
    return utf8.decode(gz.gunzip(r.bodyBytes));
  }

  /// يُفحص الملف: رقم الكتاب صحيح ووحداته سليمة، وإلا رُفض (فلا يُحفظ ملف ناقص).
  @visibleForTesting
  static List<BkUnit>? parseBook((int, String) a) {
    try {
      final j = jsonDecode(a.$2) as Map<String, dynamic>;
      if (j['n'] != a.$1) return null;
      return [
        for (final u in j['u'] as List)
          BkUnit([for (final p in u['h'] as List) p as Object], u['m'] as Object?, [for (final p in u['s'] as List) p as Object]),
      ];
    } catch (_) {
      return null;
    }
  }

  static String? _heads;

  /// البحث الكامل (طلب المالك ١٣ ديسمبر): برقم الحديث، أو بكلمة أو جزء من النص —
  /// في متون الأحاديث وأسانيدها وعناوين الأبواب كلها (ملف بحث داخل التطبيق)، وفي نص الشرح في الكتب المنزَّلة.
  static Future<BkFound> find(String q) async {
    await index();
    final latin = toLatinDigits(q.trim());
    final num = int.tryParse(latin);
    if (num != null) {
      final at = _byNum[num];
      return BkFound([if (at != null) BkHit(at.$1, at.$2, false, '')], const [], 0);
    }
    final nq = normalizeArabic(q);
    if (nq.length < 2) return const BkFound([], [], 0);
    _heads ??= await rootBundle.loadString('assets/data/bukhari_heads.txt');
    final heads = await compute(scanHeads, (_heads!, nq, 80));
    final saved = (await BukhariSharh.saved()).toList()..sort();
    final dir = await store.dirPath();
    final inSharh = dir.isEmpty || saved.isEmpty ? <BkHit>[] : await compute(_scanSharh, (dir, [for (final n in saved) '$dir/${key(n)}.json'], saved, nq, 80));
    // لا تتكرر الوحدة نفسها في القسمين
    final seen = {for (final h in heads) '${h.book}:${h.unit}'};
    return BkFound(heads, [for (final h in inSharh) if (!seen.contains('${h.book}:${h.unit}')) h], saved.where((n) => n > 0).length);
  }

  /// بحث في الفهرس (عناوين الأبواب وأطراف المتون) بعد إزالة التشكيل، أو برقم الحديث.
  static Future<List<(int book, int unit, BkRow row)>> search(String q, String Function(String) norm, {int limit = 60}) async {
    final books = await index();
    final out = <(int, int, BkRow)>[];
    final digitsOnly = q.trim().replaceAllMapped(RegExp('[٠-٩]'), (m) => '${m[0]!.codeUnitAt(0) - 0x660}');
    final num = int.tryParse(digitsOnly);
    if (num != null) {
      final at = _byNum[num];
      if (at != null) out.add((at.$1, at.$2, books.firstWhere((b) => b.n == at.$1).rows[at.$2]));
      return out;
    }
    final nq = norm(q);
    if (nq.length < 2) return out;
    for (final b in books) {
      for (var i = 0; i < b.rows.length; i++) {
        final r = b.rows[i];
        if (norm(r.bab).contains(nq) || norm(r.snip).contains(nq)) {
          out.add((b.n, i, r));
          if (out.length >= limit) return out;
        }
      }
    }
    return out;
  }
}


class BkHit {
  final int book, unit;
  final bool inSharh;
  final String snippet;
  const BkHit(this.book, this.unit, this.inSharh, this.snippet);
}

class BkFound {
  final List<BkHit> heads, sharh;
  final int savedBooks;
  const BkFound(this.heads, this.sharh, this.savedBooks);
}

String _around(String s, int at, int len) {
  final a = (at - 45).clamp(0, s.length), b = (at + len + 55).clamp(0, s.length);
  return '${a > 0 ? '…' : ''}${s.substring(a, b).trim()}${b < s.length ? '…' : ''}';
}

/// يبحث في ملف المتون: سطر لكل وحدة «الكتاب<TAB>الوحدة<TAB>النص الموحَّد».
@visibleForTesting
List<BkHit> scanHeads((String, String, int) a) {
  final (text, q, limit) = a;
  final out = <BkHit>[];
  var from = 0;
  while (out.length < limit) {
    final i = text.indexOf(q, from);
    if (i < 0) break;
    final ls = text.lastIndexOf('\n', i) + 1;
    var le = text.indexOf('\n', i);
    if (le < 0) le = text.length;
    final line = text.substring(ls, le);
    final p = line.split('\t');
    if (p.length >= 3) {
      final body = p.sublist(2).join(' ');
      final at = body.indexOf(q);
      out.add(BkHit(int.parse(p[0]), int.parse(p[1]), false, _around(body, at < 0 ? 0 : at, q.length)));
    }
    from = le + 1;
  }
  return out;
}

/// يبحث في نص الشرح داخل ملفات الكتب المنزَّلة (في خيط منفصل)، ويحدد الوحدة بعدّ بداياتها قبل موضع الكلمة.
List<BkHit> _scanSharh((String, List<String>, List<int>, String, int) a) {
  final (_, paths, books, q, limit) = a;
  final out = <BkHit>[];
  final strip = RegExp(r'\[\["|","[a-z]*"\]|\]\]|\["|"\]|","|[\[\]"]');
  for (var k = 0; k < paths.length && out.length < limit; k++) {
    final raw = store.readPathSync(paths[k]);
    if (raw == null) continue;
    final s = normalizeArabic(raw);
    var from = 0, unit = -1, scanned = 0;
    while (out.length < limit) {
      final i = s.indexOf(q, from);
      if (i < 0) break;
      // عدّ بدايات الوحدات حتى موضع الكلمة
      var j = s.indexOf('{"h":', scanned);
      while (j >= 0 && j < i) {
        unit++;
        scanned = j + 5;
        j = s.indexOf('{"h":', scanned);
      }
      if (unit >= 0) {
        final a0 = (i - 60).clamp(0, s.length), b0 = (i + q.length + 80).clamp(0, s.length);
        final snip = s.substring(a0, b0).replaceAll(strip, ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
        out.add(BkHit(books[k], unit, true, '…$snip…'));
      }
      // نتيجة واحدة لكل وحدة
      final next = s.indexOf('{"h":', i);
      if (next < 0) break;
      from = next;
    }
  }
  return out;
}
