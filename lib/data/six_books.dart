import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import '../config.dart';
import '../logic/downloads.dart';
import '../util/arabic.dart';

/// حديث من الكتب الستة كما يعيده الخادم (الدالة rushd.search_hadith).
class SixHadith {
  final String book, bookAr, number, matn;
  final List<(String, String)> grades; // (العالم، الحكم)
  SixHadith(this.book, this.bookAr, this.number, this.matn, this.grades);
  String get key => '$book:$number';
  factory SixHadith.fromJson(Map<String, dynamic> j) => SixHadith(
        '${j['book']}',
        '${j['book_ar']}',
        '${j['number']}',
        '${j['matn']}',
        [for (final g in (j['grades'] as List? ?? const [])) ('${g['scholar']}', '${g['grade']}')],
      );
}

/// الكتب الستة بترتيبها (المعرّف كما في الخادم).
const sixBooks = <(String, String, String)>[
  ('bukhari', 'صحيح البخاري', 'Sahih al-Bukhari'),
  ('muslim', 'صحيح مسلم', 'Sahih Muslim'),
  ('abudawud', 'سنن أبي داود', 'Sunan Abi Dawud'),
  ('tirmidhi', 'جامع الترمذي', 'Jami at-Tirmidhi'),
  ('nasai', 'سنن النسائي', 'Sunan an-Nasai'),
  ('ibnmajah', 'سنن ابن ماجه', 'Sunan Ibn Majah'),
];

/// الكتب الستة على الجهاز (assets/data/six_books.json، 34٬153 حديثاً من مشروع hadith-api المفتوح،
/// وهو مصدر قاعدة التطبيق نفسه)، فيعمل البحث دون إنترنت.
class LocalSixBooks {
  static List<(String, String, String, List<(String, String)>, String)>? _all;
  static Future<void>? _loading;

  static Future<void> load() => _loading ??= () async {
        try {
          String raw;
          if (Flavor.lite) {
            // النسخة الخفيفة: الملف يُحمَّل مرة واحدة من «التحميل دون إنترنت»، وإلا فالبحث عبر الخادم
            final b = await Downloads.readLocal(Downloads.sixRel);
            if (b == null) throw StateError('six books not downloaded');
            raw = utf8.decode(b);
          } else {
            raw = await rootBundle.loadString('assets/data/six_books.json');
          }
          _all = await compute(_parse, raw);
        } catch (e) {
          _loading = null;
          rethrow;
        }
      }();

  /// كل الأحاديث (للبحث الذكي)؛ ولا شيء إن تعذّر تحميل الملف (النسخة الخفيفة قبل تنزيله).
  static Future<List<(String, String, String, List<(String, String)>, String)>?> all() async {
    try {
      if (_all == null) await load();
      return _all;
    } catch (_) {
      return null;
    }
  }

  /// بعد تحميل الملف في النسخة الخفيفة.
  static void reset() => _loading = null;

  @visibleForTesting
  static List<(String, String, String, List<(String, String)>, String)> parse(String raw) => _parse(raw);
  @visibleForTesting
  static void useForTest(String raw) => _all = _parse(raw);

  static List<(String, String, String, List<(String, String)>, String)> _parse(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    return [
      for (final x in j['h'] as List)
        (
          '${x[0]}',
          '${x[1]}',
          '${x[2]}',
          [
            for (final g in x[3] as List)
              () {
                final t = '$g', i = t.indexOf(': ');
                return i < 0 ? (t, '') : (t.substring(0, i), t.substring(i + 2));
              }()
          ],
          normalizeArabic('${x[2]}'),
        )
    ];
  }

  static String _bookAr(String b) => sixBooks.firstWhere((x) => x.$1 == b, orElse: () => (b, b, b)).$2;

  /// كل كلمات البحث موجودة في المتن؛ والمطابقة الحرفية للعبارة أولاً.
  static Future<List<SixHadith>> search(String q, {String? book, int limit = 40}) async {
    if (_all == null) await load();
    final all = _all!;
    final nq = normalizeArabic(q);
    final words = nq.split(' ').where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return [];
    final exact = <SixHadith>[], partial = <SixHadith>[];
    for (final x in all) {
      if (book != null && x.$1 != book) continue;
      // أمر الشيخ وحيد (٢٠ ديسمبر): العبرة بالكلمة لا بالحروف — «حياء» لا تطابق «إحياء»
      if (!words.every((w) => _wordIn(x.$5, w))) continue;
      final h = SixHadith(x.$1, _bookAr(x.$1), x.$2, x.$3, x.$4);
      (x.$5.contains(nq) ? exact : partial).add(h);
      if (exact.length >= limit) break;
    }
    return [...exact, ...partial].take(limit).toList();
  }
}

const _okPre = {'', 'ال', 'و', 'ف', 'ب', 'ل', 'ك', 'وال', 'فال', 'بال', 'لل', 'كال', 'وب', 'ول', 'فب', 'فل', 'وك', 'س', 'وس', 'فس'};

/// الكلمة في أول كلمة من النص (بعد سابقة مقبولة)، لا في وسطها؛ والكلمة القصيرة (حرفان) تُطابق كاملة.
bool _wordIn(String s, String w) {
  var i = s.indexOf(w);
  while (i >= 0) {
    final j = s.lastIndexOf(' ', i) + 1;
    if (_okPre.contains(s.substring(j, i))) {
      if (w.length > 2) return true;
      var e = s.indexOf(' ', i + w.length);
      if (e < 0) e = s.length;
      if (e == i + w.length) return true;
    }
    i = s.indexOf(w, i + 1);
  }
  return false;
}

class SixBooksApi {
  static final _client = http.Client();
  static Map<String, String> get _headers => {
        'apikey': Server.anonKey,
        if (Server.anonKey.startsWith('eyJ')) 'Authorization': 'Bearer ${Server.anonKey}',
        'Content-Type': 'application/json',
        'Content-Profile': Server.schema,
        'Accept-Profile': Server.schema,
      };

  /// البحث في متون الكتب الستة. يرمي خطأ عند انقطاع الاتصال.
  static Future<List<SixHadith>> search(String q, {String? book, int limit = 40}) async {
    // البحث على الجهاز أولاً (يعمل دون إنترنت)، والخادم احتياط إن تعذّر
    try {
      return await LocalSixBooks.search(q, book: book, limit: limit);
    } catch (_) {}
    // الخادم قد يتأخر أول مرة (خطأ 500 أو انتهاء المهلة): نعيد المحاولة مرتين
    late http.Response r;
    for (var attempt = 0; attempt < 3; attempt++) {
      if (attempt > 0) await Future<void>.delayed(Duration(milliseconds: 700 * attempt));
      try {
        r = await _client
        .post(Uri.parse('${Server.url}/rest/v1/rpc/search_hadith'),
            headers: _headers, body: jsonEncode({'q': q, if (book != null) 'p_book': book, 'lim': limit}))
        .timeout(const Duration(seconds: 15));
      } catch (e) {
        if (attempt == 2) rethrow;
        continue;
      }
      if (r.statusCode < 500) break;
    }
    if (r.statusCode != 200) throw Exception('server ${r.statusCode}');
    return [for (final j in jsonDecode(utf8.decode(r.bodyBytes)) as List) SixHadith.fromJson(j as Map<String, dynamic>)];
  }
}

/// شرح الشيخ وحيد بالي لحديث: مقروء أو صوتي أو مرئي، ويظهر ما توفّر منها فقط.
class Sharh {
  final String? text, audio, video;
  /// التطبيق العملي للحديث: نقاط «كيف نعمل به».
  final List<String> apply;
  const Sharh({this.text, this.audio, this.video, this.apply = const []});
  bool get isEmpty => (text ?? '').isEmpty && (audio ?? '').isEmpty && (video ?? '').isEmpty && apply.isEmpty;
  factory Sharh.fromJson(Map<String, dynamic> j) => Sharh(
        text: j['text'] as String?,
        audio: j['audio'] as String?,
        video: j['video'] as String?,
        apply: [for (final x in (j['apply'] as List? ?? const [])) '$x'],
      );
}

/// الشروح في ملف data/sharh.json على GitHub: يُضاف الشرح هناك فيظهر في التطبيق دون تحديثه.
/// المفتاح: «الكتاب:رقم الحديث»، مثل "bukhari:1".
class SharhStore {
  static const url = 'https://raw.githubusercontent.com/ghajaj2018/sharia-fi-hayatik/main/data/sharh.json';
  static Map<String, Sharh>? _cache;
  static DateTime? _at;

  static Future<Sharh?> of(String key) async {
    final fresh = _at != null && DateTime.now().difference(_at!) < const Duration(minutes: 30);
    if (_cache == null || !fresh) {
      try {
        final r = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 10));
        if (r.statusCode == 200) {
          final m = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
          _cache = {
            for (final e in m.entries)
              if (!e.key.startsWith('_') && e.value is Map) e.key: Sharh.fromJson(e.value as Map<String, dynamic>)
          };
          _at = DateTime.now();
        }
      } catch (_) {}
    }
    final s = _cache?[key];
    return (s == null || s.isEmpty) ? null : s;
  }
}
