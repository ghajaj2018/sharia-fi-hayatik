import 'dart:async';
import '../logic/prayer.dart';
import '../logic/updater.dart';
import 'downloads.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import '../config.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../widgets.dart';
import 'general_menu.dart';
import 'ask.dart';
import 'quran.dart';
import 'search.dart';
import 'sunnah.dart';
import 'tools.dart';
import 'adhan_adhkar.dart';
import 'tasbih.dart';
import 'books.dart';
import 'book_index.dart';
import 'interactive_book.dart';
import 'smart_search.dart';
import '../logic/dawah_card.dart' show cardsEnabled;
import 'dawah_cards.dart';
import 'waheed_channels.dart';
import 'zakat.dart';
import 'learn.dart';
import 'settings.dart';
import 'bukhari_sharh.dart';
import 'turath_search.dart';

/// خط التصميم: نسخ عريض (Amiri) للعناوين بالعربية، وCairo للإنجليزية.
TextStyle display(bool ar, {double size = 18, Color? color, FontWeight weight = FontWeight.w700, double? height}) => ar
    ? GoogleFonts.amiri(fontSize: size, color: color, fontWeight: weight, height: height ?? 1.35)
    : GoogleFonts.cairo(fontSize: size, color: color, fontWeight: FontWeight.w800, height: height ?? 1.3);

/// الرئيسية بتصميم «تطبيق الشريعة في حياتك»: صورة المسجد والإطار، ثم الأقسام الثلاثة،
/// ثم الأدوات الستة، ثم آية اليوم.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) => Updater.check(context, ar: s.ar));
    final r = s.repo;
    final v = verseOfDay(s);
    final w = MediaQuery.sizeOf(context).width;
    return Scaffold(
      // أمر المالك (١٨ ديسمبر ٦:٢٦ م): نُزع السهم العائم فوق «البحث الذكي» نهائياً
      body: SafeArea(
        top: false,
        child: ListView(padding: EdgeInsets.zero, children: [
          _Hero(width: w),
          // الرئيسية بترتيب مثل «إسلام بوك»: بطاقة الصلاة القادمة والتاريخ، ثم شبكة الأقسام بأيقونات ملوّنة، ثم آية اليوم
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 880),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 90),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const _PrayerCard(),
                  const SizedBox(height: 16),
                  _Head(s.ar ? 'الأقسام' : 'Sections'),
                  _Grid(items: [
                    // الأيقونات الرئيسية الأربع بأمر الشيخ وحيد بالي
                    _It(Icons.menu_book_rounded, 0xFF0E7A45, s.ar ? 'القرآن الكريم' : s.t('secQ'), () => go(context, const SurahIndexScreen()), sub: s.ar ? 'تفسير – تطبيق' : null, art: 'assets/art/isl_quran.png'),
                    _It(Icons.auto_stories_rounded, 0xFF8A5A14, s.ar ? 'الأحاديث النبوية' : s.t('secS'), () => go(context, const BooksScreen()), sub: s.ar ? 'شرح – تطبيق' : null, art: 'assets/art/isl_hadith.png'),
                    _It(Icons.local_florist_rounded, 0xFF6A3FA0, s.ar ? 'صحيح الآداب الإسلامية' : 'Islamic etiquette', () => go(context, adabInteractive), sub: s.ar ? 'نسخة تفاعلية' : null, art: 'assets/art/isl_adab.png'),
                    _It(Icons.balance_rounded, 0xFF1565C0, s.ar ? 'بداية المتفقه' : 'Bidayat al-Mutafaqqih', () => go(context, bidayaInteractive), sub: s.ar ? 'نسخة تفاعلية' : null, art: 'assets/art/isl_bidaya.png'),
                  ]),
                  const SizedBox(height: 10),
                  // موسوعة الشرح الإيماني لصحيح البخاري: بطاقة تحت الأقسام الأربعة (وافق المالك ١٣ ديسمبر ١٢:٠٥ ص)
                  const BukhariCard(),
                  const SizedBox(height: 10),
                  // اقتراح الشيخ وحيد (٢١ ديسمبر، واعتمده المالك ١١:١٥ ص): بحث ذكي واحد يعرف الحديث من السؤال،
                  // فأُلغيت بطاقة «البحث عن حديث» المنفصلة
                  // البحث الذكي (أمر الشيخ وحيد، المرحلة الثانية)
                  const _SmartCard(),
                  // بحث في كتب التراث عبر مكتبة «قاف» (أمر الشيخ وحيد ١٤ ديسمبر؛ النموذج الأخضر الأول باختيار المالك)
                  const TurathCard(),
                  // أمر المالك (٢٢ ديسمبر ٨:٣٣ م): «اريد تنزيل بطاقات دعوية في القائمة الرئيسية»
                  if (cardsEnabled) const _DawahCardsCard(),
                  // أمر المالك (٢٧ ديسمبر ٣:٢٧ ص): «اريد ايقونة قنوات الشيخ وحيد تكون في وجهه الصفحة الرئيسية تحت بطاقات دعوية وشكل الايقونه يكون جميل»
                  const _WaheedChannelsCard(),
                  const SizedBox(height: 14),
                  // ترتيب الأيقونات كلٌّ في موضعه (أمر المالك ١٠ ديسمبر ١١:٥٢ ص، وأكّده ١١ ديسمبر ١٢:٣٥ ص؛ الصورة المقترحة الأولى)،
                  // وما فوق «الصلاة» لا يتغيّر
                  _Head(s.ar ? 'الصلاة' : 'Prayer'),
                  _Grid(items: [
                    _It(Icons.campaign_rounded, 0xFF00897B, s.t('q_adhan'), () => go(context, const AdhanScreen())),
                    _It(Icons.access_time_filled_rounded, 0xFF2E7D32, s.t('q_prayer'), () => go(context, const PrayerScreen())),
                    _It(Icons.explore_rounded, 0xFFD84315, s.t('q_qibla'), () => go(context, const QiblaScreen())),
                    _It(Icons.location_on_rounded, 0xFF1565A8, s.ar ? 'المساجد القريبة' : 'Mosques nearby', () => go(context, const MosquesScreen())),
                  ]),
                  const SizedBox(height: 14),
                  _Head(s.ar ? 'الذكر والتعلّم' : 'Remembrance & learning'),
                  _Grid(items: [
                    _It(Icons.wb_twilight_rounded, 0xFFEF6C00, s.t('q_adhkar'), () => go(context, const AdhkarScreen())),
                    _It(Icons.radio_button_checked_rounded, 0xFF00838F, s.ar ? 'المسبحة الإلكترونية' : 'Tasbih', () => go(context, const TasbihScreen())),
                    _It(Icons.school_rounded, 0xFF0E7A45, s.ar ? 'تعلّم' : 'Learn', () => go(context, const LearnHubScreen(hub: 'learn'))),
                    _It(Icons.mosque_rounded, 0xFF8A4B0F, s.ar ? 'الحج والعمرة' : 'Hajj & Umrah', () => go(context, const LearnHubScreen(hub: 'hajj'))),
                  ]),
                  const SizedBox(height: 14),
                  // قسم «أدوات» انتقل إلى صفحة «المزيد» (أمر المالك ١٩ ديسمبر ٢:١٨ م)
                  // صف «مكتبتي» انتقل إلى صفحة «المزيد» (أمر المالك ١٩ ديسمبر ٤:٥٩ م)
                  const SizedBox(height: 16),
                  if (v != null) _VerseOfDay(surah: v.$1, ayah: v.$2),
                  if (s.lastRead != null && canOpen(r, s.lastRead!))
                    ItemRow(badge: '↩', title: s.t('continue'), subtitle: refTitle(s, s.lastRead!), onTap: () => openRef(context, s.lastRead!)),
                  // أمر المالك (١١ ديسمبر ١٢:٣١ ص، وأعاده ١٩ ديسمبر ٢:٠٧ م): «حول البرنامج» في أسفل الواجهة الرئيسية وحدها
                  const Divider(height: 40),
                  const CreditFooter(),
                  const SizedBox(height: 24),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// آية اليوم: تتغير كل يوم من الآيات التي لها تفسير معتمد.
(int, int)? verseOfDay(AppState s) {
  final pool = <(int, int)>[
    for (final t in s.repo.tafsir)
      if (s.repo.ayahText(t.surah, t.from) != null) (t.surah, t.from),
  ];
  if (pool.isEmpty) return null;
  final day = DateTime.now().difference(DateTime(2020)).inDays;
  return pool[day % pool.length];
}

/// الصورة العلوية: صورة التصميم المعتمد نفسها بنسبتها (1169×428)،
/// والجرس والبحث والملف الشخصي المرسومة فيها أزرار فعلية.
/// زر دائري بشكل زر القائمة العامة (أخضر بإطار ذهبي).
class _HeroButton extends StatelessWidget {
  final double size;
  final IconData icon;
  final String tip;
  final VoidCallback onTap;
  const _HeroButton({required this.size, required this.icon, required this.tip, required this.onTap});
  @override
  Widget build(BuildContext context) => Tooltip(
        message: tip,
        child: Semantics(
          button: true,
          label: tip,
          excludeSemantics: true,
          child: Material(
            color: const Color(0xFF123B26),
            shape: const CircleBorder(side: BorderSide(color: Color(0xFFC9A227), width: 1.6)),
            elevation: 3,
            child: InkWell(customBorder: const CircleBorder(), onTap: onTap, child: SizedBox(width: size, height: size, child: Icon(icon, color: Colors.white, size: size * .6))),
          ),
        ),
      );
}

/// زر تغيير اللغة «ع / EN» (أمر المالك ٢٥ ديسمبر ٦:٥٢ ص).
class _LangButton extends StatelessWidget {
  final double size;
  const _LangButton({required this.size});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final tip = s.ar ? 'English' : 'العربية';
    return Tooltip(
      message: tip,
      child: Semantics(
        button: true,
        label: 'تغيير اللغة ع / EN',
        excludeSemantics: true,
        child: Material(
          color: Colors.white,
          shape: const CircleBorder(side: BorderSide(color: Color(0xFFC9A227), width: 1.6)),
          elevation: 3,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: s.toggleLang,
            child: SizedBox(
              width: size,
              height: size,
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text('ع', style: TextStyle(fontSize: size * .3, height: 1, fontWeight: s.ar ? FontWeight.w900 : FontWeight.w400, color: const Color(0xFF0E5A32))),
                Text('EN', style: TextStyle(fontSize: size * .24, height: 1.1, fontWeight: s.ar ? FontWeight.w400 : FontWeight.w900, color: const Color(0xFF0E5A32))),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatefulWidget {
  final double width;
  const _Hero({required this.width});
  @override
  State<_Hero> createState() => _HeroState();
}

// أمر المالك (٢٥ ديسمبر ٧:٠٠ ص): «اريد هذه الايقونات تظهر وتختفي» — لمسة على صورة الواجهة تُخفي أيقونات الركن الأيسر، ولمسة أخرى تُظهرها.
class _HeroState extends State<_Hero> {
  bool _icons = true;
  @override
  Widget build(BuildContext context) {
    final width = widget.width;
    final s = AppScope.of(context);
    final top = MediaQuery.paddingOf(context).top;
    final h = width * 428 / 1169;
    final d = width * .064; // قطر الزر المرسوم
    Widget hot(double cx, String tip, Widget page) => Positioned(
          left: width * cx - d / 2,
          top: top + h * .24 - d / 2,
          width: d,
          height: d,
          child: Tooltip(
            message: tip,
            child: Semantics(
              button: true,
              label: tip,
              child: Material(color: Colors.transparent, shape: const CircleBorder(), child: InkWell(customBorder: const CircleBorder(), onTap: () => go(context, page))),
            ),
          ),
        );
    final cw = width * .41, k = cw / 300;
    return SizedBox(
      height: h + top,
      child: Stack(children: [
        Positioned.fill(child: ColoredBox(color: const Color(0xFFF3E9D6))),
        Positioned(
          top: top,
          left: 0,
          right: 0,
          height: h,
          child: GestureDetector(
            key: const Key('heroToggle'),
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _icons = !_icons),
            child: Image.asset('assets/art/hero_clean.jpg', fit: BoxFit.cover, semanticLabel: '${s.t('appW')} ${AppConfig.nameAr}'),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: h * .14,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [const Color(0x00F7F2E7), Theme.of(context).scaffoldBackgroundColor]),
            ),
          ),
        ),
        hot(.944, s.t('more'), const MoreScreen()),
        // أمر المالك (٢٥ ديسمبر ٦:٥٧–٦:٥٨ ص): أيقونات الركن الأيسر صف واحد بمقاس واحد:
        // القائمة، ثم البحث، ثم التنبيهات، ثم زر اللغة «ع / EN». وبقية الواجهة كما هي.
        Positioned(
          left: width * .03,
          top: top + h * .24 - (d * 1.25).clamp(34.0, 44.0) / 2,
          child: IgnorePointer(
            ignoring: !_icons,
            child: AnimatedOpacity(
            opacity: _icons ? 1 : 0,
            duration: const Duration(milliseconds: 300),
            child: Row(textDirection: TextDirection.ltr, children: [
            for (final w in [
              _LangButton(size: (d * 1.25).clamp(34.0, 44.0)),
              _HeroButton(size: (d * 1.25).clamp(34.0, 44.0), icon: Icons.notifications_none_rounded, tip: s.t('notif'), onTap: () => go(context, const NotifScreen())),
              _HeroButton(size: (d * 1.25).clamp(34.0, 44.0), icon: Icons.search_rounded, tip: s.t('search'), onTap: () => go(context, const SearchScreen())),
              GeneralMenuButton(size: (d * 1.25).clamp(34.0, 44.0)),
            ])
              Padding(padding: const EdgeInsets.only(right: 6), child: w),
          ]),
          ),
          ),
        ),
        // بالإنجليزية يُغطّى العنوان العربي المرسوم بإطار بنفس الشكل
        if (!s.ar)
          Positioned(
            top: top + h * .03,
            left: (width - cw) / 2,
            width: cw,
            height: 236 * k,
            child: Stack(children: [
              Positioned.fill(child: SvgPicture.asset('assets/art/cartouche.svg')),
              Positioned(top: 86 * k, left: 0, right: 0, child: Text(s.t('appW'), textAlign: TextAlign.center, style: display(false, size: 15 * k, color: const Color(Brand.brownDeep), height: 1))),
              Positioned(
                top: 110 * k,
                left: 46 * k,
                right: 46 * k,
                height: 44 * k,
                child: FittedBox(fit: BoxFit.scaleDown, child: Text(AppConfig.nameEn, style: display(false, size: 30 * k, color: const Color(Brand.green), height: 1.1))),
              ),
              Positioned(
                top: 188 * k,
                left: 46 * k,
                right: 46 * k,
                height: 34 * k,
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: const Color(0xE6FFFDF6), borderRadius: BorderRadius.circular(17 * k)),
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text(s.t('tag'), style: display(false, size: 15 * k, color: const Color(Brand.brownDeep), height: 1))),
                ),
              ),
            ]),
          ),
      ]),
    );
  }
}

class _VerseOfDay extends StatelessWidget {
  final int surah, ayah;
  const _VerseOfDay({required this.surah, required this.ayah});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final text = s.repo.ayahText(surah, ayah)!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => go(context, AyahScreen(surah: surah, ayah: ayah)),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(Brand.goldLight), width: 2),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: dark ? const [Color(0xFF1A2A20), Color(0xFF15231B)] : const [Color(0xFFFFFBF1), Color(0xFFFBF3E0)],
              ),
            ),
            child: Stack(children: [
              PositionedDirectional(top: 0, end: 0, width: 64, child: Opacity(opacity: .5, child: Transform.flip(flipX: true, child: SvgPicture.asset('assets/art/corner_dark.svg')))),
              PositionedDirectional(bottom: 0, start: 0, width: 64, child: Opacity(opacity: .5, child: Transform.flip(flipY: true, child: SvgPicture.asset('assets/art/corner_dark.svg')))),
              Padding(
                padding: const EdgeInsets.fromLTRB(0, 14, 0, 14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(Brand.green),
                        border: Border.all(color: const Color(Brand.goldLight), width: 1.5),
                        borderRadius: const BorderRadiusDirectional.horizontal(end: Radius.circular(18)).resolve(Directionality.of(context)),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.menu_book, color: Color(0xFFFBE3A0), size: 20),
                        const SizedBox(width: 6),
                        Text(s.t('votd'), style: display(s.ar, size: 18, color: Colors.white, height: 1.2)),
                      ]),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                    child: Text('﴿ $text ﴾', textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: quranStyle((MediaQuery.sizeOf(context).width * .03).clamp(16.0, 30.0), context).copyWith(color: dark ? const Color(0xFF9FD9B4) : const Color(Brand.green))),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Text('${s.ar ? 'سورة ' : ''}${s.repo.surah(surah).name(s.ar)} (${digits(ayah, s.ar)})', textAlign: TextAlign.end, style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}


/// عنوان قسم صغير في الرئيسية.
/// شبكة الصفحة الأمامية وعنوان قسمها لصفحة «المزيد» (أمر المالك ١٩ ديسمبر ٦:٢٣ م: «كل 4 بجانب بعض مثل الصفحة الأولى»).
Widget homeHead(String t) => _Head(t);
Widget homeGrid(List<(IconData, int, String, VoidCallback)> items) => _Grid(items: [for (final x in items) _It(x.$1, x.$2, x.$3, x.$4)]);

class _Head extends StatelessWidget {
  final String text;
  const _Head(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
        child: Row(children: [
          Container(width: 4, height: 18, decoration: BoxDecoration(color: const Color(Brand.gold), borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 8),
          Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        ]),
      );
}

class _It {
  final IconData icon;
  final int color;
  final String label;
  final VoidCallback onTap;
  final String? sub;
  final String? art; // رسمة الأيقونة بالشكل الإسلامي (أيقونات الأقسام الأربعة)
  const _It(this.icon, this.color, this.label, this.onTap, {this.sub, this.art});
}

/// شبكة أيقونات ملوّنة (أربع في الصف) داخل بطاقة بيضاء، مثل «إسلام بوك».
class _Grid extends StatelessWidget {
  final List<_It> items;
  const _Grid({required this.items});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF1B2620) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 10, offset: Offset(0, 3))],
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final it in items)
          Expanded(
            child: Semantics(
              container: true, // كل أيقونة عنصر مستقل بمكانه (لا تأخذ عرض البطاقة كله في صف من أيقونة واحدة)
              button: true,
              label: it.sub == null ? it.label : '${it.label} – ${it.sub}',
              excludeSemantics: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: it.onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                  child: Column(children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(it.color).withValues(alpha: .85), Color(it.color)]),
                        borderRadius: BorderRadius.circular(17),
                        boxShadow: [BoxShadow(color: Color(it.color).withValues(alpha: .35), blurRadius: 8, offset: const Offset(0, 3))],
                      ),
                      // أمر الشيخ وحيد بالي (د)، اختار النموذج «أ» (١١ ديسمبر ٨:٣٨ ص): محراب بإطار ذهبي بالمقاس نفسه.
                      // صورة جاهزة (PNG بأربعة أضعاف المقاس) لا رسم متجه: الرسم المتجه أوقع الهاتف الافتراضي في الاختبار
                      child: it.art == null
                          ? Icon(it.icon, color: Colors.white, size: 30)
                          : Image.asset(it.art!, width: 54, height: 54, filterQuality: FilterQuality.medium),
                    ),
                    const SizedBox(height: 7),
                    Text(it.label, textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, height: 1.25)),
                    if (it.sub != null)
                      Container(
                        margin: const EdgeInsets.only(top: 3),
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(color: Color(it.color), borderRadius: BorderRadius.circular(8)),
                        child: FittedBox(child: Text(it.sub!, style: const TextStyle(fontSize: 10.5, color: Colors.white, fontWeight: FontWeight.w700))),
                      ),
                  ]),
                ),
              ),
            ),
          ),
        // صف أقل من أربع: خانات فارغة فتبقى المقاسات مثل الصفحة الأولى
        for (var i = items.length; i < 4; i++) const Expanded(child: SizedBox()),
      ]),
    );
  }
}

/// بطاقة الصلاة القادمة: اسمها ووقتها والعدّ التنازلي، والتاريخ الهجري والميلادي، ومواقيت اليوم، والموقع.
class _PrayerCard extends StatefulWidget {
  const _PrayerCard();
  @override
  State<_PrayerCard> createState() => _PrayerCardState();
}

class _PrayerCardState extends State<_PrayerCard> {
  Timer? _t;
  @override
  void initState() {
    super.initState();
    // أمر المالك (٢ يناير ٢٠٢٧ ١١:٠٨ ص): «اظهر وقت الساعة في مربع المواقيت» — تتحدّث كل ثانية
    _t = Timer.periodic(const Duration(seconds: 1), (_) => mounted ? setState(() {}) : null);
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final ar = s.ar;
    final p = currentPlace(s);
    final now = DateTime.now();
    final h = hijriToday();
    final t = prayerTimes(now, p.lat, p.lng, p.tz, p.method, ramadan: h.hMonth == 9);
    final local = (now.toUtc().hour + now.toUtc().minute / 60 + p.tz + 24) % 24;
    const five = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
    final next = five.firstWhere((k) => t[k]! > local, orElse: () => 'fajr');
    final left = ((t[next]! - local) % 24 + 24) % 24;
    final lh = left.floor(), lm = ((left - lh) * 60).round().clamp(0, 59);
    final wd = ar ? ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'] : ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final hijri = '${digits(h.hDay, ar)} ${hijriMonths(ar)[h.hMonth - 1]} ${digits(h.hYear, ar)}${ar ? 'هـ' : ' AH'}';
    final greg = '${wd[now.weekday - 1]}، ${digits(now.day, ar)} ${gregMonths(ar)[now.month - 1]} ${digits(now.year, ar)}${ar ? 'م' : ''}';
    final leftTxt = ar
        ? 'بعد ${lh > 0 ? '${digits(lh, true)} ساعة و' : ''}${digits(lm, true)} دقيقة'
        : 'in ${lh > 0 ? '${lh}h ' : ''}${lm}m';
    // أمر المالك (٥ ديسمبر): كم مضى على آخر أذان، إلى جانب ما بقي على القادم
    final prev = five.lastWhere((k) => t[k]! <= local, orElse: () => 'isha');
    final since = ((local - t[prev]!) % 24 + 24) % 24;
    final sh = since.floor(), sm = ((since - sh) * 60).floor().clamp(0, 59);
    final sinceTxt = ar
        ? 'مضى على أذان ${s.t('p_$prev')} ${sh > 0 ? '${digits(sh, true)} ساعة و' : ''}${digits(sm, true)} دقيقة'
        : '${s.t('p_$prev')} adhan was ${sh > 0 ? '${sh}h ' : ''}${sm}m ago';
    // الساعة الآن بتوقيت الموقع المختار (ساعة:دقيقة:ثانية، ص/م)
    final lt = now.toUtc().add(Duration(minutes: (p.tz * 60).round()));
    final h12 = lt.hour % 12 == 0 ? 12 : lt.hour % 12;
    String two(int v) => digits(v, ar).padLeft(2, ar ? '٠' : '0');
    final clock = '${digits(h12, ar)}:${two(lt.minute)}:${two(lt.second)} ${ar ? (lt.hour < 12 ? 'ص' : 'م') : (lt.hour < 12 ? 'AM' : 'PM')}';
    const white = Colors.white;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => go(context, const PrayerScreen()),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [Color(0xFF0E5A32), Color(0xFF13804A), Color(0xFF0B4A2A)]),
            boxShadow: const [BoxShadow(color: Color(0x330E5A32), blurRadius: 14, offset: Offset(0, 5))],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const Icon(Icons.location_on_rounded, color: Color(Brand.goldLight), size: 18),
              const SizedBox(width: 4),
              Expanded(child: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: white, fontSize: 13.5, fontWeight: FontWeight.w700))),
              Text(hijri, style: const TextStyle(color: Color(Brand.goldLight), fontSize: 13.5, fontWeight: FontWeight.w800)),
            ]),
            Row(children: [
              Semantics(
                label: ar ? 'الساعة الآن $clock' : 'Time now $clock',
                child: Container(
                  key: const Key('homeClock'),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: const Color(0x33FFFFFF), borderRadius: BorderRadius.circular(12)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.schedule_rounded, color: white, size: 15),
                    const SizedBox(width: 4),
                    Text(clock, style: const TextStyle(color: white, fontSize: 14, fontWeight: FontWeight.w900, fontFeatures: [FontFeature.tabularFigures()])),
                  ]),
                ),
              ),
              const Spacer(),
              Text(greg, style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 12)),
            ]),
            const SizedBox(height: 6),
            Text(ar ? 'الصلاة القادمة' : 'Next prayer', textAlign: TextAlign.center, style: const TextStyle(color: Color(0xDDFFFFFF), fontSize: 13)),
            Text('${s.t('p_$next')}  ${fmtHour(t[next]!, ar)}', textAlign: TextAlign.center, style: display(ar, size: 30, color: white, height: 1.3)),
            Text(sinceTxt, textAlign: TextAlign.center, style: const TextStyle(color: Color(Brand.goldLight), fontSize: 12.5, fontWeight: FontWeight.w700)),
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 2, bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
                decoration: BoxDecoration(color: const Color(0x33FFFFFF), borderRadius: BorderRadius.circular(20)),
                child: Text(leftTxt, style: const TextStyle(color: white, fontSize: 13, fontWeight: FontWeight.w700)),
              ),
            ),
            Row(children: [
              // الشروق بعد الفجر (بأمر المالك ٣ ديسمبر)، وليس صلاةً فلا يكون «القادمة»
              for (final k in const ['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha'])
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 1.5),
                    padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
                    decoration: BoxDecoration(
                      color: k == next ? const Color(Brand.goldLight) : const Color(0x1FFFFFFF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(children: [
                      FittedBox(child: Text(s.t('p_$k'), style: TextStyle(color: k == next ? const Color(Brand.brownDeep) : (k == 'sunrise' ? const Color(Brand.goldLight) : white), fontSize: 12, fontWeight: FontWeight.w700))),
                      FittedBox(child: Text(fmtHour(t[k]!, ar), style: TextStyle(color: k == next ? const Color(Brand.brownDeep) : (k == 'sunrise' ? const Color(Brand.goldLight) : white), fontSize: 12.5, fontWeight: FontWeight.w800))),
                    ]),
                  ),
                ),
            ]),
          ]),
        ),
      ),
    );
  }
}

/// بطاقة «كتب الشيخ وحيد بالي» (في المكتبة بأمر الشيخ): أغلفة الكتب، والضغط يفتح كتب الشيخ.
class BooksBanner extends StatelessWidget {
  const BooksBanner({super.key});
  @override
  Widget build(BuildContext context) {
    return Material(
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => go(context, const WaheedBooksScreen()),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Color(Brand.brown), Color(Brand.brownDeep)], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
          ),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
                Text('كتب الشيخ وحيد بالي', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                SizedBox(height: 4),
                Text('٢٧ كتاباً، منها «سلسلة البدايات في طلب العلم» (١٧ كتاباً)', style: TextStyle(color: Color(0xFFFCEFD0), fontSize: 12.5, height: 1.4)),
              ]),
            ),
            SizedBox(
              width: 118,
              height: 64,
              child: Stack(children: [
                for (var i = 0; i < 3; i++)
                  PositionedDirectional(
                    end: i * 34.0,
                    top: 0,
                    bottom: 0,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: const Color(Brand.goldLight)),
                        boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 4)],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Image.asset('assets/books/${['07', '06', '01'][i]}.jpg', width: 46, fit: BoxFit.cover),
                    ),
                  ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// بطاقة «البحث الذكي» في الرئيسية: تفتح شاشة البحث الذكي.
class _SmartCard extends StatelessWidget {
  const _SmartCard();
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'البحث الذكي – اكتب ما تريد: حديثاً أو جزءاً منه، أو سؤالاً، أو مشكلة',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => go(context, const SmartSearchScreen()),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [Color(0xFF0E5A32), Color(0xFF13804A)]),
              border: Border.all(color: const Color(Brand.goldLight), width: 1.5),
              boxShadow: const [BoxShadow(color: Color(0x330E5A32), blurRadius: 10, offset: Offset(0, 4))],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                const CircleAvatar(radius: 20, backgroundColor: Color(Brand.goldLight), child: Icon(Icons.psychology_alt_rounded, color: Color(0xFF0E5A32))),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('البحث الذكي', style: display(true, size: 20, color: Colors.white)),
                    const Text('اكتب ما تريد: حديثاً أو جزءاً منه، أو سؤالاً، أو مشكلة تمرّ بها', style: TextStyle(color: Color(0xEEFFFFFF), fontSize: 12.5, height: 1.4)),
                  ]),
                ),
              ]),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                child: const Row(children: [
                  Icon(Icons.search_rounded, color: Color(0xFF0E5A32)),
                  SizedBox(width: 8),
                  Expanded(child: Text('اطلب ما تريد…', style: TextStyle(color: Color(0xFF6B6B6B), fontSize: 14.5))),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}


/// بطاقة «بطاقات دعوية» في الرئيسية (أمر المالك ٢٢ ديسمبر ٢٠٢٦ ٨:٣٣ م).
class _DawahCardsCard extends StatelessWidget {
  const _DawahCardsCard();
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Semantics(
        button: true,
        label: 'بطاقات دعوية – حديث أو آية في بطاقة جميلة تشاركها',
        excludeSemantics: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => go(context, const DawahCardsScreen()),
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: const Color(0xFFFFFBEF),
                border: Border.all(color: const Color(Brand.goldLight), width: 1.5),
                boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 8, offset: Offset(0, 3))],
              ),
              child: Row(children: [
                const CircleAvatar(radius: 20, backgroundColor: Color(0xFF0E5A32), child: Icon(Icons.style_rounded, color: Color(Brand.goldLight))),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('بطاقات دعوية', style: display(true, size: 19, color: const Color(0xFF0E5A32))),
                    const Text('حديث أو آية في بطاقة جميلة، بالخط والبرواز واللون الذي تختاره، ثم تشاركها', style: TextStyle(color: Color(0xFF5B4A2A), fontSize: 12.5, height: 1.4)),
                  ]),
                ),
                const Icon(Icons.chevron_left_rounded, color: Color(0xFF0E5A32)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}


/// بطاقة «قنوات الشيخ وحيد بالي» في الرئيسية تحت «بطاقات دعوية» (أمر المالك ٢٧ ديسمبر ٢٠٢٦ ٣:٢٧ ص).
class _WaheedChannelsCard extends StatelessWidget {
  const _WaheedChannelsCard();
  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFF3D98A);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Semantics(
        button: true,
        label: 'قنوات وصوتيات الشيخ وحيد – التفسير الناطق ومتن صحيح الأذكار والتنبيهات، والموقع الرسمي وقنواته',
        excludeSemantics: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: const Key('homeWaheedChannels'),
            borderRadius: BorderRadius.circular(20),
            onTap: () => go(context, const WaheedChannelsScreen()),
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [Color(0xFF0E5A32), Color(0xFF0A4425), Color(0xFF13703C)]),
                border: Border.all(color: const Color(Brand.gold), width: 1.5),
                boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 3))],
              ),
              child: Row(children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [gold, Color(Brand.gold)]),
                  ),
                  child: const Icon(Icons.headphones_rounded, color: Color(0xFF0E5A32)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    // أمر المالك (٢٩ ديسمبر ١١:٠٤ ص و١١:٠٧ ص): «قنوات وصوتيات الشيخ وحيد»، وتحته «التفسير الناطق ومتن صحيح الأذكار والتنبيهات»
                    Text('قنوات وصوتيات الشيخ وحيد', style: display(true, size: 19, color: gold)),
                    const FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text('🎧 التفسير الناطق • متن صحيح الأذكار • التنبيهات', key: Key('homeWaheedAudioLine'), maxLines: 1, style: TextStyle(color: gold, fontSize: 13, fontWeight: FontWeight.w700, height: 1.5)),
                    ),
                    // أمر المالك (٢٧ ديسمبر ٣:٣٠ ص): «اريد ان يكون في صف واحد وحجم المساحة مثل حجم مساحة بطاقات دعوية»
                    // أمر المالك (٢٧ ديسمبر ٣:٣١ ص): «كلمة المباشر في نفس السطر» — السطر كله في سطر واحد يصغر قليلاً إن ضاق
                    const FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text('الموقع الرسمي • يوتيوب • فيسبوك • تيليجرام • ساوند كلاود', maxLines: 1, style: TextStyle(color: Color(0xFFE8F3EA), fontSize: 12.5, height: 1.4)),
                    ),
                  ]),
                ),
                const Icon(Icons.chevron_left_rounded, color: gold),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
