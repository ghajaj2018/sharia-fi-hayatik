import 'dart:convert';
import 'package:http/http.dart' as http;
import '../data/pack_store_stub.dart' if (dart.library.io) '../data/pack_store_io.dart' as store;

/// التفاسير الأخرى وترجمات معاني القرآن ومعاني الكلمات (أوامر المالك ٩ ديسمبر).
/// التفسير الأصلي في التطبيق «التفسير الإيماني العملي» تحت إشراف الشيخ وحيد بالي، وهذه إضافات اختيارية:
/// تُنزَّل سورةً سورة عند الحاجة (أو كلها مرة واحدة) وتُحفظ على الجهاز فتعمل بعدها دون إنترنت.
/// المصادر: Al-Quran Cloud (api.alquran.cloud) ومشروع tafsir_api (spa5k، عن quran.com).
enum ExtraKind { tafsir, translation, gharib }

class ExtraSource {
  final String id; // معرّف المصدر عند الخادم
  final String ar, en;
  final ExtraKind kind;
  final bool alq; // true: Al-Quran Cloud، false: tafsir_api
  final bool rtl;
  final String flag; // للترجمات: ألوان العلم (للعرض فقط)
  const ExtraSource(this.id, this.ar, this.en, this.kind, {this.alq = false, this.rtl = true, this.flag = ''});
}

const extraTafsirs = <ExtraSource>[
  ExtraSource('ar.muyassar', 'التفسير الميسر', 'Al-Muyassar', ExtraKind.tafsir, alq: true),
  ExtraSource('ar-tafseer-al-saddi', 'تفسير السعدي', 'As-Saadi', ExtraKind.tafsir),
  ExtraSource('ar-tafsir-ibn-kathir', 'تفسير ابن كثير', 'Ibn Kathir', ExtraKind.tafsir),
  ExtraSource('ar-tafsir-al-mukhtasar', 'المختصر في التفسير', 'Al-Mukhtasar', ExtraKind.tafsir),
  ExtraSource('ar-tafseer-al-qurtubi', 'تفسير القرطبي', 'Al-Qurtubi', ExtraKind.tafsir),
  ExtraSource('ar-tafsir-al-tabari', 'تفسير الطبري', 'At-Tabari', ExtraKind.tafsir),
  ExtraSource('ar-tafsir-al-baghawi', 'تفسير البغوي', 'Al-Baghawi', ExtraKind.tafsir),
];

const extraTranslations = <ExtraSource>[
  ExtraSource('en.sahih', 'English', 'English (Saheeh International)', ExtraKind.translation, alq: true, rtl: false),
  ExtraSource('id.indonesian', 'Indonesia', 'Indonesian', ExtraKind.translation, alq: true, rtl: false),
  ExtraSource('tr.diyanet', 'Türkçe', 'Turkish (Diyanet)', ExtraKind.translation, alq: true, rtl: false),
  ExtraSource('de.bubenheim', 'Deutsch', 'German (Bubenheim & Elyas)', ExtraKind.translation, alq: true, rtl: false),
  ExtraSource('fr.hamidullah', 'Français', 'French (Hamidullah)', ExtraKind.translation, alq: true, rtl: false),
  ExtraSource('es.cortes', 'Español', 'Spanish (Cortes)', ExtraKind.translation, alq: true, rtl: false),
  ExtraSource('pt.elhayek', 'Português', 'Portuguese (El-Hayek)', ExtraKind.translation, alq: true, rtl: false),
  ExtraSource('ur.jalandhry', 'اردو', 'Urdu (Jalandhry)', ExtraKind.translation, alq: true),
  ExtraSource('ug.saleh', 'ئۇيغۇرچە', 'Uyghur (Saleh)', ExtraKind.translation, alq: true),
];

/// معاني الكلمات الغريبة: «الميسر في غريب القرآن».
const extraGharib = ExtraSource('al-muyassar-fi-al-gharib', 'معاني الكلمات (الميسر في غريب القرآن)', 'Word meanings', ExtraKind.gharib);

ExtraSource? extraById(String? id) {
  for (final x in [...extraTafsirs, ...extraTranslations, extraGharib]) {
    if (x.id == id) return x;
  }
  return null;
}

class ExtraTexts {
  static final _client = http.Client();
  static final _mem = <String, Map<int, String>>{};

  static String _key(ExtraSource x, int surah) => 'x_${x.id}_$surah';
  static String keyOf(ExtraSource x, int surah) => _key(x, surah);

  /// يستخرج نصوص الآيات من ردّ tafsir_api مهما كان شكله: قائمة عناصر فيها رقم الآية والنص.
  static Map<int, String> parseSpa(dynamic j) {
    final out = <int, String>{};
    void walk(dynamic v) {
      if (v is List) {
        for (final e in v) {
          walk(e);
        }
      } else if (v is Map) {
        final a = v['ayah'] ?? v['verse'] ?? v['ayah_number'] ?? v['aya'];
        final t = v['text'];
        if (a is num && t is String && t.trim().isNotEmpty) {
          out[a.toInt()] = t.trim();
        } else {
          for (final e in v.values) {
            if (e is List || e is Map) walk(e);
          }
        }
      }
    }

    walk(j);
    return out;
  }

  static Map<int, String> parseAlq(dynamic j) {
    final data = (j as Map)['data'] as Map;
    return {for (final a in data['ayahs'] as List) (a['numberInSurah'] as num).toInt(): '${a['text']}'};
  }

  /// نص المصدر لكل آيات السورة، من الجهاز إن حُفظ، وإلا من الإنترنت ثم يُحفظ.
  static Future<Map<int, String>?> surah(ExtraSource x, int surah) async {
    final k = _key(x, surah);
    if (_mem[k] != null) return _mem[k];
    final cached = await store.readKey(k);
    if (cached != null) {
      try {
        final m = {for (final e in (jsonDecode(cached) as Map).entries) int.parse(e.key as String): '${e.value}'};
        return _mem[k] = m;
      } catch (_) {}
    }
    final url = x.alq ? 'https://api.alquran.cloud/v1/surah/$surah/${x.id}' : 'https://cdn.jsdelivr.net/gh/spa5k/tafsir_api@main/tafsir/${x.id}/$surah.json';
    try {
      final r = await _client.get(Uri.parse(url)).timeout(const Duration(seconds: 30));
      if (r.statusCode != 200) return null;
      final j = jsonDecode(utf8.decode(r.bodyBytes));
      final m = x.alq ? parseAlq(j) : parseSpa(j);
      if (m.isEmpty) return null;
      await store.writeKey(k, jsonEncode({for (final e in m.entries) '${e.key}': e.value}));
      return _mem[k] = m;
    } catch (_) {
      return null;
    }
  }

  static Future<String?> ayah(ExtraSource x, int surah, int ayah) async => (await surah_(x, surah))?[ayah];
  static Future<Map<int, String>?> surah_(ExtraSource x, int s) => surah(x, s);

  /// هل السور كلها محفوظة على الجهاز؟
  static Future<int> savedCount(ExtraSource x) async {
    var n = 0;
    for (var s = 1; s <= 114; s++) {
      if (await store.readKey(_key(x, s)) != null) n++;
    }
    return n;
  }

  /// تنزيل المصدر كاملاً للعمل دون إنترنت. يعيد عدد السور المحفوظة.
  static Future<int> downloadAll(ExtraSource x, void Function(int done) progress, bool Function() cancelled) async {
    var n = 0;
    for (var s = 1; s <= 114; s++) {
      if (cancelled()) break;
      if (await surah(x, s) != null) n++;
      progress(s);
    }
    return n;
  }
}
