import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'models.dart';
import 'pack_store_stub.dart' if (dart.library.io) 'pack_store_io.dart' as store;

/// تفسير «منار العاملين في تطبيق الكتاب المبين» (التفسير الإيماني العملي للقرآن الكريم)
/// للشيخ وحيد بن عبد السلام بالي ود. إبراهيم بن مهدي متولي.
///
/// كل سورة ملف في assets/manar/NNN.json داخل التطبيق، فيعمل التفسير دون إنترنت.
/// وعند فتح السورة يُفحص الملف نفسه على GitHub؛ فإن صُحِّح هناك حُفظت النسخة المصحَّحة
/// وظهرت في المرة التالية دون تحديث التطبيق.
/// الملف 000 مقدمة الكتاب، وفي ملف 114 خاتمة التفسير.
class Manar {
  static const source = 'التفسير الإيماني العملي للقرآن – الشيخ وحيد بالي ود. إبراهيم متولي';
  static const sourceEn = 'The Practical Faith-Based Tafsir of the Quran – Sheikh Waheed Bali & Dr. Ibrahim Metwally';
  static const remote = 'https://raw.githubusercontent.com/ghajaj2018/sharia-fi-hayatik/main/assets/manar/';

  static final Map<int, List<AyahTafsir>> _units = {};
  static final Map<int, List<(String, String)>> _docs = {};
  static final Map<int, Future<void>> _loading = {};
  static final Set<int> _checked = {};

  static String _name(int n) => n.toString().padLeft(3, '0');

  /// تفسير الآية إن كانت سورتها محمّلة (يُستدعى بعد [load]).
  static AyahTafsir? forAyah(int s, int a) {
    final l = _units[s];
    if (l == null) return null;
    for (final t in l) {
      if (a >= t.from && a <= t.to) return t;
    }
    return null;
  }

  /// وحدات تفسير السورة كلها بالترتيب (للقراءة المتصلة).
  static List<AyahTafsir> units(int s) => _units[s] ?? const [];

  static bool loaded(int s) => _units.containsKey(s) || _docs.containsKey(s);

  /// المقدمة (0) أو الخاتمة (114): قائمة (نوع الفقرة، النص).
  static List<(String, String)> doc(int n) => _docs[n] ?? const [];

  /// يحمّل السورة مرة واحدة: النسخة المصحَّحة المحفوظة إن وُجدت، وإلا المدمجة في التطبيق.
  static Future<void> load(int s) => _loading[s] ??= _load(s);

  static Future<void> _load(int s) async {
    String? body;
    try {
      body = await store.readKey('manar_${_name(s)}');
    } catch (_) {}
    var ok = body != null && _apply(s, body);
    if (!ok) {
      try {
        body = await rootBundle.loadString('assets/manar/${_name(s)}.json');
        ok = _apply(s, body);
      } catch (_) {}
    }
    _refresh(s, body);
  }

  /// يقبل الملف فقط إن كان سليماً، فلا يُفسد ملفٌ ناقص ما عندنا.
  @visibleForTesting
  static bool apply(int s, String body) => _apply(s, body);

  static bool _apply(int s, String body) {
    try {
      final j = jsonDecode(body) as Map<String, dynamic>;
      if (j['s'] != s) return false;
      final u = j['u'] as List?;
      if (u != null) {
        _units[s] = [
          for (final e in u)
            AyahTafsir.fromJson({
              'surah': s,
              'from': e[0],
              'to': e[1],
              'tafsir': e[2],
              'message': e[3],
              'applications': e[4],
              'source': source,
            })
        ];
      }
      final d = j['doc'] as List?;
      if (d != null) _docs[s] = [for (final e in d) ('${e[0]}', '${e[1]}')];
      return u != null || d != null;
    } catch (_) {
      return false;
    }
  }

  /// يفحص GitHub مرة في كل تشغيل للسورة، دون أن يعطّل شيئاً إن لم يوجد اتصال.
  static Future<void> _refresh(int s, String? current) async {
    if (kIsWeb || !_checked.add(s)) return;
    try {
      final r = await http.get(Uri.parse('$remote${_name(s)}.json')).timeout(const Duration(seconds: 12));
      if (r.statusCode != 200) return;
      final body = utf8.decode(r.bodyBytes);
      if (body == current) return;
      if (_apply(s, body)) await store.writeKey('manar_${_name(s)}', body);
    } catch (_) {}
  }
}
