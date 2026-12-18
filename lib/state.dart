import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'data/repository.dart';
import 'logic/prayer.dart';
import 'l10n.dart';

/// حالة التطبيق: اللغة، المفضلة، حجم خط المصحف. تُحفظ على الجهاز.
class AppState extends ChangeNotifier {
  final Repository repo;
  final SharedPreferences prefs;
  AppState(this.repo, this.prefs)
      : ar = (prefs.getString('lang') ?? 'ar') == 'ar',
        quranFont = prefs.getDouble('fs') ?? 26,
        favorites = prefs.getStringList('favs') ?? [] {
    // وصول مادة جديدة من الخادم يعيد بناء الشاشات
    repo.addListener(notifyListeners);
    PrayerPrefs.load(prefs);
  }

  bool ar;
  double quranFont;
  List<String> favorites;

  String t(String key) => tr(ar, key);

  /// السمة: 0 حسب الجهاز، 1 فاتح، 2 داكن.
  int get theme => prefs.getInt('theme') ?? 0;
  ThemeMode get themeMode => const [ThemeMode.system, ThemeMode.light, ThemeMode.dark][theme.clamp(0, 2)];
  void setTheme(int v) {
    prefs.setInt('theme', v);
    notifyListeners();
  }

  /// موضع «تابع القراءة»: آخر آية فُتحت (ayah:S:A). يُحفظ دون إعادة بناء الشاشات.
  String? get lastRead => prefs.getString('last');
  void markRead(int surah, int ayah) => prefs.setString('last', 'ayah:$surah:$ayah');

  void toggleLang() {
    ar = !ar;
    prefs.setString('lang', ar ? 'ar' : 'en');
    notifyListeners();
  }

  void changeFont(double delta) {
    quranFont = (quranFont + delta).clamp(18, 40);
    prefs.setDouble('fs', quranFont);
    notifyListeners();
  }

  // «تابع لاحقاً»: قائمة منفصلة عن المفضلة
  List<String> get later => prefs.getStringList('later') ?? [];
  bool isLater(String ref) => later.contains(ref);
  bool toggleLater(String ref) {
    final l = later;
    final added = !l.contains(ref);
    added ? l.add(ref) : l.remove(ref);
    prefs.setStringList('later', l);
    notifyListeners();
    return added;
  }

  // دروس المسارات المنجزة (pathId|ref)
  List<String> get done => prefs.getStringList('done') ?? [];
  void toggleDone(String key) {
    final d = done;
    d.contains(key) ? d.remove(key) : d.add(key);
    prefs.setStringList('done', d);
    notifyListeners();
  }

  // موقع مواقيت الصلاة: مدينة من القائمة أو 'gps'
  String get city => prefs.getString('city') ?? 'riyadh';
  String? get method => prefs.getString('method');
  double? get gpsLat => prefs.getDouble('gpsLat');
  double? get gpsLng => prefs.getDouble('gpsLng');
  void setCity(String c, {double? lat, double? lng}) {
    // طريقة الحساب تتبع البلد الجديد ما لم يخترها المستخدم بعده
    if (c != city) prefs.remove('method');
    prefs.setString('city', c);
    if (lat != null) prefs.setDouble('gpsLat', lat);
    if (lng != null) prefs.setDouble('gpsLng', lng);
    notifyListeners();
  }

  /// مدينة من القاعدة العالمية (أمر المالك ١٨ ديسمبر): تُحفظ تفاصيلها كاملة فلا تحتاج القاعدة لحساب المواقيت.
  /// city = 'w:<الرقم>'.
  void setWorldPlace({required int id, required String ar, required String en, required double lat, required double lng, required String cc, required String tz}) {
    final c = 'w:$id';
    if (c != city) prefs.remove('method');
    prefs.setString('place_ar', ar);
    prefs.setString('place_en', en);
    prefs.setDouble('place_lat', lat);
    prefs.setDouble('place_lng', lng);
    prefs.setString('place_cc', cc);
    prefs.setString('place_tz', tz);
    prefs.setString('city', c);
    notifyListeners();
  }

  /// توقيت موقع GPS ودولته وأقرب مدينة إليه (من القاعدة العالمية).
  void setGpsZone({required String tz, required String cc, required String ar, required String en}) {
    prefs.setString('gps_tz', tz);
    prefs.setString('gps_cc', cc);
    prefs.setString('gps_near_ar', ar);
    prefs.setString('gps_near_en', en);
    notifyListeners();
  }

  void setMethod(String m) {
    prefs.setString('method', m);
    notifyListeners();
  }

  /// إعدادات حساب المواقيت وعرضها (مذهب العصر، التعديل بالدقائق، تعديل الهجري، ١٢/٢٤ ساعة).
  void setPrayerPref(String key, Object v) {
    if (v is bool) prefs.setBool(key, v);
    if (v is int) prefs.setInt(key, v);
    PrayerPrefs.load(prefs);
    notifyListeners();
  }


  // آخر صفحة قُرئت في المصحف
  int get lastPage => prefs.getInt('lastPage') ?? 1;
  void setLastPage(int p) => prefs.setInt('lastPage', p);

  // القارئ المختار للتلاوة
  /// طريقة المصحف: 'read' أقرأ بنفسي، 'listen' أستمع لقارئ.
  String get mushafMode => prefs.getString('mushafMode') ?? 'read';
  void setMushafMode(String m) {
    prefs.setString('mushafMode', m);
    notifyListeners();
  }

  // ===== قائمة «القرآن الكريم» (أمر المالك ٩ ديسمبر) =====
  bool _b(String k, bool d) => prefs.getBool(k) ?? d;
  void _setB(String k, bool v) {
    prefs.setBool(k, v);
    notifyListeners();
  }

  /// القراءة الليلية: صفحة داكنة وكتابة فاتحة.
  bool get mushafNight => _b('mushafNight', false);
  void setMushafNight(bool v) => _setB('mushafNight', v);

  /// إخفاء الآيات وعودتها (للمراجعة والحفظ): تُخفى الأسطر وتظهر سطراً سطراً باللمس.
  bool get mushafHide => _b('mushafHide', false);
  void setMushafHide(bool v) => _setB('mushafHide', v);

  /// عدم إطفاء الشاشة أثناء القراءة.
  bool get keepScreenOn => _b('keepScreenOn', true);
  void setKeepScreenOn(bool v) => _setB('keepScreenOn', v);

  /// اتجاه المصحف: 0 تلقائي، 1 عمودي، 2 أفقي.
  int get mushafOrientation => prefs.getInt('mushafOrient') ?? 0;
  void setMushafOrientation(int v) {
    prefs.setInt('mushafOrient', v);
    notifyListeners();
  }

  /// الختمة: الصفحات المقروءة في الختمة الحالية، وعدد الختمات المكتملة.
  Set<int> get khatmaPages => {for (final x in prefs.getStringList('khatmaPages') ?? const <String>[]) int.tryParse(x) ?? 0}..remove(0);
  int get khatmaDone => prefs.getInt('khatmaDone') ?? 0;
  void markKhatmaPage(int p) {
    final l = prefs.getStringList('khatmaPages') ?? <String>[];
    if (l.contains('$p')) return;
    l.add('$p');
    if (l.length >= 604) {
      prefs.setInt('khatmaDone', khatmaDone + 1);
      prefs.setStringList('khatmaPages', <String>[]);
    } else {
      prefs.setStringList('khatmaPages', l);
    }
  }

  void resetKhatma() {
    prefs.setStringList('khatmaPages', <String>[]);
    notifyListeners();
  }

  /// التفسير الإضافي المختار (null: التفسير الإيماني العملي وحده)، وترجمة المعاني، ومعاني الكلمات.
  String? get extraTafsir => prefs.getString('xTafsir');
  String? get extraTrans => prefs.getString('xTrans');
  bool get extraGharibOn => prefs.getBool('xGharib') ?? false;
  void setExtra(String key, String? v) {
    v == null ? prefs.remove(key) : prefs.setString(key, v);
    notifyListeners();
  }

  void setGharib(bool v) => _setB('xGharib', v);

  /// «لوّن مصحفك» (أمر المالك ٩ ديسمبر): ٠ الأزرق الأصلي، ثم ألوان mushafTints.
  int get mushafTint => prefs.getInt('mushafTint') ?? 0;
  void setMushafTint(int v) {
    prefs.setInt('mushafTint', v);
    notifyListeners();
  }

  /// خط المصحف (أمر المالك ي): سميك أسود (الأصل) أو عادي كما في الصورة.
  bool get mushafBold => prefs.getBool('mushafBold') ?? true;
  void setMushafBold(bool v) {
    prefs.setBool('mushafBold', v);
    notifyListeners();
  }

  // ===== العلامات المرجعية (أمر المالك ٩ ديسمبر) =====
  /// كل علامة: «سورة:آية:صفحة:وقت الإضافة»، والأحدث آخراً.
  List<(int surah, int ayah, int page, int added)> get bookmarks => [
        for (final x in prefs.getStringList('bookmarks') ?? const <String>[])
          if (x.split(':').length == 4) (int.parse(x.split(':')[0]), int.parse(x.split(':')[1]), int.parse(x.split(':')[2]), int.parse(x.split(':')[3])),
      ];
  bool isBookmarked(int surah, int ayah) => bookmarks.any((b) => b.$1 == surah && b.$2 == ayah);

  /// يضيف العلامة أو يحذفها؛ يعيد true إن أُضيفت.
  bool toggleBookmark(int surah, int ayah, int page) {
    final list = prefs.getStringList('bookmarks') ?? <String>[];
    final i = list.indexWhere((x) => x.startsWith('$surah:$ayah:'));
    if (i >= 0) {
      list.removeAt(i);
    } else {
      list.add('$surah:$ayah:$page:${DateTime.now().millisecondsSinceEpoch}');
    }
    prefs.setStringList('bookmarks', list);
    notifyListeners();
    return i < 0;
  }

  /// «علامة توقف سابقة»: آخر موضع قرأ فيه المستخدم في المصحف (سورة، آية، صفحة).
  (int, int, int)? get lastStop {
    final v = prefs.getString('lastStop')?.split(':');
    if (v == null || v.length != 3) return null;
    return (int.parse(v[0]), int.parse(v[1]), int.parse(v[2]));
  }

  void setLastStop(int surah, int ayah, int page) => prefs.setString('lastStop', '$surah:$ayah:$page');

  String get reciter => prefs.getString('reciter') ?? 'alafasy';
  void setReciter(String id) {
    prefs.setString('reciter', id);
    notifyListeners();
  }

  bool isFav(String ref) => favorites.contains(ref);

  /// يعيد true إذا أُضيف، false إذا أُزيل.
  bool toggleFav(String ref) {
    final added = !isFav(ref);
    added ? favorites.add(ref) : favorites.remove(ref);
    prefs.setStringList('favs', favorites);
    notifyListeners();
    return added;
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);
  static AppState of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
