import 'dart:convert';
import 'package:flutter/services.dart';
import '../logic/mushaf.dart';
import 'package:http/http.dart' as http;
import 'pack_store_stub.dart' if (dart.library.io) 'pack_store_io.dart' as store;

/// نص المصحف كاملاً: يُنزَّل سورةً سورة عند فتحها أول مرة، ويُحفظ على الجهاز
/// فيعمل بعدها دون إنترنت. المصدر: Al-Quran Cloud (نسخة quran-uthmani، وأصلها مشروع تنزيل).
/// حين يُربط خادم التطبيق تأتي السور كلها مع «حزمة المحتوى» فلا يُحتاج إلى هذا.
class QuranRemote {
  /// نص المصحف كاملاً مدمج في التطبيق (assets/data/quran.json): [سورة، آية، صفحة، جزء، نص].
  static List<List<dynamic>>? _bundled;
  static Future<List<List<dynamic>>?> bundled() async {
    if (_bundled != null) return _bundled;
    try {
      final raw = await rootBundle.loadString('assets/data/quran.json');
      _bundled = [for (final x in jsonDecode(raw) as List) x as List<dynamic>];
    } catch (_) {}
    return _bundled;
  }

  final http.Client _client;
  QuranRemote({http.Client? client}) : _client = client ?? http.Client();

  static const _basmalaWords = 4;

  /// المصدر يضع البسملة في أول الآية الأولى لكل سورة (عدا الفاتحة والتوبة)،
  /// والتطبيق يعرضها منفصلة فوق السورة، فتُحذف من نص الآية.
  static String stripBasmala(int surah, int ayah, String text) {
    if (surah == 1 || surah == 9 || ayah != 1) return text;
    final words = text.trim().split(RegExp(r'\s+'));
    if (words.length > _basmalaWords && words[0].replaceAll(RegExp(r'[^بسم]'), '').startsWith('بسم')) {
      return words.sublist(_basmalaWords).join(' ');
    }
    return text;
  }

  Future<List<String>?> surah(int n) async {
    final b = await bundled();
    if (b != null) return [for (final x in b) if (x[0] == n) '${x[4]}'];
    final key = 'quran_$n';
    final cached = await store.readKey(key);
    if (cached != null) {
      try {
        return List<String>.from(jsonDecode(cached) as List);
      } catch (_) {}
    }
    try {
      final r = await _client.get(Uri.parse('https://api.alquran.cloud/v1/surah/$n/quran-uthmani')).timeout(const Duration(seconds: 25));
      if (r.statusCode != 200) return null;
      final data = (jsonDecode(utf8.decode(r.bodyBytes)) as Map)['data'] as Map;
      final ayahs = [
        for (final a in data['ayahs'] as List) stripBasmala(n, (a['numberInSurah'] as num).toInt(), '${a['text']}'),
      ];
      await store.writeKey(key, jsonEncode(ayahs));
      return ayahs;
    } catch (_) {
      return null;
    }
  }

  /// آيات صفحة من مصحف المدينة (1..604)، مع حفظها على الجهاز.
  Future<List<PageAyah>?> page(int n) async {
    final b = await bundled();
    if (b != null) {
      return [for (final x in b) if (x[2] == n) PageAyah(x[0] as int, x[1] as int, x[3] as int, '${x[4]}')];
    }
    final key = 'page_$n';
    final cached = await store.readKey(key);
    if (cached != null) {
      try {
        return [for (final x in jsonDecode(cached) as List) PageAyah.fromJson(Map<String, dynamic>.from(x))];
      } catch (_) {}
    }
    try {
      final r = await _client.get(Uri.parse('https://api.alquran.cloud/v1/page/$n/quran-uthmani')).timeout(const Duration(seconds: 25));
      if (r.statusCode != 200) return null;
      final data = (jsonDecode(utf8.decode(r.bodyBytes)) as Map)['data'] as Map;
      final list = [
        for (final a in data['ayahs'] as List)
          PageAyah(
            ((a['surah'] as Map)['number'] as num).toInt(),
            (a['numberInSurah'] as num).toInt(),
            (a['juz'] as num).toInt(),
            stripBasmala(((a['surah'] as Map)['number'] as num).toInt(), (a['numberInSurah'] as num).toInt(), '${a['text']}'),
          ),
      ];
      await store.writeKey(key, jsonEncode([for (final x in list) x.toJson()]));
      return list;
    } catch (_) {
      return null;
    }
  }
}
