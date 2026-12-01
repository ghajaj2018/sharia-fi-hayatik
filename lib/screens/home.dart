import '../logic/updater.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import '../config.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../widgets.dart';
import 'ask.dart';
import 'quran.dart';
import 'search.dart';
import 'sunnah.dart';
import 'tools.dart';
import '../nav.dart';
import 'adhan_adhkar.dart';
import 'tasbih.dart';
import 'trade.dart';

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
      // سهم «تقدّم» يظهر هنا إذا رجعت إلى الرئيسية من شاشة
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: const Material(color: Color(0xEEFFFFFF), elevation: 3, shape: StadiumBorder(), child: NavArrows()),
      body: SafeArea(
        top: false,
        child: ListView(padding: EdgeInsets.zero, children: [
          _Hero(width: w),
          // بالعربية: صورة التصميم المعتمد نفسها (الأقسام والأدوات وإطار آية اليوم) بلا تغيير، وعليها أزرار فعلية
          if (s.ar) ...[
            _DesignBody(width: w, verse: v),
            // الأذان والأذكار: بطاقتان تحت صورة التصميم
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
              child: Row(children: [
                Expanded(child: _BigTile(icon: 'assets/art/q_adhan.svg', label: s.t('q_adhan'), sub: 'مؤذنو الحرمين ومصر، وتنبيه الأذان', onTap: () => go(context, const AdhanScreen()))),
                const SizedBox(width: 8),
                Expanded(child: _BigTile(icon: 'assets/art/q_adhkar.svg', label: s.t('q_adhkar'), sub: 'حصن المسلم نصاً وصوتاً', onTap: () => go(context, const AdhkarScreen()))),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: _BigTile(icon: 'assets/art/q_tasbih.svg', label: 'المسبحة الإلكترونية', sub: 'سبّح واحمد وكبّر، وأضف أذكارك بالعدد الذي تريد أو مفتوحاً', onTap: () => go(context, const TasbihScreen())),
            ),
            if (s.lastRead != null && canOpen(r, s.lastRead!))
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                child: ItemRow(badge: '↩', title: s.t('continue'), subtitle: refTitle(s, s.lastRead!), onTap: () => openRef(context, s.lastRead!)),
              ),
          ] else
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 880),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  IntrinsicHeight(
                    child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Expanded(child: _SectionCard(kind: 'q', title: s.t('secQ'), sub: s.t('secQd'), onTap: () => go(context, const SurahIndexScreen()))),
                      SizedBox(width: w * .024),
                      Expanded(child: _SectionCard(kind: 's', title: s.t('secS'), sub: s.t('secSd'), onTap: () => go(context, const BooksScreen()))),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _SectionCard(
                          kind: 't',
                          title: s.t('secT'),
                          onTap: () => go(context, const TradeScreen()),
                          pill: _Pill(text: s.t('writeQ'), onTap: () => go(context, const AskScreen())),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 14),
                  for (final row in <List<(String, Widget)>>[
                    [('prayer', const PrayerScreen()), ('adhan', const AdhanScreen()), ('adhkar', const AdhkarScreen()), ('qibla', const QiblaScreen())],
                    [('hijri', const HijriScreen()), ('library', const LibraryScreen()), ('later', const LaterScreen()), ('fav', const FavoritesScreen())],
                  ]) ...[
                    Row(children: [
                      for (final (k, page) in row) ...[
                        Expanded(child: _QuickTile(icon: 'assets/art/q_$k.svg', label: s.t('q_$k'), onTap: () => go(context, page))),
                        if (k != row.last.$1) const SizedBox(width: 6),
                      ],
                    ]),
                    const SizedBox(height: 6),
                  ],
                  const SizedBox(height: 14),
                  if (v != null) _VerseOfDay(surah: v.$1, ayah: v.$2),
                  if (s.lastRead != null && canOpen(r, s.lastRead!))
                    ItemRow(badge: '↩', title: s.t('continue'), subtitle: refTitle(s, s.lastRead!), onTap: () => openRef(context, s.lastRead!)),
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
class _Hero extends StatelessWidget {
  final double width;
  const _Hero({required this.width});
  @override
  Widget build(BuildContext context) {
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
        Positioned(top: top, left: 0, right: 0, height: h, child: Image.asset('assets/art/hero.jpg', fit: BoxFit.cover, semanticLabel: '${s.t('appW')} ${AppConfig.nameAr}')),
        // بالعربية تتصل صورة الرأس بصورة الجسم مباشرة كما في التصميم، فلا تدرّج بينهما
        if (!s.ar)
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
        hot(.067, s.t('notif'), const NotifScreen()),
        hot(.141, s.t('search'), const SearchScreen()),
        hot(.944, s.t('more'), const MoreScreen()),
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

class _SectionCard extends StatelessWidget {
  final String kind, title;
  final String? sub;
  final Widget? pill;
  final VoidCallback onTap;
  const _SectionCard({required this.kind, required this.title, this.sub, this.pill, required this.onTap});

  static const _colors = {
    'q': [Color(0xFF1E7A47), Color(Brand.green), Color(Brand.greenDeep)],
    's': [Color(0xFF9A6430), Color(Brand.brown), Color(Brand.brownDeep)],
    't': [Color(0xFF8E2E3A), Color(Brand.maroon), Color(Brand.maroonDeep)],
  };

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final w = MediaQuery.sizeOf(context).width;
    final titleSize = (w * (kind == 't' ? .0315 : .036)).clamp(12.5, 30.0);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          constraints: BoxConstraints(minHeight: (w * .25).clamp(100.0, 250.0)),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(Brand.goldLight), width: 2),
            gradient: RadialGradient(center: Alignment.topCenter, radius: 1.3, colors: _colors[kind]!, stops: const [0, .55, 1]),
            boxShadow: const [BoxShadow(color: Color(0x2A000000), blurRadius: 12, offset: Offset(0, 5))],
          ),
          child: Stack(children: [
            PositionedDirectional(top: 0, start: 0, width: 56, child: Opacity(opacity: .35, child: SvgPicture.asset('assets/art/corner_gold.svg'))),
            PositionedDirectional(top: 0, end: 0, width: 56, child: Opacity(opacity: .35, child: Transform.flip(flipX: true, child: SvgPicture.asset('assets/art/corner_gold.svg')))),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                SvgPicture.asset('assets/art/sec_$kind.svg', width: (w * .086).clamp(34.0, 92.0)),
                Text(title, textAlign: TextAlign.center, style: display(s.ar, size: titleSize, color: Colors.white).copyWith(shadows: const [Shadow(color: Color(0x55000000), blurRadius: 2, offset: Offset(0, 1))])),
                if (sub != null)
                  Container(
                    padding: const EdgeInsets.only(top: 6),
                    decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0x88E2C072)))),
                    child: FittedBox(fit: BoxFit.scaleDown, child: Text(sub!, maxLines: 1, style: display(s.ar, size: (w * .021).clamp(9.5, 18.0), color: const Color(0xFFFCEFD0)))),
                  ),
                if (pill != null) pill!,
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  const _Pill({required this.text, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final w = MediaQuery.sizeOf(context).width;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFBEBC4), Color(0xFFE9C77D)]),
          boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 4, offset: Offset(0, 2))],
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text('${s.ar ? '‹' : '›'} ', style: display(s.ar, size: (w * .03).clamp(12.0, 22.0), color: const Color(Brand.brownDeep), height: 1)),
            Text(text, style: display(s.ar, size: (w * .024).clamp(10.0, 20.0), color: const Color(Brand.brownDeep), height: 1.2)),
            const SizedBox(width: 4),
            SvgPicture.asset('assets/art/scales.svg', width: 18),
          ]),
        ),
      ),
    );
  }
}

class _BigTile extends StatelessWidget {
  final String icon, label, sub;
  final VoidCallback onTap;
  const _BigTile({required this.icon, required this.label, required this.sub, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: dark ? const Color(0xFF16231B) : const Color(Brand.card),
      borderRadius: BorderRadius.circular(16),
      elevation: 1,
      shadowColor: const Color(0x247A4A1E),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: dark ? const Color(0xFF2E4436) : const Color(0xFFE6D7B4))),
          child: Row(children: [
            SvgPicture.asset(icon, width: 40),
            const SizedBox(width: 8),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: dark ? const Color(0xFFECD9B0) : const Color(Brand.brownDeep))),
                Text(sub, maxLines: 2, style: TextStyle(fontSize: 11.5, height: 1.3, color: Theme.of(context).hintColor)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _QuickTile extends StatelessWidget {
  final String icon, label;
  final VoidCallback onTap;
  const _QuickTile({required this.icon, required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final w = MediaQuery.sizeOf(context).width;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: dark ? const Color(0xFF16231B) : const Color(Brand.card),
      borderRadius: BorderRadius.circular(16),
      elevation: 1,
      shadowColor: const Color(0x247A4A1E),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          constraints: BoxConstraints(minHeight: (w * .134).clamp(60.0, 150.0)),
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: dark ? const Color(0xFF2E4436) : const Color(0xFFE6D7B4))),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            SvgPicture.asset(icon, width: (w * .048).clamp(22.0, 52.0)),
            const SizedBox(height: 6),
            Text(label, textAlign: TextAlign.center, maxLines: 2, style: display(s.ar, size: (w * .023).clamp(10.5, 21.0), color: dark ? const Color(0xFFECD9B0) : const Color(Brand.brownDeep), height: 1.2)),
          ]),
        ),
      ),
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


/// جسم الرئيسية بالعربية: مقطع من صورة التصميم المعتمد (1169×684) يلي صورة الرأس مباشرة،
/// فيه البطاقات الثلاث والأدوات الست وإطار «آية اليوم» كما رُسمت تماماً.
/// الأزرار مناطق لمس شفافة فوق مواضعها في الصورة، ونص آية اليوم يُكتب داخل الإطار ويتغير كل يوم.
class _DesignBody extends StatelessWidget {
  final double width;
  final (int, int)? verse;
  const _DesignBody({required this.width, required this.verse});

  static const _w = 1169.0, _h = 684.0;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final k = width / _w;
    Widget zone(double l, double t, double r, double b, String label, VoidCallback onTap, {double radius = 22}) => Positioned(
          left: l * k,
          top: t * k,
          width: (r - l) * k,
          height: (b - t) * k,
          child: Semantics(
            button: true,
            label: label,
            child: Material(
              color: Colors.transparent,
              child: InkWell(borderRadius: BorderRadius.circular(radius * k), onTap: onTap),
            ),
          ),
        );
    final v = verse;
    final text = v == null ? null : s.repo.ayahText(v.$1, v.$2);
    return SizedBox(
      width: width,
      height: _h * k,
      child: Stack(children: [
        Positioned.fill(child: Image.asset('assets/art/home_body.jpg', fit: BoxFit.fill, excludeFromSemantics: true)),
        // البطاقات الثلاث (من اليمين): القرآن الكريم، السنة النبوية، فقه التجارة
        zone(775, 4, 1130, 294, s.t('secQ'), () => go(context, const SurahIndexScreen())),
        zone(425, 4, 765, 294, s.t('secS'), () => go(context, const BooksScreen())),
        zone(42, 4, 415, 206, s.t('secT'), () => go(context, const TradeScreen())),
        zone(42, 206, 88, 294, s.t('secT'), () => go(context, const TradeScreen()), radius: 4),
        zone(378, 206, 415, 294, s.t('secT'), () => go(context, const TradeScreen()), radius: 4),
        zone(88, 210, 378, 276, s.t('writeQ'), () => go(context, const AskScreen()), radius: 30),
        // الأدوات الست
        zone(952, 314, 1130, 472, s.t('q_hijri'), () => go(context, const HijriScreen()), radius: 18),
        zone(770, 314, 942, 472, s.t('q_prayer'), () => go(context, const PrayerScreen()), radius: 18),
        zone(590, 314, 760, 472, s.t('q_qibla'), () => go(context, const QiblaScreen()), radius: 18),
        zone(410, 314, 580, 472, s.t('q_library'), () => go(context, const LibraryScreen()), radius: 18),
        zone(228, 314, 400, 472, s.t('q_later'), () => go(context, const LaterScreen()), radius: 18),
        zone(40, 314, 218, 472, s.t('q_fav'), () => go(context, const FavoritesScreen()), radius: 18),
        // آية اليوم داخل الإطار المرسوم
        if (v != null && text != null) ...[
          Positioned(
            left: 236 * k,
            top: 546 * k,
            width: 654 * k,
            height: 72 * k,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('﴿ $text ﴾',
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  style: quranStyle(36 * k, context).copyWith(color: const Color(0xFF0F5A32), fontWeight: FontWeight.w700)),
            ),
          ),
          Positioned(
            left: 92 * k,
            top: 616 * k,
            width: 160 * k,
            height: 38 * k,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text('سورة ${s.repo.surah(v.$1).name(true)} (${digits(v.$2, true)})', style: TextStyle(fontSize: 22 * k, fontWeight: FontWeight.w700, color: const Color(0xFF4A3420))),
            ),
          ),
          zone(32, 490, 1138, 677, s.t('votd'), () => go(context, AyahScreen(surah: v.$1, ayah: v.$2)), radius: 26),
        ],
      ]),
    );
  }
}
