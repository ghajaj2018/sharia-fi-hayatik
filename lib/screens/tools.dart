import 'dart:async';
import 'dart:math';
import 'dart:ui' show PlatformDispatcher;
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../logic/compass.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hijri/hijri_calendar.dart';
import '../config.dart';
import '../logic/prayer.dart';
import '../logic/adhan.dart';
import '../logic/places.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../widgets.dart';
import 'home.dart' show display, BooksBanner, homeHead, homeGrid;
import 'quran.dart';
import 'month_times.dart';
import 'search.dart';
import 'settings.dart';
import 'waheed_channels.dart';
import 'sunnah.dart';
import 'adhan_adhkar.dart';
import 'tasbih.dart';
import 'downloads.dart';
import 'books.dart';
import 'learn.dart';
import 'zakat.dart';
import 'ask.dart';
import 'dawah_cards.dart';
import '../logic/dawah_card.dart' show cardsEnabled;

// ========== المكتبة ==========
class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    Widget sec(String kind, String title, String sub, List<Color> c, Widget page) => Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => go(context, page),
            child: Container(
              height: 170,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(Brand.goldLight), width: 2),
                gradient: RadialGradient(center: Alignment.topCenter, radius: 1.3, colors: c),
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                SvgPicture.asset('assets/art/sec_$kind.svg', width: 52),
                Text(title, textAlign: TextAlign.center, style: display(s.ar, size: 17, color: Colors.white)),
                Text(sub, style: const TextStyle(color: Color(0xFFFCEFD0), fontSize: 12.5, fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
        );
    return AppPage(title: s.t('library'), subtitle: s.t('libraryD'), icon: Icons.local_library_rounded, children: [
      Row(children: [
        sec('q', s.ar ? 'القرآن الكريم' : s.t('secQ'), s.ar ? 'تفسير – تطبيق' : '114 surahs', const [Color(0xFF1E7A47), Color(Brand.green), Color(Brand.greenDeep)], const SurahIndexScreen()),
        const SizedBox(width: 8),
        sec('s', s.ar ? 'الأحاديث النبوية' : s.t('secS'), s.ar ? 'شرح – تطبيق' : 'Explanation', const [Color(0xFF9A6430), Color(Brand.brown), Color(Brand.brownDeep)], const BooksScreen()),
      ]),
      const SizedBox(height: 12),
      // كتب الشيخ وحيد بالي: نُقلت من الرئيسية إلى المكتبة بأمر الشيخ
      const BooksBanner(),
      const SizedBox(height: 8),
      ItemRow(badge: '٪', title: s.t('zakat'), subtitle: s.t('zakatD'), onTap: () => go(context, const ZakatScreen())),
    ]);
  }
}

// ========== المزيد ==========
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    void open(Widget page) => go(context, page);
    // أمر المالك (١٩ ديسمبر ٢:١٨ م): «الغي هذه الادوات من الصفحة الأولى وضعها في الصفحة الاخيرة لا اريد ايقونات مكررة»،
    // و(٤:٢٧ م) «لا تحذف ايقونه كتب الشيخ وحيد». فهنا ما ليس في الصفحة الأمامية فقط: كل أيقونة في مكان واحد.
    // أمر المالك (١٩ ديسمبر ٦:٢٣ م): «كل 4 بجانب بعض مثل الصفحة الأولى، وترتب مكتبة الشيخ وحيد بجوار مكتبة العلم، والإعدادات آخر شيء»
    return AppPage(title: s.t('more'), subtitle: s.ar ? 'الأدوات والكتب' : 'Tools & books', icon: Icons.apps_rounded, children: [
      homeHead(s.ar ? 'أدوات' : 'Tools'),
      homeGrid([
        (Icons.calendar_month_rounded, 0xFF5D4037, s.t('q_hijri'), () => open(const HijriScreen())),
        (Icons.percent_rounded, 0xFFAD1457, s.ar ? 'حاسبة الزكاة' : 'Zakat', () => open(const ZakatScreen())),
        (Icons.edit_note_rounded, 0xFF283593, s.t('writeQ'), () => open(const AskScreen())),
        (Icons.download_for_offline_rounded, 0xFF37474F, s.ar ? 'التحميل دون إنترنت' : 'Offline', () => open(const DownloadsScreen())),
      ]),
      const SizedBox(height: 8),
      // أمر المالك (٢٠ ديسمبر): «بطاقات دعوية» بشكل بطاقاته
      homeGrid([
        // أوامر الشيخ وحيد (٢٠ ديسمبر): البحث عن حديث بترتيب الكتب، ونسبته، وحكمه، وشرحه علمياً أو إيمانياً
        // «البحث عن حديث» انتقل إلى الصفحة الأولى تحت الموسوعة (أمر المالك ٢١ ديسمبر)
        // البطاقات الدعوية مغلقة حتى يصل الخط المعتمد (أمر المالك ٢١ ديسمبر)
        if (cardsEnabled) (Icons.style_rounded, 0xFF11751A, s.ar ? 'بطاقات دعوية' : 'Dawah cards', () => open(const DawahCardsScreen())),
        // أمر المالك (٢٦ ديسمبر ٧:٥٦ ص): قنوات الشيخ وحيد الرسمية
        (Icons.podcasts_rounded, 0xFFC9A84A, s.ar ? 'قنوات الشيخ وحيد' : 'Sheikh Waheed channels', () => open(const WaheedChannelsScreen())),
      ]),
      const SizedBox(height: 14),
      homeHead(s.ar ? 'مكتبتي' : 'My library'),
      homeGrid([
        (Icons.local_library_rounded, 0xFF4E342E, s.t('q_library'), () => open(const LibraryScreen())),
        (Icons.menu_book_rounded, 0xFF7A4A1E, 'كتب الشيخ وحيد', () => open(const WaheedBooksScreen())),
        (Icons.star_rounded, 0xFFF9A825, s.t('q_fav'), () => open(const FavoritesScreen())),
        (Icons.bookmark_rounded, 0xFF6D4C41, s.t('q_later'), () => open(const LaterScreen())),
      ]),
      const SizedBox(height: 14),
      // العنوان للعين فقط: حتى لا يُخلط بأيقونة «الإعدادات» تحته عند الضغط بالاسم
      ExcludeSemantics(child: homeHead(s.t('settings'))),
      homeGrid([
        (Icons.settings_rounded, 0xFF546E7A, s.t('settings'),
            () => Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(builder: (_) => const SettingsScreen()))),
      ]),
    ]);
  }
}

// ========== التنبيهات ==========
class NotifScreen extends StatelessWidget {
  const NotifScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final v = s.repo.contentVersion;
    return AppPage(title: s.t('notif'), children: [
      ItemRow(badge: '↻', title: s.t('contentL'), subtitle: v == 'bundled' ? s.t('bundled') : '${s.t('packV')} ${digits(v, s.ar)}', onTap: () => go(context, const SettingsScreen())),
      Text(s.t('notifNote'), style: TextStyle(color: Theme.of(context).hintColor)),
    ]);
  }
}

// ========== تابع لاحقاً ==========
class LaterScreen extends StatelessWidget {
  const LaterScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final list = s.later;
    return AppPage(title: s.t('q_later'), icon: Icons.bookmark_rounded, children: [
      if (list.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Text(s.t('laterEmpty'), textAlign: TextAlign.center)),
      for (final ref in list) ItemRow(badge: '🔖', title: refTitle(s, ref), onTap: () => openRef(context, ref)),
    ]);
  }
}

// ========== التقويم الهجري (أم القرى) ==========
const _hmAr = ['محرم', 'صفر', 'ربيع الأول', 'ربيع الآخر', 'جمادى الأولى', 'جمادى الآخرة', 'رجب', 'شعبان', 'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة'];
const _hmEn = ['Muharram', 'Safar', 'Rabi I', 'Rabi II', 'Jumada I', 'Jumada II', 'Rajab', 'Shaban', 'Ramadan', 'Shawwal', 'Dhu al-Qadah', 'Dhu al-Hijjah'];
const _gmAr = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
/// أسماء الشهور الهجرية والميلادية (تُستعمل في الرئيسية أيضاً).
List<String> hijriMonths(bool ar) => ar ? _hmAr : _hmEn;
List<String> gregMonths(bool ar) => ar ? _gmAr : _gmEn;
const _gmEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _occ = {
  '1-1': ['رأس السنة الهجرية', 'Islamic New Year'],
  '1-10': ['يوم عاشوراء', 'Ashura'],
  '9-1': ['بداية رمضان', 'Ramadan begins'],
  '10-1': ['عيد الفطر', 'Eid al-Fitr'],
  '12-9': ['يوم عرفة', 'Day of Arafah'],
  '12-10': ['عيد الأضحى', 'Eid al-Adha'],
};

class HijriScreen extends StatefulWidget {
  const HijriScreen({super.key});
  @override
  State<HijriScreen> createState() => _HijriScreenState();
}

class _HijriScreenState extends State<HijriScreen> {
  final today = hijriToday();
  late int y = today.hYear, m = today.hMonth;

  void shift(int d) => setState(() {
        m += d;
        if (m < 1) {
          m = 12;
          y--;
        } else if (m > 12) {
          m = 1;
          y++;
        }
      });

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final hm = s.ar ? _hmAr : _hmEn, gm = s.ar ? _gmAr : _gmEn;
    final cal = HijriCalendar();
    final len = cal.getDaysInMonth(y, m);
    final first = cal.hijriToGregorian(y, m, 1);
    final lead = first.weekday % 7; // الأحد = 0
    final wd = s.ar ? ['أحد', 'اثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة', 'سبت'] : ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    final g = DateTime.now();
    final occ = [
      for (var d = 1; d <= len; d++)
        if (_occ['$m-$d'] != null) '${digits(d, s.ar)} ${hm[m - 1]}: ${_occ['$m-$d']![s.ar ? 0 : 1]}',
    ];
    return AppPage(title: s.t('q_hijri'), icon: Icons.calendar_month_rounded, children: [
      LabeledCard(
        label: s.t('today'),
        tone: Tone.green,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${digits(today.hDay, s.ar)} ${hm[today.hMonth - 1]} ${digits(today.hYear, s.ar)} ${s.ar ? 'هـ' : 'AH'}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          Text('${digits(g.day, s.ar)} ${gm[g.month - 1]} ${digits(g.year, s.ar)}', style: TextStyle(color: Theme.of(context).hintColor)),
        ]),
      ),
      Row(children: [
        OutlinedButton(onPressed: () => shift(-1), child: Text(s.t('prevM'))),
        Expanded(child: Text('${hm[m - 1]} ${digits(y, s.ar)}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
        OutlinedButton(onPressed: () => shift(1), child: Text(s.t('nextM'))),
      ]),
      const SizedBox(height: 10),
      GridView.count(
        crossAxisCount: 7,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
        childAspectRatio: .78,
        children: [
          for (final w in wd) Center(child: Text(w, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Theme.of(context).hintColor))),
          for (var i = 0; i < lead; i++) const SizedBox(),
          for (var d = 1; d <= len; d++) _dayCell(context, s, d, first.add(Duration(days: d - 1)), gm),
        ],
      ),
      if (occ.isNotEmpty) ...[const SizedBox(height: 12), LabeledCard(label: s.t('occasions'), tone: Tone.gold, child: Bullets(occ))],
      Text(s.t('hijriNote'), style: TextStyle(fontSize: 12.5, color: Theme.of(context).hintColor)),
    ]);
  }

  Widget _dayCell(BuildContext context, AppState s, int d, DateTime g, List<String> gm) {
    final isToday = d == today.hDay && m == today.hMonth && y == today.hYear;
    final occ = _occ['$m-$d'] != null;
    return Container(
      decoration: BoxDecoration(
        color: isToday ? const Color(Brand.green) : Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: occ ? const Color(Brand.gold) : const Color(0xFFE6D7B4), width: occ ? 2 : 1),
      ),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text(digits(d, s.ar), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: isToday ? Colors.white : null)),
        Text('${digits(g.day, s.ar)} ${gm[g.month - 1]}', maxLines: 1, overflow: TextOverflow.fade, softWrap: false, style: TextStyle(fontSize: 9.5, color: isToday ? const Color(0xFFD8F0E0) : Theme.of(context).hintColor)),
      ]),
    );
  }
}

// ========== مواقيت الصلاة ==========
String fmtHour(double h, bool ar) {
  final mins = (h * 60).round() % 1440;
  final hh = mins ~/ 60, mm = mins % 60;
  // نظام عرض الأوقات: ٢٤ ساعة إن اختاره المستخدم
  if (PrayerPrefs.h24) return '${digits(hh.toString().padLeft(2, '0'), ar)}:${digits(mm.toString().padLeft(2, '0'), ar)}';
  final h12 = ((hh + 11) % 12) + 1;
  return '${digits(h12, ar)}:${digits(mm.toString().padLeft(2, '0'), ar)} ${ar ? (hh < 12 ? 'ص' : 'م') : (hh < 12 ? 'AM' : 'PM')}';
}

/// الموقع الحالي للمواقيت والقبلة: مدينة مختارة (من القائمة أو من دول العالم) أو موقع الجهاز.
/// أمر المالك (١٨ ديسمبر): كل مكان بتوقيته — المنطقة الزمنية للمدينة نفسها مع التوقيت الصيفي.
({String name, double lat, double lng, double tz, String method}) currentPlace(AppState s) {
  final now = DateTime.now();
  final pr = s.prefs;
  if (s.city == 'gps' && s.gpsLat != null) {
    final near = nearestCity(s.gpsLat!, s.gpsLng!);
    final gz = pr.getString('gps_tz');
    final nearName = s.ar ? (pr.getString('gps_near_ar') ?? '') : (pr.getString('gps_near_en') ?? '');
    final cc = pr.getString('gps_cc') ?? near.country;
    return (
      name: s.ar ? 'موقعي الحالي (قرب ${nearName.isNotEmpty ? nearName : near.ar})' : 'My location (near ${nearName.isNotEmpty ? nearName : near.en})',
      lat: s.gpsLat!,
      lng: s.gpsLng!,
      tz: (gz == null ? null : tzOffsetHours(gz, now)) ?? now.timeZoneOffset.inMinutes / 60,
      method: s.method ?? methodForCountry(cc),
    );
  }
  if (s.city.startsWith('w:') && pr.getDouble('place_lat') != null) {
    final cc = pr.getString('place_cc') ?? '';
    final ar = pr.getString('place_ar') ?? '', en = pr.getString('place_en') ?? '';
    final k = Places.country(cc);
    final city = s.ar && ar.isNotEmpty ? ar : en;
    return (
      name: k == null ? city : '$city — ${k.name(s.ar)}',
      lat: pr.getDouble('place_lat')!,
      lng: pr.getDouble('place_lng')!,
      tz: tzOffsetHours(pr.getString('place_tz') ?? '', now) ?? now.timeZoneOffset.inMinutes / 60,
      method: s.method ?? methodForCountry(cc),
    );
  }
  final c = cityById(s.city) ?? cities.first;
  return (name: s.ar ? c.ar : c.en, lat: c.lat, lng: c.lng, tz: cityOffset(c, now), method: s.method ?? c.method);
}

/// رمز دولة الموقع الحالي: دولة المدينة المختارة، أو دولة موقع الجهاز.
String currentCountryId(AppState s) {
  if (s.city == 'gps' && s.gpsLat != null) return s.prefs.getString('gps_cc') ?? nearestCity(s.gpsLat!, s.gpsLng!).country;
  if (s.city.startsWith('w:')) return s.prefs.getString('place_cc') ?? 'sa';
  return (cityById(s.city) ?? cities.first).country;
}

/// موقع الهاتف: دقة منخفضة أولاً (أسرع وأوفر)، ثم دقة عالية (GPS) إن لم يتوفر، ثم آخر موقع معروف.
Future<Position?> _position() async {
  try {
    return await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 15)));
  } catch (_) {}
  try {
    return await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 25)));
  } catch (_) {}
  try {
    return await Geolocator.getLastKnownPosition();
  } catch (_) {}
  return null;
}

/// توقيت موقع GPS ودولته من أقرب مدينة في قاعدة دول العالم.
Future<void> _gpsZone(AppState s, double lat, double lng) async {
  await Places.load();
  final w = Places.nearest(lat, lng);
  if (w != null) s.setGpsZone(tz: w.tzId, cc: w.cc, ar: w.ar, en: w.en);
}

Future<void> useMyLocation(BuildContext context) async {
  final s = AppScope.of(context);
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      if (context.mounted) toast(context, s.ar ? 'خدمة الموقع (GPS) مغلقة في الهاتف: افتحها ثم حاول مرة أخرى' : 'Location services are off');
      await Geolocator.openLocationSettings();
      return;
    }
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
    if (p == LocationPermission.denied || p == LocationPermission.deniedForever) throw Exception();
    final pos = await _position();
    if (pos == null) throw Exception();
    await _gpsZone(s, pos.latitude, pos.longitude);
    s.setCity('gps', lat: pos.latitude, lng: pos.longitude);
    if (context.mounted) toast(context, s.ar ? 'تم تحديد موقعك ✓' : 'Location set ✓');
  } catch (_) {
    if (context.mounted) toast(context, s.t('noGps'));
  }
}

/// أمر المالك (١٨ ديسمبر ٦:١٢ م): «التطبيق سيتم نشره في جميع أنحاء العالم، ولابد لكل مستخدم في أي مكان أن يُحدَّد موقعه لضبط التوقيت».
/// عند أول تشغيل (لم يختر المستخدم موقعاً بعد):
///  ١) تخمين فوري من بلد الهاتف وتوقيته (فلا تظهر مواقيت الرياض لمن في إندونيسيا مثلاً)،
///  ٢) ثم طلب إذن الموقع، فإن وافق حُدّد موقعه الحقيقي (GPS) بتوقيت مكانه.
Future<void> firstRunPlace(AppState s) async {
  if (s.prefs.containsKey('city')) return;
  try {
    await _guessFromDevice(s);
  } catch (_) {}
  try {
    if (!await Geolocator.isLocationServiceEnabled()) return;
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
    if (p != LocationPermission.always && p != LocationPermission.whileInUse) return;
    final pos = await _position();
    if (pos == null) return;
    await _gpsZone(s, pos.latitude, pos.longitude);
    s.setCity('gps', lat: pos.latitude, lng: pos.longitude);
  } catch (_) {}
}

/// أقرب تخمين للموقع بلا GPS: مدينة في بلد الهاتف بنفس توقيته، وإلا أي مدينة بنفس التوقيت.
Future<void> _guessFromDevice(AppState s) async {
  await Places.load();
  final now = DateTime.now();
  final off = now.timeZoneOffset.inMinutes / 60;
  bool same(String? z) => z != null && tzOffsetHours(z, now) == off;
  final region = PlatformDispatcher.instance.locale.countryCode?.toLowerCase();
  void world(WorldCity w) => s.setWorldPlace(id: w.id, ar: w.ar, en: w.en, lat: w.lat, lng: w.lng, cc: w.cc, tz: w.tzId);
  if (region != null && region.isNotEmpty) {
    if (same(countryTz[region])) {
      for (final c in cities) {
        if (c.country == region) {
          s.setCity(c.id);
          return;
        }
      }
    }
    for (final w in Places.citiesAll) {
      if (w.cc == region && same(w.tzId)) {
        world(w); // مرتّبة بالسكان داخل كل دولة
        return;
      }
    }
  }
  for (final c in cities) {
    if (same(countryTz[c.country])) {
      s.setCity(c.id);
      return;
    }
  }
  WorldCity? best;
  for (final w in Places.citiesAll) {
    if ((best == null || w.pop > best.pop) && same(w.tzId)) best = w;
  }
  if (best != null) world(best);
}

/// عند فتح التطبيق: إن كان الموقع تلقائياً، يُحدَّث بهدوء إذا انتقل المستخدم (أكثر من 10 كم).
Future<void> refreshMyLocation(AppState s) async {
  if (s.city != 'gps') return;
  try {
    // من حدّد موقعه قبل هذا الإصدار: يُعرف توقيت موقعه من القاعدة العالمية
    if (s.gpsLat != null && s.prefs.getString('gps_tz') == null) await _gpsZone(s, s.gpsLat!, s.gpsLng!);
    final p = await Geolocator.checkPermission();
    if (p != LocationPermission.always && p != LocationPermission.whileInUse) return;
    final pos = await _position();
    if (pos == null) throw Exception();
    if (s.gpsLat == null || kmBetween(s.gpsLat!, s.gpsLng!, pos.latitude, pos.longitude) > 10) {
      await _gpsZone(s, pos.latitude, pos.longitude);
      s.setCity('gps', lat: pos.latitude, lng: pos.longitude);
    }
  } catch (_) {}
}

/// اختيار الموقع: تلقائي من الهاتف، أو يدوي: الدولة (كل دول العالم) ثم البحث عن المدينة أو المنطقة،
/// ولكل مدينة توقيتها (أمر المالك ١٨ ديسمبر ٤:٥٤ م)، ثم طريقة الحساب.
class PlacePicker extends StatefulWidget {
  const PlacePicker({super.key});
  @override
  State<PlacePicker> createState() => _PlacePickerState();
}

/// خيار مدينة في القائمة: من القائمة القديمة (بأسمائها العربية المراجَعة) أو من دول العالم.
class _Opt {
  final String key, ar, en, sub;
  final City? c;
  final WorldCity? w;
  final String tzId;
  _Opt(this.key, this.ar, this.en, this.sub, this.tzId, {this.c, this.w});
}

class _PlacePickerState extends State<PlacePicker> {
  final _q = TextEditingController();
  final _focus = FocusNode();
  String _query = '';
  String? _cc; // الدولة المعروضة
  List<_Opt> _opts = const [];
  String? _optsCc;

  @override
  void initState() {
    super.initState();
    Places.load().then((_) {
      if (mounted) setState(() => _optsCc = null);
    });
    // القائمة لا تظهر إلا عند الكتابة أو لمس خانة البحث، فتبقى البطاقة قصيرة
    _focus.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _q.dispose();
    _focus.dispose();
    super.dispose();
  }

  List<_Opt> _options(String cc) {
    if (_optsCc == cc) return _opts;
    final out = <_Opt>[
      for (final c in cities.where((c) => c.country == cc)) _Opt(c.id, c.ar, c.en, '', countryTz[cc] ?? '', c: c),
      for (final w in Places.citiesOf(cc)) _Opt('w:${w.id}', w.ar, w.en, w.region, w.tzId, w: w),
    ];
    _optsCc = cc;
    return _opts = out;
  }

  void _pick(AppState s, _Opt o) {
    if (o.c != null) {
      s.setCity(o.c!.id);
    } else {
      final w = o.w!;
      s.setWorldPlace(id: w.id, ar: w.ar, en: w.en, lat: w.lat, lng: w.lng, cc: w.cc, tz: w.tzId);
    }
    _q.clear();
    setState(() => _query = '');
    FocusScope.of(context).unfocus();
  }

  void _pickCountry(AppState s, String cc) {
    setState(() {
      _cc = cc;
      _q.clear();
      _query = '';
    });
    final o = _options(cc);
    if (o.isNotEmpty) _pick(s, o.first);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final ar = s.ar;
    final p = currentPlace(s);
    final gps = s.city == 'gps' && s.gpsLat != null;
    final cc = _cc ?? currentCountryId(s);
    final clist = Places.countryList(ar);
    final opts = _options(cc);
    final nq = normalizePlace(_query);
    final shown = <_Opt>[];
    final open = nq.isNotEmpty || _focus.hasFocus;
    for (final o in open ? opts : const <_Opt>[]) {
      if (nq.isEmpty || normalizePlace(o.ar).contains(nq) || normalizePlace(o.en).contains(nq) || normalizePlace(o.sub).contains(nq)) {
        shown.add(o);
        if (shown.length >= (nq.isEmpty ? 8 : 40)) break;
      }
    }
    final now = DateTime.now();
    String gmt(String tzId) {
      final h = tzOffsetHours(tzId, now);
      return h == null ? '' : gmtLabel(h, ar);
    }

    final hint = Theme.of(context).hintColor;
    return LabeledCard(
      icon: Icons.place_rounded,
      accent: SectionColors.apply,
      label: ar ? 'الموقع: ${p.name}' : 'Location: ${p.name}',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        FilledButton.icon(
          onPressed: () => useMyLocation(context),
          icon: const Icon(Icons.my_location_rounded),
          label: Text(gps ? (ar ? 'تحديث موقعي تلقائياً' : 'Update my location') : (ar ? 'تحديد موقعي تلقائياً (GPS)' : 'Use my location (GPS)')),
        ),
        const SizedBox(height: 6),
        Text(ar ? 'أو اختر يدوياً:' : 'Or choose manually:', style: TextStyle(color: hint)),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: clist.any((c) => c.id == cc) ? cc : null,
          isExpanded: true,
          menuMaxHeight: 420,
          decoration: InputDecoration(labelText: ar ? 'الدولة' : 'Country', border: const OutlineInputBorder()),
          items: [for (final c in clist) DropdownMenuItem(value: c.id, child: Text(c.name(ar)))],
          onChanged: (v) {
            if (v != null && v != currentCountryId(s)) _pickCountry(s, v);
          },
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _q,
          focusNode: _focus,
          decoration: InputDecoration(
            labelText: ar ? 'ابحث عن مدينتك أو منطقتك' : 'Search your city or area',
            prefixIcon: const Icon(Icons.search_rounded),
            border: const OutlineInputBorder(),
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _q.clear();
                      setState(() => _query = '');
                    }),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 6),
        if (!Places.ready && opts.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator())),
        if (nq.isNotEmpty && shown.isEmpty)
          Padding(padding: const EdgeInsets.all(8), child: Text(ar ? 'لا توجد نتيجة. جرّب اسماً آخر أو استعمل «تحديد موقعي تلقائياً».' : 'No match in this country.', style: TextStyle(color: hint))),
        if (shown.isNotEmpty)
          Container(
            decoration: BoxDecoration(border: Border.all(color: hint.withValues(alpha: .3)), borderRadius: BorderRadius.circular(8)),
            child: Column(children: [
              for (final o in shown)
                ListTile(
                  dense: true,
                  visualDensity: const VisualDensity(vertical: -2),
                  selected: o.key == s.city,
                  leading: o.key == s.city ? const Icon(Icons.check_rounded) : null,
                  title: Text(ar && o.ar.isNotEmpty ? o.ar : o.en, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: o.sub.isEmpty && !(ar && o.ar.isEmpty) ? null : Text(o.sub.isEmpty ? o.en : o.sub, style: TextStyle(fontSize: 12, color: hint)),
                  trailing: Text(gmt(o.tzId), textDirection: TextDirection.rtl, style: const TextStyle(fontSize: 12.5, color: Color(0xFF1D5F8A))),
                  onTap: () => _pick(s, o),
                ),
            ]),
          ),
        if (nq.isEmpty && opts.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(ar ? 'ابحث بالاسم لترى كل المدن والمناطق (${digits(opts.length, true)} مكاناً).' : 'Search to see all ${opts.length} places in this country.',
                style: TextStyle(color: hint, fontSize: 12.5)),
          ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: const Color(0x22F0C040), borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0x66F0C040))),
          child: Text(
              ar
                  ? 'التوقيت المستخدم: ${gmtLabel(p.tz, true)} (توقيت مدينتك نفسها)، ويتغير تلقائياً مع التوقيت الصيفي في الدول التي تعمل به.'
                  : 'Time zone used: ${gmtLabel(p.tz, false)} (your city\'s own), with daylight saving applied automatically.',
              style: const TextStyle(fontSize: 13.5)),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: p.method,
          isExpanded: true,
          decoration: InputDecoration(labelText: s.t('method'), border: const OutlineInputBorder()),
          items: [for (final e in methods.entries) DropdownMenuItem(value: e.key, child: Text(ar ? e.value.ar : e.value.en))],
          onChanged: (v) {
            if (v != null) s.setMethod(v);
          },
        ),
      ]),
    );
  }
}

class PrayerScreen extends StatelessWidget {
  const PrayerScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = currentPlace(s);
    final now = DateTime.now();
    final ramadan = hijriToday().hMonth == 9;
    final t = prayerTimes(now, p.lat, p.lng, p.tz, p.method, ramadan: ramadan);
    final local = (now.toUtc().hour + now.toUtc().minute / 60 + p.tz + 24) % 24;
    const order = ['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha'];
    final next = order.firstWhere((k) => k != 'sunrise' && t[k]! > local, orElse: () => 'fajr');
    final m = methods[p.method]!;
    return AppPage(title: s.t('q_prayer'), icon: Icons.access_time_filled_rounded, children: [
      LabeledCard(
        label: '${p.name} – ${s.ar ? m.ar : m.en}',
        tone: Tone.green,
        child: Column(children: [
          for (final k in order)
            // أمر الشيخ وحيد (٣١ ديسمبر ١١:٣٦ ص): «تلمس أي صلاة يفتح لك خيارات التنبيه لهذه الصلاة»
            InkWell(
              key: Key('prayerRow_$k'),
              onTap: () => showPrayerAlarms(context, k),
              child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
              decoration: BoxDecoration(
                color: k == next ? const Color(0x221B6B3F) : null,
                border: const Border(bottom: BorderSide(color: Color(0x55C9A04A))),
              ),
              child: Row(children: [
                Expanded(child: Text('${s.t('p_$k')}${k == next ? '  (${s.t('nextP')})' : ''}', style: TextStyle(fontSize: 17, fontWeight: k == next ? FontWeight.w800 : FontWeight.w500))),
                Text(fmtHour(t[k]!, s.ar), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, fontFeatures: [FontFeature.tabularFigures()])),
                const SizedBox(width: 6),
                Icon(Adhan.prayerAlarms(s.prefs, k).isNotEmpty ? Icons.alarm_on_rounded : Icons.alarm_add_rounded, size: 20, color: const Color(0xFF1B6B3F)),
              ]),
            ),
            ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.only(top: 2, bottom: 6),
        child: Text('المس أي صلاة لضبط منبّهاتها بصوت الشيخ وحيد', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: Theme.of(context).hintColor)),
      ),
      // أمر المالك (٢ يناير ٢٠٢٧ ١١:١٣ ص): جدول مواقيت الشهر وإمساكية رمضان
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: FilledButton.icon(
          key: const Key('openMonthTimes'),
          icon: const Icon(Icons.calendar_view_month_rounded),
          label: Text(ramadan ? 'إمساكية رمضان' : 'جدول مواقيت الشهر'),
          onPressed: () => go(context, const MonthTimesScreen()),
        ),
      ),
      const PlacePicker(),
      const SizedBox(height: 4),
      Text(s.t('prayerNote'), style: TextStyle(fontSize: 12.5, color: Theme.of(context).hintColor)),
    ]);
  }
}

/// منبّهات صلاة واحدة (أمر الشيخ وحيد ٣١ ديسمبر): قبلها بساعة أو نصف ساعة أو ربع ساعة، وعندها، وبعدها بمدة يحددها المستخدم،
/// ولكل صلاة رنّتها من رنّات الشيخ، ويمكن إغلاق كل منبّه وحده.
Future<void> showPrayerAlarms(BuildContext context, String k) async {
  final s = AppScope.of(context);
  final p = s.prefs;
  final name = Adhan.prayerName(k);
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => StatefulBuilder(builder: (c, set) {
      final on = Adhan.prayerAlarms(p, k);
      final after = Adhan.alarmAfter(p, k);
      Future<void> toggle(int o, bool v) async {
        final x = Set<int>.from(on);
        v ? x.add(o) : x.remove(o);
        await Adhan.setPrayerAlarms(p, k, x);
        if (o == 0 && k != 'sunrise') await p.setBool('adhan_$k', v);
        set(() {});
        await Adhan.reschedule(p, currentPlace(s));
      }
      Widget sw(int o, String label) => SwitchListTile(
            key: Key('palarm_${k}_$o'),
            contentPadding: EdgeInsets.zero,
            value: o == 0 && k != 'sunrise' ? Adhan.prayerOn(p, k) : on.contains(o),
            title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
            onChanged: (v) => toggle(o, v),
          );
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('منبّهات $name', textAlign: TextAlign.center, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Color(0xFF0E5A32))),
            const SizedBox(height: 6),
            for (final b in Adhan.alarmBefore) sw(-b, 'قبل ${k == 'sunrise' ? 'الشروق' : Adhan.prayerAr[k]!} ${b == 60 ? 'بساعة' : b == 30 ? 'بنصف ساعة' : 'بربع ساعة'}'),
            sw(0, k == 'sunrise' ? 'عند الشروق' : 'عند أذان ${Adhan.prayerAr[k]!} (الأذان)'),
            Row(children: [
              Expanded(child: sw(after, 'بعد ${k == 'sunrise' ? 'الشروق' : 'الأذان'} بمدة تختارها')),
            ]),
            Row(children: [
              const Text('المدة بعد الأذان: ', style: TextStyle(fontWeight: FontWeight.w700)),
              DropdownButton<int>(
                key: Key('palarm_${k}_after'),
                value: after,
                items: [for (final m in Adhan.alarmAfterChoices) DropdownMenuItem(value: m, child: Text('${digits(m, true)} دقيقة'))],
                onChanged: (m) async {
                  if (m == null) return;
                  final x = Set<int>.from(on);
                  final had = x.remove(after);
                  if (had) x.add(m);
                  await p.setInt('palarm_${k}_after', m);
                  await Adhan.setPrayerAlarms(p, k, x);
                  set(() {});
                  await Adhan.reschedule(p, currentPlace(s));
                },
              ),
            ]),
            const Divider(),
            const Text('رنّة المنبّه (بصوت الشيخ وحيد):', style: TextStyle(fontWeight: FontWeight.w800)),
            Row(children: [
              Expanded(
                child: DropdownButton<String>(
                  key: Key('palarm_${k}_ring'),
                  isExpanded: true,
                  value: Adhan.prayerAlarmRingId(p, k),
                  items: [for (final m in Adhan.ringsFor(k)) DropdownMenuItem(value: m.id, child: Text(m.ar))],
                  onChanged: (v) async {
                    if (v == null) return;
                    await p.setString('palarm_${k}_ring', v);
                    set(() {});
                    await Adhan.reschedule(p, currentPlace(s));
                  },
                ),
              ),
              IconButton(
                tooltip: 'استمع للرنّة',
                icon: const Icon(Icons.play_circle_fill_rounded, color: Color(0xFF0E5A32), size: 32),
                onPressed: () => Adhan.testWake(p, 'fajr', Adhan.prayerAlarmRing(p, k)),
              ),
            ]),
            const SizedBox(height: 4),
            Text('تعمل المنبّهات ولو أُغلق التطبيق، ويوقفها المستخدم من الإشعار أو بقلب الهاتف.', style: TextStyle(fontSize: 12.5, color: Theme.of(c).hintColor)),
          ]),
        ),
      );
    }),
  );
}

// ========== القبلة ==========
class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});
  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

/// بوصلة القبلة الحية: تقرأ حسّاسَي المغناطيس والتسارع، فيدور القرص مع الهاتف،
/// ويشير السهم الأخضر إلى الكعبة، وتظهر علامة خضراء ويهتزّ الهاتف عند مواجهة القبلة.
class _QiblaScreenState extends State<QiblaScreen> {
  StreamSubscription<AccelerometerEvent>? _acc;
  StreamSubscription<MagnetometerEvent>? _mag;
  List<double>? _a, _m;
  double? _heading;
  bool _noSensor = false, _facing = false, _locating = false;
  Timer? _watch;

  @override
  void initState() {
    super.initState();
    try {
      _acc = accelerometerEventStream(samplingPeriod: SensorInterval.uiInterval).listen((e) {
        _a = [e.x, e.y, e.z];
      }, onError: (_) => _fail());
      _mag = magnetometerEventStream(samplingPeriod: SensorInterval.uiInterval).listen((e) {
        _m = [e.x, e.y, e.z];
        _update();
      }, onError: (_) => _fail());
    } catch (_) {
      _noSensor = true;
    }
    _watch = Timer(const Duration(seconds: 4), () {
      if (mounted && _heading == null) setState(() => _noSensor = true);
    });
  }

  void _fail() {
    if (mounted) setState(() => _noSensor = true);
  }

  void _update() {
    final a = _a, m = _m;
    if (a == null || m == null || !mounted) return;
    final h = headingFrom(a[0], a[1], a[2], m[0], m[1], m[2]);
    if (h == null) return;
    final s = AppScope.of(context);
    final p = currentPlace(s);
    final q = qiblaDegrees(p.lat, p.lng);
    final next = smooth(_heading, h);
    final facing = turnBy(next, q).abs() <= 4;
    if (facing && !_facing) HapticFeedback.mediumImpact();
    setState(() {
      _heading = next;
      _facing = facing;
      _noSensor = false;
    });
  }

  @override
  void dispose() {
    _acc?.cancel();
    _mag?.cancel();
    _watch?.cancel();
    super.dispose();
  }

  Future<void> _locate() async {
    setState(() => _locating = true);
    await useMyLocation(context);
    if (mounted) setState(() => _locating = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = currentPlace(s);
    final q = qiblaDegrees(p.lat, p.lng);
    final h = _heading;
    final live = h != null;
    final turn = live ? turnBy(h, q) : 0.0;
    final hint = Theme.of(context).hintColor;
    String status;
    if (!live) {
      status = _noSensor
          ? (s.ar ? 'لا توجد بوصلة (حسّاس مغناطيسي) في هذا الهاتف: وجّه أعلى الهاتف نحو الشمال ثم اتجه حيث يشير السهم الأخضر.' : 'No compass sensor: point the top of the phone north, then face the green arrow.')
          : (s.ar ? 'جارٍ تشغيل البوصلة…' : 'Starting the compass…');
    } else if (_facing) {
      status = s.ar ? 'أنت متّجه إلى القبلة ✓' : 'You are facing the Qibla ✓';
    } else {
      final d = digits(turn.abs().round(), s.ar);
      status = turn > 0 ? (s.ar ? 'استدر يميناً $d°' : 'Turn right $d°') : (s.ar ? 'استدر يساراً $d°' : 'Turn left $d°');
    }
    return AppPage(title: s.t('q_qibla'), icon: Icons.explore_rounded, subtitle: '${p.name} – ${s.t('qiblaIs')} ${digits(q.round(), s.ar)}° ${s.t('fromN')}', children: [
      Center(
        child: SizedBox(
          width: 300,
          height: 300,
          child: CustomPaint(painter: _DialPainter(q, s.ar ? 'ش' : 'N', Theme.of(context).colorScheme.surface, heading: h ?? 0, facing: _facing)),
        ),
      ),
      const SizedBox(height: 12),
      Card(
        color: _facing ? const Color(0xFF1B7A3E) : null,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Text(status,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: live ? 20 : 15, fontWeight: FontWeight.w800, color: _facing ? Colors.white : (live ? const Color(Brand.green) : null))),
        ),
      ),
      if (live)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(s.ar ? 'اتجاه الهاتف الآن: ${digits(h.round(), true)}° · ضع الهاتف مستوياً بعيداً عن المعادن، وإن اضطربت الإبرة فحرّك الهاتف في الهواء على شكل الرقم ٨.' : 'Phone heading: ${h.round()}° · hold it flat, away from metal; if the needle wanders, move the phone in a figure 8.',
              textAlign: TextAlign.center, style: TextStyle(color: hint, fontSize: 12.5)),
        ),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
        FilledButton.icon(
          onPressed: _locating ? null : _locate,
          icon: _locating ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.my_location),
          label: Text(s.ar ? 'استخدم موقعي الحالي' : 'Use my location'),
        ),
        OutlinedButton(onPressed: () => go(context, const PrayerScreen()), child: Text('${s.t('city')}: ${p.name}')),
      ]),
    ]);
  }
}

class _DialPainter extends CustomPainter {
  final double angle, heading;
  final String north;
  final Color face;
  final bool facing;
  _DialPainter(this.angle, this.north, this.face, {this.heading = 0, this.facing = false});
  @override
  void paint(Canvas c, Size size) {
    final o = size.center(Offset.zero), r = size.width / 2 - 14;
    // علامة أعلى الهاتف (ثابتة)
    c.drawPath(Path()..moveTo(o.dx, 0)..lineTo(o.dx - 9, 12)..lineTo(o.dx + 9, 12)..close(), Paint()..color = facing ? const Color(0xFF1B7A3E) : const Color(Brand.maroon));
    c.save();
    c.translate(o.dx, o.dy);
    // القرص يدور عكس اتجاه الهاتف فيبقى «ش» نحو الشمال الحقيقي
    c.rotate(-heading * pi / 180);
    c.drawCircle(Offset.zero, r, Paint()..color = face);
    c.drawCircle(Offset.zero, r, Paint()
      ..color = facing ? const Color(0xFF1B7A3E) : const Color(Brand.gold)
      ..style = PaintingStyle.stroke
      ..strokeWidth = facing ? 6 : 3);
    for (var i = 0; i < 72; i++) {
      final a = i * 5 * pi / 180, big = i % 18 == 0, mid = i % 9 == 0;
      final p1 = Offset(sin(a), -cos(a)) * (r - (big ? 18 : (mid ? 14 : 9))), p2 = Offset(sin(a), -cos(a)) * (r - 4);
      c.drawLine(p1, p2, Paint()
        ..color = big ? const Color(Brand.maroon) : const Color(0xFFB89A6A)
        ..strokeWidth = big ? 3 : (mid ? 2 : 1));
    }
    final tp = TextPainter(text: TextSpan(text: north, style: const TextStyle(color: Color(Brand.maroon), fontSize: 20, fontWeight: FontWeight.w900)), textDirection: TextDirection.ltr)..layout();
    tp.paint(c, Offset(-tp.width / 2, -r + 22));
    // سهم القبلة
    c.rotate(angle * pi / 180);
    final tip = -r + 72;
    c.drawPath(Path()..moveTo(0, tip)..lineTo(11, 0)..lineTo(-11, 0)..close(), Paint()..color = const Color(Brand.green));
    c.drawPath(Path()..moveTo(0, r - 30)..lineTo(11, 0)..lineTo(-11, 0)..close(), Paint()..color = const Color(0xFFD8C9A8));
    final kaaba = Rect.fromCenter(center: Offset(0, tip - 14), width: 22, height: 22);
    c.drawRect(kaaba, Paint()..color = const Color(0xFF1D1D1D));
    c.drawRect(Rect.fromLTWH(kaaba.left, kaaba.top + 6, kaaba.width, 3), Paint()..color = const Color(Brand.gold));
    c.drawRect(kaaba, Paint()
      ..color = const Color(Brand.gold)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);
    c.restore();
    c.drawCircle(o, 7, Paint()..color = const Color(Brand.gold));
  }

  @override
  bool shouldRepaint(_DialPainter old) => old.angle != angle || old.heading != heading || old.facing != facing || old.north != north || old.face != face;
}

// ========== دروس ومسارات ==========
class LearningPath {
  final String id, ar, en, dar, den;
  final List<(String, String, String)> steps; // (المرجع، العنوان بالعربية، بالإنجليزية)
  const LearningPath(this.id, this.ar, this.en, this.dar, this.den, this.steps);
}

const learningPaths = [
  LearningPath('intent', 'مسار النية والعمل', 'Intention and action', 'صحّح نيتك ثم ابدأ عملك', 'Correct your intention, then begin', [
    ('hadith:b1', 'إنما الأعمال بالنيات', 'Actions are by intentions'),
    ('ayah:1:5', 'إياك نعبد وإياك نستعين', 'You alone we worship'),
    ('ayah:103:1', 'سورة العصر: طريق النجاة', 'Surat al-Asr: the way to success'),
  ]),
  LearningPath('fatiha', 'مسار الفاتحة عملياً', 'Living al-Fatihah', 'آيات الفاتحة كما تُعاش في يومك', 'The verses of al-Fatihah in your day', [
    ('ayah:1:2', 'الحمد لله رب العالمين', 'All praise is for Allah'),
    ('ayah:1:5', 'إياك نعبد وإياك نستعين', 'You alone we worship'),
    ('ayah:1:6', 'اهدنا الصراط المستقيم', 'Guide us to the straight path'),
  ]),
];

List<(String, String, String)> _available(AppState s, LearningPath p) => p.steps.where((x) => x.$1 == 'zakat' || canOpen(s.repo, x.$1)).toList();

void _openStep(BuildContext context, String ref) => ref == 'zakat' ? go(context, const ZakatScreen()) : openRef(context, ref);

class PathsScreen extends StatelessWidget {
  const PathsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return AppPage(title: s.t('paths'), subtitle: s.t('pathsD'), icon: Icons.school_rounded, children: [
      for (final p in learningPaths)
        Builder(builder: (context) {
          final st = _available(s, p);
          final n = st.where((x) => s.done.contains('${p.id}|${x.$1}')).length;
          return Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => go(context, PathScreen(path: p)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${digits(st.length, s.ar)} ${s.t('lessons')}', style: const TextStyle(color: Color(Brand.goldText), fontWeight: FontWeight.w800, fontSize: 13)),
                  Text(s.ar ? p.ar : p.en, style: display(s.ar, size: 19)),
                  Text(s.ar ? p.dar : p.den, style: TextStyle(color: Theme.of(context).hintColor)),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(value: st.isEmpty ? 0 : n / st.length, minHeight: 8, borderRadius: BorderRadius.circular(4), color: const Color(Brand.green2)),
                  const SizedBox(height: 4),
                  Text('${digits(n, s.ar)} / ${digits(st.length, s.ar)}', style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
                ]),
              ),
            ),
          );
        }),
    ]);
  }
}

class PathScreen extends StatelessWidget {
  final LearningPath path;
  const PathScreen({super.key, required this.path});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final st = _available(s, path);
    return AppPage(title: s.ar ? path.ar : path.en, subtitle: s.ar ? path.dar : path.den, children: [
      for (var i = 0; i < st.length; i++)
        Builder(builder: (context) {
          final key = '${path.id}|${st[i].$1}';
          final on = s.done.contains(key);
          return Card(
            child: ListTile(
              leading: IconButton.filled(
                tooltip: s.t('markDone'),
                style: IconButton.styleFrom(backgroundColor: on ? const Color(Brand.green2) : const Color(Brand.softGold)),
                onPressed: () => s.toggleDone(key),
                icon: on ? const Icon(Icons.check, color: Colors.white) : Text(digits(i + 1, s.ar), style: const TextStyle(fontWeight: FontWeight.w800, color: Color(Brand.brown))),
              ),
              title: Text(s.ar ? st[i].$2 : st[i].$3, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(s.t('openLesson')),
              onTap: () => _openStep(context, st[i].$1),
            ),
          );
        }),
    ]);
  }
}
