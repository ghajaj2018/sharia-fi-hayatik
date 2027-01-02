import 'package:flutter/material.dart';
import '../logic/updater.dart' show appRelease;
import '../state.dart';
import '../util/arabic.dart';
import '../widgets.dart';
import 'adhan_adhkar.dart';
import 'ask.dart';
import 'book_index.dart';
import 'interactive_book.dart';
import 'bookmarks.dart';
import 'downloads.dart';
import 'extra_texts.dart';
import 'learn.dart';
import 'memorize.dart';
import 'mushaf.dart';
import 'quran.dart';
import 'quran_menu.dart';
import 'search.dart';
import 'settings.dart';
import 'six_books.dart';
import 'smart_search.dart';
import 'sunnah.dart';
import 'tafsir_search.dart';
import 'tasbih.dart';
import 'tools.dart';
import 'month_times.dart';
import 'zakat.dart';
import 'bukhari_sharh.dart';
import 'turath_search.dart';

/// القائمة العامة للتطبيق (أمر المالك ١٠ ديسمبر ١١:٥٢ ص و١١:٥٨ ص، ووافق على الصورة ١٢:٠١ م):
/// زر ☰ في الركن الأيسر من الواجهة الأمامية تحت الجرس، تُفتح منه قائمة من اليسار فيها الأقسام الأساسية،
/// والضغط على القسم يُظهر ما فيه (يتفرّع). لا يتغيّر شيء آخر في النصف العلوي من الواجهة.
void openGeneralMenu(BuildContext context) {
  showGeneralDialog(
    context: context,
    useRootNavigator: true,
    barrierDismissible: true,
    barrierLabel: 'إغلاق القائمة',
    barrierColor: const Color(0x88000000),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (dc, _, __) => Align(
      alignment: Alignment.centerLeft,
      child: GeneralMenu(host: context, close: () => Navigator.of(dc).pop()),
    ),
    transitionBuilder: (_, a, __, child) => SlideTransition(
      position: Tween(begin: const Offset(-1, 0), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
      child: child,
    ),
  );
}

class _Leaf {
  final IconData icon;
  final int color;
  final String title;
  final Future<void> Function(BuildContext host) open;
  const _Leaf(this.icon, this.color, this.title, this.open);
}

class _Branch {
  final IconData icon;
  final int color;
  final String title;
  final List<_Leaf> leaves; // فارغة: القسم يُفتح مباشرة
  final Future<void> Function(BuildContext host)? open;
  const _Branch(this.icon, this.color, this.title, this.leaves, {this.open});
}

Future<void> _go(BuildContext host, Widget page) async {
  go(host, page);
}
Future<void> _root(BuildContext host, Widget page) => Navigator.of(host, rootNavigator: true).push(MaterialPageRoute(builder: (_) => page));

/// يفتح صفحة تختار صفحة مصحف (الأجزاء، الأحزاب) ثم يفتح المصحف عليها.
Future<void> _pickPage(BuildContext host, Widget picker) async {
  final p = await Navigator.of(host).push<int>(MaterialPageRoute(builder: (_) => picker));
  if (p != null && host.mounted) await _root(host, MushafScreen(page: p));
}

List<_Branch> _branches(AppState s) => [
      _Branch(Icons.menu_book_rounded, 0xFF0E7A45, 'القرآن الكريم', [
        _Leaf(Icons.auto_stories_rounded, 0xFF123E73, 'المصحف', (h) => _root(h, MushafScreen(page: s.lastPage))),
        _Leaf(Icons.format_list_bulleted_rounded, 0xFF0E5A32, 'فهرس السور', (h) => _go(h, const SurahListScreen())),
        _Leaf(Icons.grid_view_rounded, 0xFF2E7D32, 'الأجزاء', (h) => _pickPage(h, const JuzScreen())),
        _Leaf(Icons.view_comfy_alt_rounded, 0xFF00695C, 'أحزاب القرآن', (h) => _pickPage(h, const HizbScreen())),
        _Leaf(Icons.bookmark_rounded, 0xFFB8860B, 'العلامة المرجعية', (h) => _go(h, const BookmarksScreen())),
        _Leaf(Icons.star_rounded, 0xFFE0A100, 'المفضلة', (h) => _go(h, const QuranFavoritesScreen())),
        _Leaf(Icons.repeat_rounded, 0xFF6A1B9A, 'التحفيظ', (h) => _go(h, const MemorizeScreen())),
        _Leaf(Icons.headphones_rounded, 0xFF1565C0, 'القراء والتلاوات الصوتية', (h) => _go(h, const DownloadsScreen())),
        _Leaf(Icons.task_alt_rounded, 0xFF8A4B0F, 'الختمة', (h) => _go(h, const KhatmaScreen())),
        _Leaf(Icons.translate_rounded, 0xFF00838F, 'المعاني', (h) => _go(h, const MeaningsScreen())),
        _Leaf(Icons.menu_book_rounded, 0xFF0E5A32, 'التفاسير', (h) => _go(h, const TafsirsScreen())),
        _Leaf(Icons.manage_search_rounded, 0xFFC9A227, 'البحث في كل التفاسير', (h) => _go(h, const TafsirSearchScreen(query: ''))),
      ]),
      _Branch(Icons.auto_stories_rounded, 0xFF8A5A14, 'الأحاديث النبوية', [
        _Leaf(Icons.menu_book_rounded, 0xFF7A1C24, 'موسوعة الشرح الإيماني لصحيح البخاري', (h) => _go(h, const BukhariHomeScreen())),
        _Leaf(Icons.auto_stories_rounded, 0xFF8A5A14, 'الأحاديث: شرح – تطبيق', (h) => _go(h, const BooksScreen())),
        _Leaf(Icons.library_books_rounded, 0xFF6D4C41, 'الكتب الستة', (h) => _go(h, const SixBooksScreen())),
      ]),
      _Branch(Icons.local_florist_rounded, 0xFF6A3FA0, 'صحيح الآداب الإسلامية', [
        _Leaf(Icons.touch_app_rounded, 0xFF6A3FA0, 'النسخة التفاعلية المشكّلة', (h) => _go(h, adabInteractive)),
        _Leaf(Icons.list_alt_rounded, 0xFF6A3FA0, 'فهرس الكتاب', (h) => _go(h, const BookIndexScreen(id: '27'))),
      ]),
      // طلب الشيخ وحيد (١ يناير ٢٠٢٧): النسخة التفاعلية بأدلتها مكان الكتاب العادي
      _Branch(Icons.balance_rounded, 0xFF1565C0, 'بداية المتفقه', const [], open: (h) => _go(h, bidayaInteractive)),
      _Branch(Icons.psychology_alt_rounded, 0xFFC9A227, 'البحث الذكي', const [], open: (h) => _go(h, const SmartSearchScreen())),
      _Branch(Icons.local_library_rounded, 0xFF1E7F4F, 'بحث في كتب التراث', const [], open: (h) => _go(h, const TurathSearchScreen())),
      _Branch(Icons.access_time_filled_rounded, 0xFF00897B, 'الصلاة', [
        _Leaf(Icons.campaign_rounded, 0xFF00897B, 'الأذان', (h) => _go(h, const AdhanScreen())),
        _Leaf(Icons.access_time_filled_rounded, 0xFF2E7D32, 'مواقيت الصلاة', (h) => _go(h, const PrayerScreen())),
        _Leaf(Icons.calendar_view_month_rounded, 0xFF2E7D32, 'مواقيت الشهر وإمساكية رمضان', (h) => _go(h, const MonthTimesScreen())),
        _Leaf(Icons.explore_rounded, 0xFFD84315, 'القبلة', (h) => _go(h, const QiblaScreen())),
        _Leaf(Icons.location_on_rounded, 0xFF1565A8, 'المساجد القريبة', (h) => _go(h, const MosquesScreen())),
        _Leaf(Icons.calendar_month_rounded, 0xFF5D4037, 'التقويم الهجري', (h) => _go(h, const HijriScreen())),
      ]),
      _Branch(Icons.wb_twilight_rounded, 0xFFEF6C00, 'الذكر والدعاء', [
        _Leaf(Icons.wb_twilight_rounded, 0xFFEF6C00, 'الأذكار والأدعية', (h) => _go(h, const AdhkarScreen())),
        _Leaf(Icons.radio_button_checked_rounded, 0xFF00838F, 'المسبحة الإلكترونية', (h) => _go(h, const TasbihScreen())),
      ]),
      _Branch(Icons.school_rounded, 0xFF0E7A45, 'تعلّم', [
        _Leaf(Icons.school_rounded, 0xFF0E7A45, 'تعلّم (الوضوء والصلاة)', (h) => _go(h, const LearnHubScreen(hub: 'learn'))),
        _Leaf(Icons.mosque_rounded, 0xFF8A4B0F, 'الحج والعمرة', (h) => _go(h, const LearnHubScreen(hub: 'hajj'))),
        _Leaf(Icons.route_rounded, 0xFF283593, 'دروس ومسارات', (h) => _go(h, const PathsScreen())),
        _Leaf(Icons.edit_note_rounded, 0xFF283593, 'اكتب سؤالك', (h) => _go(h, const AskScreen())),
      ]),
      _Branch(Icons.local_library_rounded, 0xFF4E342E, 'مكتبتي', [
        _Leaf(Icons.local_library_rounded, 0xFF4E342E, 'المكتبة وكتب الشيخ وحيد', (h) => _go(h, const LibraryScreen())),
        _Leaf(Icons.favorite_rounded, 0xFFB3261E, 'المفضلة', (h) => _go(h, const FavoritesScreen())),
        _Leaf(Icons.bookmark_rounded, 0xFF6D4C41, 'تابع لاحقاً', (h) => _go(h, const LaterScreen())),
        _Leaf(Icons.download_for_offline_rounded, 0xFF37474F, 'التحميل دون إنترنت', (h) => _go(h, const DownloadsScreen())),
        _Leaf(Icons.percent_rounded, 0xFFAD1457, 'حاسبة الزكاة', (h) => _go(h, const ZakatScreen())),
      ]),
      _Branch(Icons.settings_rounded, 0xFF546E7A, 'الإعدادات', [
        _Leaf(Icons.settings_rounded, 0xFF546E7A, 'إعدادات التطبيق، واتصل بنا، والتحديث', (h) => _root(h, const SettingsScreen())),
        _Leaf(Icons.campaign_rounded, 0xFF00897B, 'الأذان والتنبيهات والصامت', (h) => _go(h, const AdhanScreen())),
        _Leaf(Icons.notifications_rounded, 0xFF1565A8, 'التنبيهات', (h) => _go(h, const NotifScreen())),
      ]),
    ];

class GeneralMenu extends StatefulWidget {
  final BuildContext host; // سياق الصفحة التي فُتحت منها القائمة (للتنقّل بعد الإغلاق)
  final VoidCallback close;
  const GeneralMenu({super.key, required this.host, required this.close});
  @override
  State<GeneralMenu> createState() => _GeneralMenuState();
}

class _GeneralMenuState extends State<GeneralMenu> {
  int? _open; // القسم المتفرّع الآن (واحد في كل مرة)

  void _run(Future<void> Function(BuildContext) f) {
    widget.close();
    f(widget.host);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final br = _branches(s);
    final w = MediaQuery.sizeOf(context).width;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Material(
        color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF16201B) : const Color(0xFFF4F7F3),
        elevation: 12,
        child: SizedBox(
          width: w * .8 > 360 ? 360 : w * .8,
          height: double.infinity,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Container(
              padding: EdgeInsets.fromLTRB(14, MediaQuery.paddingOf(context).top + 12, 14, 10),
              decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF0B4A2A), Color(0xFF1D6B43)])),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('تطبيق الشريعة في حياتك', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                    Text('القائمة العامة — اضغط القسم ليظهر ما فيه${appRelease > 0 ? ' · الإصدار ${digits(appRelease, true)}' : ''}',
                        style: const TextStyle(color: Color(0xFFD8ECD9), fontSize: 12)),
                  ]),
                ),
                IconButton(tooltip: 'إغلاق', onPressed: widget.close, icon: const Icon(Icons.close_rounded, color: Colors.white)),
              ]),
            ),
            Expanded(
              child: ListView(padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 8), children: [
                for (var i = 0; i < br.length; i++) ...[
                  ListTile(
                    dense: true,
                    visualDensity: const VisualDensity(vertical: -2),
                    tileColor: _open == i ? const Color(0x1A0E7A45) : null,
                    leading: CircleAvatar(radius: 16, backgroundColor: Color(br[i].color), child: Icon(br[i].icon, color: Colors.white, size: 18)),
                    title: Text(br[i].title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                    trailing: br[i].leaves.isEmpty
                        ? const Icon(Icons.chevron_right_rounded)
                        : Icon(_open == i ? Icons.expand_less_rounded : Icons.expand_more_rounded),
                    onTap: () => br[i].leaves.isEmpty ? _run(br[i].open!) : setState(() => _open = _open == i ? null : i),
                  ),
                  if (_open == i)
                    Container(
                      margin: const EdgeInsetsDirectional.only(start: 26, bottom: 4),
                      decoration: const BoxDecoration(border: BorderDirectional(start: BorderSide(color: Color(0xFF0E7A45), width: 3))),
                      child: Column(children: [
                        for (final l in br[i].leaves)
                          ListTile(
                            dense: true,
                            visualDensity: const VisualDensity(vertical: -4),
                            leading: CircleAvatar(radius: 12, backgroundColor: Color(l.color), child: Icon(l.icon, color: Colors.white, size: 14)),
                            title: Text(l.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                            onTap: () => _run(l.open),
                          ),
                      ]),
                    ),
                  const Divider(height: 1),
                ],
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// زر ☰ الصغير بشكل الجرس والبحث المرسومين في الصورة العلوية.
class GeneralMenuButton extends StatelessWidget {
  final double size;
  const GeneralMenuButton({super.key, required this.size});
  @override
  Widget build(BuildContext context) => Tooltip(
        message: 'القائمة العامة',
        child: Semantics(
          button: true,
          label: 'القائمة العامة',
          excludeSemantics: true,
          child: Material(
            color: const Color(0xFF123B26),
            shape: const CircleBorder(side: BorderSide(color: Color(0xFFC9A227), width: 1.6)),
            elevation: 3,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => openGeneralMenu(context),
              child: SizedBox(width: size, height: size, child: Icon(Icons.menu_rounded, color: Colors.white, size: size * .62)),
            ),
          ),
        ),
      );
}
