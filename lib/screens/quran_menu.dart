import 'package:flutter/material.dart';
import '../logic/mushaf.dart';
import '../logic/mushaf_tint.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../widgets.dart';
import 'bookmarks.dart';
import 'downloads.dart';
import 'extra_texts.dart';
import 'memorize.dart';
import 'mushaf.dart';
import 'mushaf_pdf_dialog.dart';

/// قائمة «القرآن الكريم» داخل المصحف (أمر المالك ٩ ديسمبر ١٠:٤٧ ص، بترتيبه نفسه):
/// القرآن، فهرس السور، الأجزاء، العلامة المرجعية، التحفيظ، القراء والتلاوات، الختمة، القراءة الليلية،
/// إخفاء الآيات وعودتها، عدم إطفاء الشاشة، المعاني، اتجاه المصحف، لون المصحف، التفاسير.
class QuranMenu extends StatelessWidget {
  final int page;
  final String? surahName; // اسم سورة الصفحة المفتوحة، يظهر مع رقمها
  final void Function(int page) goPage;
  final VoidCallback surahIndex, tafsir;
  final VoidCallback? meanings;
  const QuranMenu({super.key, required this.page, this.surahName, required this.goPage, required this.surahIndex, required this.tafsir, this.meanings});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final ar = s.ar;
    void close() => Navigator.pop(context);
    // بنود مضغوطة (أمر المالك ١٠ ديسمبر ٦:٣٨ ص): فراغ أقل حتى تظهر القائمة كلها على شاشة الهاتف، ومنها «لون المصحف» و«التفاسير»
    Widget item(IconData icon, Color c, String title, {String? sub, Widget? trailing, VoidCallback? onTap}) => ListTile(
          dense: true,
          visualDensity: const VisualDensity(vertical: -4),
          minVerticalPadding: 2,
          contentPadding: const EdgeInsetsDirectional.only(start: 14, end: 10),
          horizontalTitleGap: 12,
          leading: CircleAvatar(radius: 15, backgroundColor: c, child: Icon(icon, color: Colors.white, size: 17)),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, height: 1.2)),
          subtitle: sub == null ? null : Text(sub, style: const TextStyle(fontSize: 12.5, height: 1.2)),
          trailing: trailing,
          onTap: onTap,
        );
    final orient = [ar ? 'تلقائي' : 'Auto', ar ? 'عمودي' : 'Portrait', ar ? 'أفقي' : 'Landscape'];
    final k = s.khatmaPages.length;
    return Drawer(
      child: Directionality(
        textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
        child: Column(children: [
          Container(
            width: double.infinity,
            color: MushafColors.blueDeep,
            padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 8, 16, 8),
            child: Text(ar ? 'القرآن الكريم' : 'The Holy Quran', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
          ),
          Expanded(
            child: ListView(padding: EdgeInsets.only(top: 2, bottom: MediaQuery.paddingOf(context).bottom + 8), children: [
              item(Icons.auto_stories_rounded, MushafColors.blueDeep, ar ? 'القرآن (المصحف)' : 'Quran',
                  // الرقم هو الصفحة المفتوحة الآن في مصحف المدينة (٦٠٤ صفحات)، ومعه اسم سورتها حتى يكون واضحاً
                  sub: ar
                      ? 'أنت في صفحة ${digits(page, true)}${surahName == null ? '' : ' – سورة $surahName'}'
                      : 'You are on page $page${surahName == null ? '' : ' – $surahName'}',
                  onTap: close),
              item(Icons.format_list_bulleted_rounded, const Color(0xFF0E5A32), ar ? 'فهرس السور' : 'Surah index', onTap: () {
                close();
                surahIndex();
              }),
              item(Icons.grid_view_rounded, const Color(0xFF2E7D32), ar ? 'الأجزاء' : 'Juz', onTap: () async {
                close();
                final p = await Navigator.of(context).push<int>(MaterialPageRoute(builder: (_) => const JuzScreen()));
                if (p != null) goPage(p);
              }),
              // أمر المالك (١٠ ديسمبر ١١:٤٩ ص): «أحزاب القرآن» في قائمة المصحف
              item(Icons.view_comfy_alt_rounded, const Color(0xFF00695C), ar ? 'أحزاب القرآن' : 'Hizbs', sub: ar ? '٦٠ حزباً' : '60 hizbs', onTap: () async {
                close();
                final p = await Navigator.of(context).push<int>(MaterialPageRoute(builder: (_) => const HizbScreen()));
                if (p != null) goPage(p);
              }),
              item(Icons.bookmark_rounded, const Color(0xFFB8860B), ar ? 'العلامة المرجعية' : 'Bookmarks', onTap: () {
                close();
                go(context, const BookmarksScreen());
              }),
              // أمر المالك (١٠ ديسمبر ١١:٤٩ ص): «المفضلة» — الآيات المميَّزة بالنجمة من قائمة الآية في المصحف
              item(Icons.star_rounded, const Color(0xFFE0A100), ar ? 'المفضلة' : 'Favourites',
                  sub: ar ? '${digits(s.favorites.where((f) => f.startsWith('ayah:')).length, true)} آية' : null, onTap: () {
                close();
                go(context, const QuranFavoritesScreen());
              }),
              item(Icons.repeat_rounded, const Color(0xFF6A1B9A), ar ? 'التحفيظ' : 'Memorize', onTap: () {
                close();
                go(context, const MemorizeScreen());
              }),
              item(Icons.headphones_rounded, const Color(0xFF1565C0), ar ? 'القراء والتلاوات الصوتية' : 'Reciters & audio', sub: ar ? 'تحميل أو استماع' : 'Download or listen', onTap: () {
                close();
                go(context, const DownloadsScreen());
              }),
              // «تحميل المصحف (PDF)» (أمر المالك ١٩ ديسمبر ١٢:٢٧ م)
              item(Icons.picture_as_pdf_rounded, const Color(0xFFC62828), ar ? 'تحميل المصحف (PDF)' : 'Download the Mushaf (PDF)',
                  sub: ar ? 'مصحف المدينة كاملاً: ٦٠٤ صفحات كما هي، نحو ٩٢ م.ب' : 'Full Madinah Mushaf, 604 pages (~92 MB)', onTap: () {
                close();
                showDialog<void>(context: context, barrierDismissible: false, builder: (_) => const MushafPdfDialog());
              }),
              item(Icons.task_alt_rounded, const Color(0xFF8A4B0F), ar ? 'الختمة' : 'Khatma',
                  sub: ar ? '${digits((k * 100 / 604).floor(), true)}٪ – ${digits(k, true)} من ٦٠٤ صفحة' : '${(k * 100 / 604).floor()}%', onTap: () async {
                close();
                final p = await Navigator.of(context).push<int>(MaterialPageRoute(builder: (_) => const KhatmaScreen()));
                if (p != null) goPage(p);
              }),
              // أمر المالك (٢٧ ديسمبر ٨:٥٢ م): «تغميق خط المصحف وتفتيحه … وتضعها في قائمة المصحف»
              item(Icons.format_bold_rounded, const Color(0xFF1B1B1B), ar ? 'خط المصحف غامق' : 'Bold script',
                  sub: ar ? (s.mushafBold ? 'الكتابة سوداء أوضح للقراءة' : 'الكتابة كما في صورة المصحف') : null,
                  trailing: Switch(materialTapTargetSize: MaterialTapTargetSize.shrinkWrap, value: s.mushafBold, onChanged: s.setMushafBold), onTap: () => s.setMushafBold(!s.mushafBold)),
              item(Icons.dark_mode_rounded, const Color(0xFF263238), ar ? 'القراءة الليلية' : 'Night reading',
                  trailing: Switch(materialTapTargetSize: MaterialTapTargetSize.shrinkWrap, value: s.mushafNight, onChanged: s.setMushafNight), onTap: () => s.setMushafNight(!s.mushafNight)),
              item(Icons.visibility_off_rounded, const Color(0xFF455A64), ar ? 'إخفاء الآيات وعودتها' : 'Hide ayahs',
                  sub: ar ? 'تظهر سطراً سطراً بلمس الصفحة' : 'Tap to reveal line by line',
                  trailing: Switch(materialTapTargetSize: MaterialTapTargetSize.shrinkWrap, value: s.mushafHide, onChanged: s.setMushafHide), onTap: () => s.setMushafHide(!s.mushafHide)),
              item(Icons.light_mode_rounded, const Color(0xFFF9A825), ar ? 'عدم إطفاء الشاشة' : 'Keep screen on',
                  trailing: Switch(materialTapTargetSize: MaterialTapTargetSize.shrinkWrap, value: s.keepScreenOn, onChanged: s.setKeepScreenOn), onTap: () => s.setKeepScreenOn(!s.keepScreenOn)),
              item(Icons.translate_rounded, const Color(0xFF00838F), ar ? 'المعاني' : 'Meanings', sub: ar ? 'معاني الكلمات وترجمات المعاني' : 'Word meanings & translations', onTap: () {
                close();
                go(context, const MeaningsScreen());
              }),
              item(Icons.screen_rotation_rounded, const Color(0xFF5D4037), ar ? 'اتجاه المصحف' : 'Orientation',
                  sub: orient[s.mushafOrientation.clamp(0, 2)], onTap: () => s.setMushafOrientation((s.mushafOrientation + 1) % 3)),
              item(Icons.palette_outlined, const Color(0xFF46928E), ar ? 'لون المصحف' : 'Mushaf colour',
                  trailing: CircleAvatar(radius: 10, backgroundColor: mushafTints[s.mushafTint.clamp(0, mushafTints.length - 1)].swatch), onTap: () => _colors(context)),
              item(Icons.menu_book_rounded, const Color(0xFF0E5A32), ar ? 'التفاسير' : 'Tafsir', sub: ar ? 'التفسير الإيماني العملي وتفاسير أخرى' : null, onTap: () {
                close();
                go(context, const TafsirsScreen());
              }),
            ]),
          ),
        ]),
      ),
    );
  }

  void _colors(BuildContext context) {
    final s = AppScope.of(context);
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(s.ar ? 'لوّن مصحفك' : 'Mushaf colour', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            const SizedBox(height: 12),
            Wrap(spacing: 12, runSpacing: 12, alignment: WrapAlignment.center, children: [
              for (var i = 0; i < mushafTints.length; i++)
                InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () {
                    s.setMushafTint(i);
                    Navigator.pop(c);
                  },
                  child: Container(
                    width: 48,
                    height: 48,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: s.mushafTint == i ? mushafTints[i].swatch : Colors.transparent, width: 2.5)),
                    child: DecoratedBox(decoration: BoxDecoration(shape: BoxShape.circle, color: mushafTints[i].swatch)),
                  ),
                ),
            ]),
            const SizedBox(height: 8),
            Text(s.ar ? 'الأزرق هو الأصل، ويبقى حتى تختار غيره.' : 'Blue is the default.', style: TextStyle(color: Theme.of(c).hintColor)),
          ]),
        ),
      ),
    );
  }
}

/// الأجزاء الثلاثون: الضغط يفتح أول صفحة في الجزء.
class JuzScreen extends StatelessWidget {
  const JuzScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      body: Directionality(
        textDirection: s.ar ? TextDirection.rtl : TextDirection.ltr,
        child: Column(children: [
          PageHeader(title: s.ar ? 'الأجزاء' : 'Juz', subtitle: s.ar ? 'اضغط الجزء لتفتح أول صفحة فيه' : 'Tap a juz to open it', icon: Icons.grid_view_rounded, topInset: MediaQuery.paddingOf(context).top),
          Expanded(
            child: GridView.count(
              padding: const EdgeInsets.all(12),
              crossAxisCount: 3,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.5,
              children: [
                for (var j = 1; j <= 30; j++)
                  Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => Navigator.pop(context, juzStartPage[j - 1]),
                      child: Center(
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Text(s.ar ? 'الجزء ${digits(j, true)}' : 'Juz $j', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                          Text(s.ar ? 'صفحة ${digits(juzStartPage[j - 1], true)}' : 'Page ${juzStartPage[j - 1]}', style: TextStyle(color: Theme.of(context).hintColor, fontSize: 12.5)),
                        ]),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

/// الختمة: كل صفحة تُفتح في المصحف تُحسب، فإذا اكتملت الصفحات ٦٠٤ تُعدّ ختمة.
class KhatmaScreen extends StatelessWidget {
  const KhatmaScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final ar = s.ar;
    final read = s.khatmaPages;
    final next = [for (var p = 1; p <= 604; p++) p].firstWhere((p) => !read.contains(p), orElse: () => 1);
    final pct = read.length / 604;
    return Scaffold(
      body: Directionality(
        textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
        child: Column(children: [
          PageHeader(title: ar ? 'الختمة' : 'Khatma', subtitle: ar ? 'تُحسب كل صفحة تقرؤها في المصحف' : 'Every page you read counts', icon: Icons.task_alt_rounded, topInset: MediaQuery.paddingOf(context).top),
          Expanded(
            child: ListView(padding: const EdgeInsets.all(16), children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(children: [
                    SizedBox(
                      width: 140,
                      height: 140,
                      child: Stack(alignment: Alignment.center, children: [
                        SizedBox.expand(child: CircularProgressIndicator(value: pct, strokeWidth: 12, backgroundColor: const Color(0x22000000))),
                        Text(ar ? '${digits((pct * 100).floor(), true)}٪' : '${(pct * 100).floor()}%', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
                      ]),
                    ),
                    const SizedBox(height: 12),
                    Text(ar ? 'قرأت ${digits(read.length, true)} صفحة من ٦٠٤' : '${read.length} of 604 pages', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    if (s.khatmaDone > 0) Text(ar ? 'الختمات المكتملة: ${digits(s.khatmaDone, true)}' : 'Completed: ${s.khatmaDone}', style: TextStyle(color: Theme.of(context).hintColor)),
                  ]),
                ),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: () => Navigator.pop(context, next),
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(ar ? 'واصل الختمة من صفحة ${digits(next, true)}' : 'Continue from page $next'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: Text(ar ? 'ختمة جديدة' : 'New khatma'),
                      content: Text(ar ? 'تبدأ العدّ من الصفر. هل تريد المتابعة؟' : 'Start counting from zero?'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(ar ? 'إلغاء' : 'Cancel')),
                        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(ar ? 'ابدأ' : 'Start')),
                      ],
                    ),
                  );
                  if (ok == true) s.resetKhatma();
                },
                icon: const Icon(Icons.restart_alt_rounded),
                label: Text(ar ? 'ابدأ ختمة جديدة' : 'Start a new khatma'),
              ),
              // أمر المالك (١٥ ديسمبر ٦:٢٩ م): «حول البرنامج» أسفل كل صفحة
            ]),
          ),
        ]),
      ),
    );
  }
}

/// الأحزاب الستون: الضغط يفتح أول صفحة في الحزب.
class HizbScreen extends StatelessWidget {
  const HizbScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final ar = s.ar;
    String surahAt(int page) {
      var n = 1;
      for (var i = 0; i < surahStartPage.length; i++) {
        if (surahStartPage[i] <= page) n = i + 1;
      }
      return s.repo.surah(n).name(ar);
    }

    return Scaffold(
      body: Directionality(
        textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
        child: Column(children: [
          PageHeader(title: ar ? 'أحزاب القرآن' : 'Hizbs', subtitle: ar ? 'اضغط الحزب لتفتح أول صفحة فيه' : 'Tap a hizb to open it', icon: Icons.view_comfy_alt_rounded, topInset: MediaQuery.paddingOf(context).top),
          Expanded(
            child: GridView.count(
              padding: EdgeInsets.fromLTRB(12, 12, 12, MediaQuery.paddingOf(context).bottom + 12),
              crossAxisCount: 3,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.15,
              children: [
                for (var h = 1; h <= 60; h++)
                  Card(
                    color: h.isOdd ? const Color(0xFFEEF6EF) : null,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => Navigator.pop(context, hizbStartPage[h - 1]),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Text(ar ? 'الحزب ${digits(h, true)}' : 'Hizb $h', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                          Text(ar ? 'الجزء ${digits((h + 1) ~/ 2, true)}' : 'Juz ${(h + 1) ~/ 2}', style: const TextStyle(fontSize: 12, color: Color(0xFF0E5A32), fontWeight: FontWeight.w700)),
                          Text(surahAt(hizbStartPage[h - 1]), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Theme.of(context).hintColor, fontSize: 12)),
                          Text(ar ? 'صفحة ${digits(hizbStartPage[h - 1], true)}' : 'Page ${hizbStartPage[h - 1]}', style: TextStyle(color: Theme.of(context).hintColor, fontSize: 12)),
                        ]),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

/// المفضلة: الآيات التي ميّزها المستخدم بالنجمة؛ الضغط يفتح المصحف على الآية نفسها مظلَّلة.
class QuranFavoritesScreen extends StatelessWidget {
  const QuranFavoritesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final ar = s.ar;
    final favs = <(int, int)>[
      for (final f in s.favorites)
        if (f.startsWith('ayah:') && f.split(':').length == 3) (int.tryParse(f.split(':')[1]) ?? 0, int.tryParse(f.split(':')[2]) ?? 0)
    ].where((x) => x.$1 > 0 && x.$2 > 0).toList()
      ..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
    return Scaffold(
      body: Directionality(
        textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
        child: Column(children: [
          PageHeader(title: ar ? 'المفضلة' : 'Favourites', subtitle: ar ? 'اضغط الآية لتفتحها في المصحف' : 'Tap an ayah to open it', icon: Icons.star_rounded, topInset: MediaQuery.paddingOf(context).top),
          Expanded(
            child: favs.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        ar ? 'لا توجد آيات في المفضلة بعد.\nاضغط أي آية في المصحف، ثم «المفضلة» ☆.' : 'No favourites yet. Tap an ayah in the mushaf, then the star.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(height: 1.8),
                      ),
                    ),
                  )
                : ListView(padding: EdgeInsets.fromLTRB(12, 12, 12, MediaQuery.paddingOf(context).bottom + 12), children: [
                    for (final (su, a) in favs)
                      Card(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => Navigator.of(context, rootNavigator: true)
                              .push(MaterialPageRoute(builder: (_) => MushafScreen(page: startPageOf(su), focus: (su, a)))),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(14, 10, 8, 12),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                              Row(children: [
                                const Icon(Icons.star_rounded, color: Color(0xFFE0A100), size: 20),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(ar ? '${s.repo.surah(su).nameAr} – آية ${digits(a, true)}' : '${s.repo.surah(su).nameEn} $a',
                                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                                ),
                                IconButton(
                                  tooltip: ar ? 'أزل من المفضلة' : 'Remove',
                                  icon: const Icon(Icons.close_rounded, color: Color(0xFFC62828)),
                                  onPressed: () => s.toggleFav('ayah:$su:$a'),
                                ),
                              ]),
                              if (s.repo.ayahText(su, a) != null)
                                Text(s.repo.ayahText(su, a)!, textDirection: TextDirection.rtl, maxLines: 3, overflow: TextOverflow.ellipsis, style: quranStyle(20, context)),
                            ]),
                          ),
                        ),
                      ),
                    // أمر المالك (١٥ ديسمبر ٦:٢٩ م): «حول البرنامج» أسفل كل صفحة
                  ]),
          ),
        ]),
      ),
    );
  }
}
