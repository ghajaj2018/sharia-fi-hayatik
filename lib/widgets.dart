import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'config.dart';
import 'state.dart';
import 'nav.dart';
import 'util/arabic.dart';

TextStyle quranStyle(double size, BuildContext c) =>
    GoogleFonts.amiri(fontSize: size, height: 2.0, color: Theme.of(c).colorScheme.onSurface);

void go(BuildContext c, Widget page) => Navigator.of(c).push(MaterialPageRoute(builder: (_) => page));

void toast(BuildContext c, String m) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m), duration: const Duration(milliseconds: 1400)));

/// صفحة بعنوان ومحتوى قابل للتمرير، بعرض أقصى 880 كما في نسخة الويب.
/// لون الشريط الثابت خلف شريط حالة الهاتف (الساعة والبطارية): أخضر الترويسة، وأزرق في المصحف.
// شفاف افتراضياً (أمر المالك ٢٠ ديسمبر)، وأزرق في المصحف
final statusStripColor = ValueNotifier<Color>(const Color(0x00000000));

class AppPage extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final List<Widget> children;
  const AppPage({super.key, required this.title, this.subtitle, this.icon, required this.children});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      body: ListView(padding: EdgeInsets.zero, children: [
        // ترويسة ملوّنة بأسلوب «إسلام بوك»: شريط أخضر بحواف سفلية مستديرة، وفيه السهمان والعنوان
        PageHeader(title: title, subtitle: subtitle, icon: icon, topInset: top),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 30),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                // لكل جزء عقدة وصول مستقلة، حتى لا تندمج النصوص في حقل البحث (لقارئ الشاشة والاختبار)
                for (final c in children) Semantics(container: true, child: c),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

/// الترويسة الخضراء للصفحات الداخلية.
class PageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final double topInset;
  const PageHeader({super.key, required this.title, this.subtitle, this.icon, required this.topInset});
  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.fromLTRB(14, topInset + 10, 18, 22),
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd, colors: [Color(Brand.green2), Color(Brand.greenDeep)]),
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
          boxShadow: [BoxShadow(color: Color(0x33000000), blurRadius: 10, offset: Offset(0, 3))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const NavArrows(light: true),
            const SizedBox(width: 8),
            Expanded(
              child: Text(title,
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, height: 1.3), maxLines: 2, overflow: TextOverflow.ellipsis),
            ),
            if (icon != null)
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: .14), shape: BoxShape.circle, border: Border.all(color: const Color(Brand.goldLight), width: 1.2)),
                child: Icon(icon, color: const Color(Brand.goldLight), size: 24),
              ),
          ]),
          if (subtitle != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(subtitle!, style: const TextStyle(color: Color(0xE6FFFFFF), fontSize: 14, height: 1.5)),
            ),
        ]),
      );
}

/// عنصر في شبكة الأقسام: أيقونة في دائرة ملوّنة وتحتها الاسم.
class Feature {
  final IconData icon;
  final int color;
  final String title;
  final String? sub;
  final VoidCallback onTap;
  const Feature(this.icon, this.color, this.title, this.onTap, {this.sub});
}

/// شبكة أقسام بأسلوب «إسلام بوك»: ثلاثة في الصف، بطاقات بيضاء بأيقونات دائرية ملوّنة.
class FeatureGrid extends StatelessWidget {
  final List<Feature> items;
  final int columns;
  const FeatureGrid({super.key, required this.items, this.columns = 3});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth > 600 ? columns + 2 : columns;
      final w = (c.maxWidth - (cols - 1) * 10) / cols;
      return Wrap(spacing: 10, runSpacing: 10, children: [
        for (final it in items)
          SizedBox(
            width: w,
            child: Material(
              color: dark ? const Color(0xFF1E2A22) : const Color(Brand.card),
              elevation: 1.5,
              shadowColor: const Color(0x22000000),
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: it.onTap,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(6, 14, 6, 12),
                  child: Column(children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: [Color(it.color), Color.lerp(Color(it.color), Colors.black, .25)!], begin: Alignment.topCenter, end: Alignment.bottomCenter),
                      ),
                      child: Icon(it.icon, color: Colors.white, size: 27),
                    ),
                    const SizedBox(height: 8),
                    Text(it.title, textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, height: 1.3)),
                    if (it.sub != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(it.sub!, textAlign: TextAlign.center, maxLines: 2, style: TextStyle(fontSize: 11.5, color: Theme.of(context).hintColor, height: 1.3)),
                      ),
                  ]),
                ),
              ),
            ),
          ),
      ]);
    });
  }
}

/// عنوان قسم صغير داخل الصفحة.
class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
        child: Row(children: [
          Container(width: 4, height: 20, decoration: BoxDecoration(color: const Color(Brand.gold), borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 8),
          Text(text, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: SectionColors.text(context, const Color(Brand.green)))),
        ]),
      );
}

/// بطاقة بعنوان صغير ذهبي، بثلاثة ألوان: عادية، ذهبية، خضراء فاتحة.
enum Tone { plain, gold, green }

class LabeledCard extends StatelessWidget {
  final String label;
  final Widget child;
  final Tone tone;
  final IconData? icon;
  final Color? accent;
  /// لون العنوان وحده (إن لم يُحدَّد فلون القسم).
  final Color? titleColor;
  const LabeledCard({super.key, required this.label, required this.child, this.tone = Tone.plain, this.icon, this.accent, this.titleColor});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bg = switch (tone) {
      Tone.gold => dark ? const Color(0xFF2A2412) : const Color(Brand.softGold),
      Tone.green => dark ? const Color(0xFF122E1E) : const Color(Brand.soft),
      Tone.plain => null,
    };
    final c = accent ?? (tone == Tone.green ? const Color(Brand.green2) : const Color(Brand.goldText));
    final tc = titleColor ?? c;
    final title = Text(label, style: TextStyle(fontSize: icon == null ? 13 : 15.5, fontWeight: FontWeight.w800, color: dark ? Color.lerp(tc, Colors.white, titleColor == null ? .45 : .25) : tc));
    return Card(
      color: bg,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (icon == null)
            title
          else
            Row(children: [
              CircleAvatar(radius: 17, backgroundColor: c, child: Icon(icon, size: 19, color: Colors.white)),
              const SizedBox(width: 10),
              Expanded(child: title),
            ]),
          SizedBox(height: icon == null ? 6 : 10),
          child,
        ]),
      ),
    );
  }
}

/// ألوان أقسام التفسير: لكل قسم لونه ليتميّز بنظرة.
class SectionColors {
  static const tafsir = Color(0xFF0E5A32); // أخضر
  static const message = Color(0xFF8A4B0F); // بني ذهبي
  static const apply = Color(0xFF16457A); // أزرق
  static const video = Color(0xFFB3261E); // أحمر يوتيوب
  /// عناوين أقسام التفسير الثلاثة بالأحمر — بأمر الشيخ وحيد بالي (٣ ديسمبر ٢٠٢٦).
  static const heading = Color(0xFFC62828);
  static Color text(BuildContext c, Color x) => Theme.of(c).brightness == Brightness.dark ? Color.lerp(x, Colors.white, .62)! : x;
}

class ItemRow extends StatelessWidget {
  final String badge, title;
  final String? subtitle;
  final VoidCallback onTap;
  final Widget? leading;
  const ItemRow({super.key, required this.badge, required this.title, this.subtitle, required this.onTap, this.leading});
  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ListTile(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          minVerticalPadding: 12,
          onTap: onTap,
          leading: leading ??
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: [Color(Brand.green2), Color(Brand.greenDeep)], begin: Alignment.topCenter, end: Alignment.bottomCenter),
                ),
                child: Text(badge, style: const TextStyle(fontWeight: FontWeight.w800, color: Colors.white)),
              ),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: subtitle == null ? null : Text(subtitle!, style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13)),
          trailing: Icon(Icons.arrow_forward_ios_rounded, size: 15, color: Theme.of(context).hintColor.withValues(alpha: .6)),
        ),
      );
}

class SampleNote extends StatelessWidget {
  const SampleNote({super.key});
  @override
  // تظهر مع المادة التجريبية المدمجة فقط، وتختفي حين تصل مادة معتمدة من الخادم
  // أمر المالك (١ يناير ٢٠٢٧ ١٠:٣٤ م): حذف الملاحظات الظاهرة — «محتوى تجريبي للعرض…» لا تظهر
  Widget build(BuildContext context) => true
      ? const SizedBox.shrink()
      : Container(
        margin: const EdgeInsets.symmetric(vertical: 10),
        padding: const EdgeInsetsDirectional.only(start: 10),
        decoration: const BoxDecoration(border: BorderDirectional(start: BorderSide(color: Color(Brand.gold), width: 3))),
        child: Text(AppScope.of(context).t('sample'), style: TextStyle(fontSize: 13, color: Theme.of(context).hintColor)),
      );
}

class FavButton extends StatelessWidget {
  final String ref;
  const FavButton(this.ref, {super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final on = s.isFav(ref);
    return OutlinedButton.icon(
      onPressed: () => toast(context, s.toggleFav(ref) ? s.t('added') : s.t('removed')),
      icon: Icon(on ? Icons.favorite : Icons.favorite_border, color: const Color(Brand.gold)),
      label: Text(s.t('fav')),
    );
  }
}

/// «تابع لاحقاً»: قائمة قراءة مؤجلة منفصلة عن المفضلة.
class LaterButton extends StatelessWidget {
  final String ref;
  const LaterButton(this.ref, {super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final on = s.isLater(ref);
    return OutlinedButton.icon(
      onPressed: () => toast(context, s.t(s.toggleLater(ref) ? 'laterOn' : 'laterOff')),
      icon: Icon(on ? Icons.bookmark : Icons.bookmark_border, color: const Color(Brand.gold)),
      label: Text(s.t('q_later')),
    );
  }
}

class CopyButton extends StatelessWidget {
  final String text;
  const CopyButton(this.text, {super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return OutlinedButton.icon(
      onPressed: () async {
        await Clipboard.setData(ClipboardData(text: text));
        if (context.mounted) toast(context, s.t('copied'));
      },
      icon: const Icon(Icons.copy),
      label: Text(s.t('share')),
    );
  }
}

class Bullets extends StatelessWidget {
  final List<String> items;
  final bool numbered;
  final Color? marker;
  final TextStyle? style;
  const Bullets(this.items, {super.key, this.numbered = false, this.marker, this.style});
  @override
  Widget build(BuildContext context) {
    final ar = AppScope.of(context).ar;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (var i = 0; i < items.length; i++)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              width: 30,
              child: Text(numbered ? '${digits(i + 1, ar)}.' : '•',
                  style: TextStyle(fontWeight: FontWeight.w800, color: marker ?? const Color(Brand.green2))),
            ),
            Expanded(child: Text(items[i], textDirection: TextDirection.rtl, style: style)),
          ]),
        ),
    ]);
  }
}


/// «حول البرنامج» (أمر المالك ١١ ديسمبر ١٢:٣١ ص)، ومكانه أسفل الواجهة الرئيسية وحدها (أمر المالك ١٩ ديسمبر ٢:٠٧ م)
/// (تقرير الشيخ وحيد ١٩ ديسمبر: «تتكرر كتلة حول البرنامج كاملة أسفل كل حديث؛ والأفضل نقلها لتبويب المزيد»)،
/// بالشكل الذي اعتمده المالك وبمسافات صغيرة بين الأسطر (أمر المالك ١٥ ديسمبر ٦:٢٩ م).
class CreditFooter extends StatelessWidget {
  const CreditFooter({super.key});
  @override
  Widget build(BuildContext context) {
    final ar = AppScope.of(context).ar;
    const green = Color(Brand.green);
    const bold = TextStyle(fontWeight: FontWeight.w800, color: green);
    // سطر «عنوان: قيمة»: العنوان عريض أخضر والقيمة بخط عادي
    Widget line(String k, String v) => Text.rich(
          TextSpan(children: [TextSpan(text: k, style: bold), TextSpan(text: v)]),
          textAlign: TextAlign.center,
        );
    return Semantics(
      container: true,
      child: DefaultTextStyle.merge(
        style: const TextStyle(fontSize: 14.5, height: 1.35),
        textAlign: TextAlign.center,
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(ar ? 'حول البرنامج' : 'About the app', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: green)),
            const SizedBox(height: 2),
            line(ar ? 'تطبيق الشريعة في حياتك' : 'Sharia in Your Life', ar ? ' — تعلَّم، وافهم، واعمل' : ' — Learn, understand, and act'),
            line(ar ? 'الإشراف العلمي: ' : 'Scholarly supervision: ', ar ? 'فضيلة الشيخ وحيد عبد السلام بالي' : 'Sheikh Waheed Abdussalam Bali'),
            line(ar ? 'المادة العلمية: ' : 'Scholarly content: ', ar ? 'مجموعة من الباحثين' : 'a group of researchers'),
            line(ar ? 'تصميم وبرمجة: ' : 'Design and programming: ', ar ? 'المبرمج جمال حجاج' : 'programmer Gamal Haggag'),
            Text(ar ? 'وقفٌ لله تعالى وصدقة جارية — © جميع الحقوق محفوظة' : 'An endowment for Allah — © All rights reserved'),
          ]),
        ),
      ),
    );
  }
}

/// دليل الألوان الذي أرسله الشيخ وحيد (٣١ ديسمبر ١١:٤٨ ص): «اعمل لإجابات الذكاء خلفيات مختلفة… كل إجابة في خلفية…
/// الخط كبير واضح، وخلفياته مختلفة، فقرات ملونة جاذبة للبصر، لافتة للقارئ، تجذبه للقراءة» — اثنا عشر لوناً بثلاث درجات (فاتح، متوسط، داكن).
class SheikhColors {
  static const all = <(String, Color, Color, Color)>[
    ('الأزرق', Color(0xFFEAF2FF), Color(0xFF4472C4), Color(0xFF17365D)),
    ('الأخضر', Color(0xFFE2F0D9), Color(0xFF70AD47), Color(0xFF385723)),
    ('البرتقالي', Color(0xFFFCE4D6), Color(0xFFED7D31), Color(0xFFA84300)),
    ('البنفسجي', Color(0xFFE4DFEC), Color(0xFF8064A2), Color(0xFF4B3869)),
    ('الفيروزي', Color(0xFFDDF1F4), Color(0xFF4BACC6), Color(0xFF0E6B78)),
    ('الوردي', Color(0xFFF4CCCC), Color(0xFFE6A0B4), Color(0xFFA64D79)),
    ('السماوي', Color(0xFFDDEBF7), Color(0xFF5B9BD5), Color(0xFF1C4587)),
    ('البني', Color(0xFFEADCC8), Color(0xFFA67C52), Color(0xFF654321)),
    ('الأصفر', Color(0xFFFFF2CC), Color(0xFFFFD966), Color(0xFFBF9000)),
    ('الأحمر', Color(0xFFFCE4D6), Color(0xFFC00000), Color(0xFF7F0000)),
    ('الرمادي', Color(0xFFF2F2F2), Color(0xFFA6A6A6), Color(0xFF404040)),
    ('الأسود', Color(0xFFD9D9D9), Color(0xFF666666), Color(0xFF111111)),
  ];
}

/// فقرة ملوّنة من إجابات الذكاء: خلفية فاتحة من دليل الشيخ، وشريط بلونها الداكن، وعنوان على خلفية داكنة، وخط كبير واضح.
class PaletteBlock extends StatelessWidget {
  final int index;
  final String? title;
  final String text;
  const PaletteBlock({super.key, required this.index, required this.text, this.title});

  @override
  Widget build(BuildContext context) {
    final (_, light, mid, dark) = SheikhColors.all[index % SheikhColors.all.length];
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: light,
        borderRadius: BorderRadius.circular(16),
        border: BorderDirectional(start: BorderSide(color: mid, width: 6)),
        boxShadow: [BoxShadow(color: dark.withValues(alpha: .12), blurRadius: 8, offset: const Offset(0, 3))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (title != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(color: dark, borderRadius: const BorderRadiusDirectional.only(topEnd: Radius.circular(14))),
            child: Text(title!, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          child: SelectableText(text.trim(), style: const TextStyle(fontSize: 19, height: 1.9, color: Color(0xFF1B1F1D), fontWeight: FontWeight.w500)),
        ),
      ]),
    );
  }
}

/// يقسم نص الإجابة فقرات (عند السطر الفارغ) ويجعل كل فقرة في خلفية لون مختلف.
List<Widget> paletteParagraphs(String text, {int start = 0, String? firstTitle}) {
  final parts = text.split(RegExp(r'\n\s*\n')).map((x) => x.trim()).where((x) => x.isNotEmpty).toList();
  return [for (final (i, x) in parts.indexed) PaletteBlock(index: start + i, text: x, title: i == 0 ? firstTitle : null)];
}
