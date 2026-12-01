import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../util/arabic.dart';
import 'models.dart';
import 'manar.dart';
import 'sync.dart';
import 'quran_remote.dart';

/// مصدر البيانات. الشاشات لا تعرف إلا هذه الدوال، فلا يهمها من أين جاءت المادة.
/// ترتيب التحميل:
///   1) البيانات المدمجة في التطبيق (تعمل دائماً، حتى أول تشغيل بلا إنترنت).
///   2) آخر «حزمة محتوى» محفوظة على الجهاز إن وُجدت (أحدث من المدمجة).
///   3) في الخلفية: يسأل الخادم عن رقم الإصدار، وينزّل الحزمة إن تغيّرت، ويحفظها، ويعرضها فوراً.
class Repository extends ChangeNotifier {
  List<Surah> surahs = [];
  Map<int, List<String>> quran = {};
  List<AyahTafsir> tafsir = [];
  List<HadithBook> books = [];
  List<HadithElement> elements = [];
  List<Hadith> hadiths = [];
  List<Activity> activities = [];
  List<SearchEntry> _index = [];

  /// مصدر المادة المعروضة الآن: 'bundled' أو رقم إصدار الحزمة.
  String contentVersion = 'bundled';
  DateTime? lastSync;
  final ContentSync _sync;
  final QuranRemote _quranRemote;
  Repository({ContentSync? sync, QuranRemote? quranRemote})
      : _sync = sync ?? ContentSync(),
        _quranRemote = quranRemote ?? QuranRemote();

  /// هل السورة كاملة على الجهاز؟
  bool hasFullSurah(int n) => (quran[n]?.length ?? 0) >= surah(n).ayahCount;

  /// ينزّل السورة كاملة إن لم تكن على الجهاز. يعيد false إن تعذّر (لا إنترنت).
  Future<bool> ensureSurah(int n) async {
    if (hasFullSurah(n)) return true;
    final ayahs = await _quranRemote.surah(n);
    if (ayahs == null || ayahs.length < surah(n).ayahCount) return false;
    quran[n] = ayahs;
    _buildIndex();
    notifyListeners();
    return true;
  }

  static Future<List> _asset(String f) async => jsonDecode(await rootBundle.loadString('assets/data/$f')) as List;

  Future<void> load() async {
    surahs = (await _asset('surahs.json')).map((e) => Surah.fromJson(e)).toList();
    quran = {for (final e in await _asset('quran_sample.json')) e['surah'] as int: List<String>.from(e['ayahs'])};
    tafsir = (await _asset('tafsir_sample.json')).map((e) => AyahTafsir.fromJson(e)).toList();
    books = (await _asset('hadith_books.json')).map((e) => HadithBook.fromJson(e)).toList();
    elements = (await _asset('hadith_elements.json')).map((e) => HadithElement.fromJson(e)).toList();
    hadiths = (await _asset('hadiths_sample.json')).map((e) => Hadith.fromJson(e)).toList();
    activities = (await _asset('activities_sample.json')).map((e) => Activity.fromJson(e)).toList();

    // نص المصحف كاملاً من التطبيق نفسه، فيعمل البحث والتفسير دون إنترنت
    final all = await QuranRemote.bundled();
    if (all != null) {
      final m = <int, List<String>>{};
      for (final x in all) {
        (m[x[0] as int] ??= []).add('${x[4]}');
      }
      quran = m;
    }

    final cached = await _sync.readCached();
    if (cached != null) {
      try {
        applyPack(cached);
      } catch (_) {
        // حزمة تالفة: نبقى على المدمجة، وتُستبدل في المزامنة القادمة
      }
    }
    _buildIndex();
  }

  /// يُستدعى بعد ظهور الواجهة؛ لا يعطّل التشغيل ولا يُظهر خطأ إن لم يوجد اتصال.
  /// يعيد true إن وصلت مادة جديدة.
  Future<bool> refresh({bool force = false}) async {
    final pack = await _sync.fetchIfNewer(force ? null : contentVersion);
    if (pack == null) return false;
    applyPack(pack);
    _buildIndex();
    lastSync = DateTime.now();
    notifyListeners();
    return true;
  }

  /// يطبّق حزمة الخادم (نفس شكل الملفات المدمجة). القائمة الفارغة لا تمسح المدمجة،
  /// حتى لا يظهر قسم خالياً قبل أن تُنشر مادته على الخادم.
  @visibleForTesting
  void applyPack(Map<String, dynamic> p) {
    if (p['format'] != 1) throw const FormatException('unknown pack format');
    List l(String k) => (p[k] as List?) ?? const [];
    if (l('surahs').isNotEmpty) surahs = l('surahs').map((e) => Surah.fromJson(e)).toList();
    if (l('quran').isNotEmpty) {
      quran = {...quran, for (final e in l('quran')) e['surah'] as int: List<String>.from(e['ayahs'])};
    }
    if (l('tafsir').isNotEmpty) tafsir = l('tafsir').map((e) => AyahTafsir.fromJson(e)).toList();
    if (l('books').isNotEmpty) books = l('books').map((e) => HadithBook.fromJson(e)).toList();
    if (l('hadiths').isNotEmpty) hadiths = l('hadiths').map((e) => Hadith.fromJson(e)).toList();
    if (l('activities').isNotEmpty) activities = l('activities').map((e) => Activity.fromJson(e)).toList();
    contentVersion = '${p['version']}';
  }

  Surah surah(int n) => surahs[n - 1];
  String? ayahText(int s, int a) {
    final l = quran[s];
    return (l != null && a >= 1 && a <= l.length) ? l[a - 1] : null;
  }

  AyahTafsir? tafsirFor(int s, int a) {
    final m = Manar.forAyah(s, a);
    if (m != null) return m;
    for (final t in tafsir) {
      if (t.covers(s, a)) return t;
    }
    return null;
  }

  HadithBook book(String id) => books.firstWhere((b) => b.id == id, orElse: () => HadithBook.fromJson({'id': id, 'nameAr': id, 'nameEn': id}));
  Hadith? hadith(String id) {
    for (final h in hadiths) {
      if (h.id == id) return h;
    }
    return null;
  }

  Activity? activity(String id) {
    for (final a in activities) {
      if (a.id == id) return a;
    }
    return null;
  }


  void _buildIndex() {
    _index = [];
    quran.forEach((s, ayahs) {
      for (var i = 0; i < ayahs.length; i++) {
        final t = tafsirFor(s, i + 1);
        _index.add(SearchEntry(Section.quran, 'ayah:$s:${i + 1}', ayahs[i],
            normalizeArabic('${ayahs[i]} ${t?.tafsir ?? ''} ${t?.message ?? ''} ${t?.applications.join(' ') ?? ''}')));
      }
    });
    for (final h in hadiths) {
      _index.add(SearchEntry(Section.sunnah, 'hadith:${h.id}', h.text, normalizeArabic('${h.text} ${jsonEncode(h.commentary)}')));
    }
    for (final a in activities) {
      _index.add(SearchEntry(Section.trade, 'act:${a.id}', a.nameAr,
          normalizeArabic('${a.nameAr} ${a.nameEn} ${[...?a.fiqh, ...?a.haram, ...?a.zakat].join(' ')}')));
    }
  }

  /// بحث موحّد مع تصفية اختيارية بالقسم.
  List<SearchEntry> search(String query, {Section? only}) {
    final q = normalizeArabic(query);
    if (q.isEmpty) return const [];
    final words = q.split(' ');
    return _index.where((e) => (only == null || e.section == only) && words.every(e.normalized.contains)).toList();
  }
}

enum Section { quran, sunnah, trade }

class SearchEntry {
  final Section section;
  final String ref, display, normalized;
  SearchEntry(this.section, this.ref, this.display, this.normalized);
}
