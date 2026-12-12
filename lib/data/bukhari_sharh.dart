import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'pack_store_stub.dart' if (dart.library.io) 'pack_store_io.dart' as store;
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
    return _loading[n] ??= _load(n, progress).whenComplete(() => _loading.remove(n));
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
    if (u == null) throw const FormatException('ملف الكتاب غير سليم');
    await store.writeKey(key(n), body);
    return _books[n] = u;
  }

  static Future<String> _download(int n, void Function(double)? progress) async {
    final c = http.Client();
    try {
      final r = await c.send(http.Request('GET', Uri.parse('$remote${n.toString().padLeft(2, '0')}.json.gz'))).timeout(const Duration(seconds: 30));
      if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
      final total = r.contentLength ?? (book(n)?.size ?? 0);
      final bytes = <int>[];
      await for (final chunk in r.stream.timeout(const Duration(seconds: 60))) {
        bytes.addAll(chunk);
        if (progress != null && total > 0) progress((bytes.length / total).clamp(0, 1).toDouble());
      }
      return utf8.decode(gz.gunzip(bytes));
    } finally {
      c.close();
    }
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
