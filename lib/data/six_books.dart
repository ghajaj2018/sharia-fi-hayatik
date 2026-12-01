import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';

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
  const Sharh({this.text, this.audio, this.video});
  bool get isEmpty => (text ?? '').isEmpty && (audio ?? '').isEmpty && (video ?? '').isEmpty;
  factory Sharh.fromJson(Map<String, dynamic> j) =>
      Sharh(text: j['text'] as String?, audio: j['audio'] as String?, video: j['video'] as String?);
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
