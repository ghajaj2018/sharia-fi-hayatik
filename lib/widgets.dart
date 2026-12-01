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
class AppPage extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> children;
  const AppPage({super.key, required this.title, this.subtitle, required this.children});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          // الصفحة تبدأ تحت شريط الساعة والبطارية حتى لا يغطي السهمين والعنوان
          child: ListView(padding: EdgeInsets.fromLTRB(16, 18 + MediaQuery.paddingOf(context).top, 16, 30), children: [
            Row(children: [
              const NavArrows(),
              const SizedBox(width: 6),
              Expanded(child: Text(title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800))),
            ]),
            if (subtitle != null) Padding(padding: const EdgeInsets.only(top: 4, bottom: 8), child: Text(subtitle!, style: TextStyle(color: Theme.of(context).hintColor))),
            const SizedBox(height: 10),
            ...children,
            const Divider(height: 40),
            Center(
              child: Column(children: [
                Text(s.t('tag'), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, color: Color(Brand.goldText))),
                Text(s.t('waqf'), textAlign: TextAlign.center),
                const SizedBox(height: 8),
                Text(s.t('aboutT'), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, color: Color(Brand.green))),
                Text(s.t('credit'), textAlign: TextAlign.center, style: const TextStyle(height: 1.7)),
                const SizedBox(height: 6),
                Text(s.t('rights')),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// بطاقة بعنوان صغير ذهبي، بثلاثة ألوان: عادية، ذهبية، خضراء فاتحة.
enum Tone { plain, gold, green }

class LabeledCard extends StatelessWidget {
  final String label;
  final Widget child;
  final Tone tone;
  final IconData? icon;
  final Color? accent;
  const LabeledCard({super.key, required this.label, required this.child, this.tone = Tone.plain, this.icon, this.accent});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bg = switch (tone) {
      Tone.gold => dark ? const Color(0xFF2A2412) : const Color(Brand.softGold),
      Tone.green => dark ? const Color(0xFF122E1E) : const Color(Brand.soft),
      Tone.plain => null,
    };
    final c = accent ?? (tone == Tone.green ? const Color(Brand.green2) : const Color(Brand.goldText));
    final title = Text(label, style: TextStyle(fontSize: icon == null ? 13 : 15.5, fontWeight: FontWeight.w800, color: dark ? Color.lerp(c, Colors.white, .45) : c));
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
        child: ListTile(
          minVerticalPadding: 12,
          onTap: onTap,
          leading: leading ??
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: const Color(Brand.softGold), borderRadius: BorderRadius.circular(12)),
                child: Text(badge, style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF5C3F0B))),
              ),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: subtitle == null ? null : Text(subtitle!),
        ),
      );
}

class SampleNote extends StatelessWidget {
  const SampleNote({super.key});
  @override
  // تظهر مع المادة التجريبية المدمجة فقط، وتختفي حين تصل مادة معتمدة من الخادم
  Widget build(BuildContext context) => AppScope.of(context).repo.contentVersion != 'bundled'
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
