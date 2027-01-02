import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:just_audio_media_kit/just_audio_media_kit.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'config.dart';
import 'data/repository.dart';
import 'state.dart';
import 'screens/home.dart';
import 'screens/search.dart';
import 'screens/settings.dart';
import 'nav.dart';
import 'widgets.dart';
import 'logic/adhan.dart';
import 'logic/desktop_adhan.dart';
import 'logic/system_bars.dart';
import 'screens/tools.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // الكمبيوتر: تشغيل الصوت (التلاوة والأذان والدروس) عبر media_kit
  if (Platform.isWindows) JustAudioMediaKit.ensureInitialized(windows: true, linux: false);
  final repo = Repository();
  await repo.load();
  final prefs = await SharedPreferences.getInstance();
  final state = AppState(repo, prefs);
  runApp(AppScope(state: state, child: const HudaApp()));
  // إخفاء شريط أزرار أندرويد السفلي (أمر المالك ١٨ ديسمبر)، ويُعاد إخفاؤه عند الرجوع إلى التطبيق
  unawaited(SystemBars.normal());
  AppLifecycleListener(onResume: () => unawaited(SystemBars.normal()));
  // الأذان: يُعاد ترتيب تنبيهات الأيام السبعة القادمة عند كل تشغيل، وعند تغيير المدينة أو طريقة الحساب
  String placeKey() => '${state.city}|${state.method}|${state.gpsLat}|${state.gpsLng}|${prefs.getString('gps_tz')}';
  var last = placeKey();
  unawaited(Adhan.reschedule(prefs, currentPlace(state)).catchError((_) => 0));
  // الكمبيوتر: مؤقّت التطبيق يرفع الأذان والتنبيهات ما دام مفتوحاً أو مصغّراً، ويُعاد الترتيب كل ساعة
  DesktopAdhan.start(() => Adhan.reschedule(prefs, currentPlace(state)).then((_) {}).catchError((_) {}));
  // أول تشغيل في أي مكان في العالم: يُحدَّد الموقع وتوقيته تلقائياً (أمر المالك ١٨ ديسمبر)،
  // ثم الموقع التلقائي يُحدَّث عند كل فتح إذا انتقل المستخدم إلى مدينة أخرى
  unawaited(firstRunPlace(state).then((_) => refreshMyLocation(state)));
  state.addListener(() {
    final k = placeKey();
    if (k != last) {
      last = k;
      unawaited(Adhan.reschedule(prefs, currentPlace(state)).catchError((_) => 0));
  // الموقع التلقائي: يُحدَّث عند الفتح إذا انتقل المستخدم إلى مدينة أخرى
  unawaited(refreshMyLocation(state));
    }
  });
  // تحديث المادة من الخادم في الخلفية بعد ظهور الواجهة؛ لا ينتظره المستخدم.
  unawaited(repo.refresh());
}

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(Brand.green),
    brightness: b,
    primary: dark ? const Color(0xFF7FCB98) : const Color(Brand.green),
    secondary: const Color(Brand.gold),
    surface: dark ? const Color(0xFF16231B) : const Color(Brand.card),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? const Color(0xFF0E1712) : const Color(Brand.paper),
    // خط النسخ العربي: نفس خط الكتابة في الهاتف، والتشكيل فيه واضح
    textTheme: GoogleFonts.notoNaskhArabicTextTheme(ThemeData(brightness: b).textTheme),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: dark ? const Color(0xFF2E4436) : const Color(0xFFE6D7B4)),
      ),
    ),
  );
}

class HudaApp extends StatelessWidget {
  const HudaApp({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return MaterialApp(
      title: AppConfig.name(s.ar),
      debugShowCheckedModeBanner: false,
      locale: Locale(s.ar ? 'ar' : 'en'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: s.themeMode,
      navigatorObservers: [_rootObserver],
      scaffoldMessengerKey: DesktopAdhan.messenger,
      // تقرير الشيخ وحيد (١٩ ديسمبر): «المنطقة الآمنة لشريط الحالة» — شريط ثابت بلون الترويسة خلف الساعة والبطارية،
      // فلا يمرّ نص الصفحة تحتهما عند التمرير
      // أمر المالك (٢٠ ديسمبر ٧:١١ ص): «الساعة والنت والبطارية لم تظهر اعمله شفاف لكي يظهروا» —
      // شريط الحالة شفاف فوق صورة الواجهة، مع ظلّ خفيف متدرّج خلف الرموز، ورموز بيضاء ثابتة.
      // في المصحف يبقى بلون ترويسته الزرقاء.
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        child: Stack(children: [
          child!,
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: ValueListenableBuilder<Color>(
                valueListenable: statusStripColor,
                builder: (_, c, __) => Container(
                  height: MediaQuery.paddingOf(context).top,
                  decoration: c == const Color(0x00000000)
                      ? const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x66000000), Color(0x00000000)],
                          ),
                        )
                      : BoxDecoration(color: c),
                ),
              ),
            ),
          ),
        ]),
      ),
      home: const Shell(),
    );
  }
}

final _rootObserver = NavHistory.observer();

/// الهيكل: شريط سفلي على الهاتف، وشريط جانبي على الحاسوب والشاشات العريضة.
class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int index = 0;
  final _navKeys = List.generate(5, (_) => GlobalKey<NavigatorState>());
  final _observers = List.generate(5, (_) => NavHistory.observer());

  // الشريط السفلي كما في التصميم: الرئيسية، اكتشف، دروس ومسارات، المكتبة، المزيد
  static const _icons = [Icons.home_outlined, Icons.explore_outlined, Icons.school_outlined, Icons.local_library_outlined, Icons.more_horiz];
  static const _selIcons = [Icons.home, Icons.explore, Icons.school, Icons.local_library, Icons.more_horiz];
  static const _keys = ['home', 'discover', 'paths', 'library', 'more'];
  static final _roots = <Widget>[const HomeScreen(), const SearchScreen(), const PathsScreen(), const LibraryScreen(), const MoreScreen()];

  void select(int i) {
    if (i == index) {
      _navKeys[i].currentState?.popUntil((r) => r.isFirst);
    } else {
      setState(() => index = i);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final body = IndexedStack(
      index: index,
      children: [
        for (var i = 0; i < 5; i++)
          Navigator(key: _navKeys[i], observers: [_observers[i]], onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => _roots[i])),
      ],
    );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        final nav = _navKeys[index].currentState!;
        if (nav.canPop()) {
          nav.pop();
        } else if (index != 0) {
          setState(() => index = 0);
        }
      },
      child: Scaffold(
        appBar: index == 0 ? null : const BrandBar(),
        body: wide
            ? Row(children: [
                NavigationRail(
                  selectedIndex: index,
                  onDestinationSelected: select,
                  labelType: NavigationRailLabelType.all,
                  destinations: [for (var i = 0; i < 5; i++) NavigationRailDestination(icon: Icon(_icons[i]), selectedIcon: Icon(_selIcons[i], color: Colors.white), label: Text(s.t(_keys[i])))],
                  indicatorColor: const Color(Brand.green),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: body),
              ])
            : body,
        bottomNavigationBar: wide
            ? null
            : Container(
                decoration: const BoxDecoration(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
                  boxShadow: [BoxShadow(color: Color(0x14000000), blurRadius: 16, offset: Offset(0, -4))],
                ),
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
                  child: NavigationBar(
                    selectedIndex: index,
                    onDestinationSelected: select,
                    indicatorColor: const Color(Brand.green),
                    labelTextStyle: WidgetStatePropertyAll(GoogleFonts.amiri(fontSize: 13.5, fontWeight: FontWeight.w700, color: const Color(Brand.brown))),
                    destinations: [
                      for (var i = 0; i < 5; i++)
                        NavigationDestination(icon: Icon(_icons[i], color: const Color(Brand.brown)), selectedIcon: Icon(_selIcons[i], color: Colors.white), label: s.t(_keys[i])),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

/// ترويسة الصفحات الداخلية: عاجية بخط ذهبي، والاسم بالأخضر بخط Amiri كما في التصميم.
class BrandBar extends StatelessWidget implements PreferredSizeWidget {
  const BrandBar({super.key});
  @override
  Size get preferredSize => const Size.fromHeight(64);
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF101C15) : const Color(0xFFFBF7EE),
        border: const Border(bottom: BorderSide(color: Color(Brand.gold), width: 1.5)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(children: [
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(AppConfig.name(s.ar), style: (s.ar ? GoogleFonts.amiri : GoogleFonts.cairo)(fontSize: 22, fontWeight: FontWeight.w700, color: dark ? const Color(0xFF9FD9B4) : const Color(Brand.green), height: 1.15)),
                Text(s.t('tag'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: dark ? const Color(0xFFE3C58A) : const Color(Brand.brown))),
              ]),
            ),
            IconButton.filled(
              tooltip: s.t('search'),
              style: IconButton.styleFrom(backgroundColor: const Color(Brand.green)),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SearchScreen(focus: true))),
              icon: const Icon(Icons.search, color: Colors.white),
            ),
            const SizedBox(width: 6),
            IconButton.filled(
              tooltip: s.ar ? 'English' : 'العربية',
              style: IconButton.styleFrom(backgroundColor: const Color(Brand.green)),
              onPressed: s.toggleLang,
              icon: Text(s.ar ? 'EN' : 'ع', style: const TextStyle(fontWeight: FontWeight.w800, color: Colors.white)),
            ),
          ]),
        ),
      ),
    );
  }
}
