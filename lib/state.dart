import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'data/repository.dart';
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

  void setMethod(String m) {
    prefs.setString('method', m);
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

  /// خط المصحف (أمر المالك ي): سميك أسود (الأصل) أو عادي كما في الصورة.
  bool get mushafBold => prefs.getBool('mushafBold') ?? true;
  void setMushafBold(bool v) {
    prefs.setBool('mushafBold', v);
    notifyListeners();
  }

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
