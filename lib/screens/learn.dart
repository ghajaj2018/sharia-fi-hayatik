import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../widgets.dart';
import 'quran.dart';

/// درس من دروس «تعلّم» أو «الحج والعمرة» (من assets/learn/lessons.json).
class Lesson {
  final String id, hub, title, sub, icon;
  final int color;
  final List<LessonSection> sections;
  const Lesson(this.id, this.hub, this.title, this.sub, this.icon, this.color, this.sections);
  factory Lesson.fromJson(Map<String, dynamic> j) => Lesson('${j['id']}', '${j['hub']}', '${j['title']}', '${j['sub']}', '${j['icon']}', j['color'] as int,
      [for (final s in j['sections'] as List) LessonSection.fromJson(s as Map<String, dynamic>)]);

  IconData get iconData => switch (icon) {
        'water' => Icons.water_drop_rounded,
        'book' => Icons.menu_book_rounded,
        'pray' => Icons.self_improvement_rounded,
        'kaaba' => Icons.crop_square_rounded,
        'tent' => Icons.holiday_village_rounded,
        'mosque' => Icons.mosque_rounded,
        _ => Icons.school_rounded,
      };

  static List<Lesson>? _all;
  static Future<List<Lesson>> all() async => _all ??= [
        for (final j in jsonDecode(await rootBundle.loadString('assets/learn/lessons.json')) as List) Lesson.fromJson(j as Map<String, dynamic>)
      ];
}

/// قسم من الدرس: text نص، list قائمة، steps خطوات مرقّمة، dua أدعية، warn أخطاء، fatiha آيات الفاتحة.
class LessonSection {
  final String title, kind;
  final String? note;
  final List<dynamic> items;
  const LessonSection(this.title, this.kind, this.note, this.items);
  factory LessonSection.fromJson(Map<String, dynamic> j) => LessonSection('${j['t']}', '${j['k']}', j['note'] as String?, j['items'] as List);
}

/// قائمة دروس قسم: «تعلّم» (الوضوء، الفاتحة، الصلاة) أو «الحج والعمرة» (العمرة، الحج، زيارة المسجد النبوي).
class LearnHubScreen extends StatelessWidget {
  final String hub;
  const LearnHubScreen({super.key, required this.hub});
  @override
  Widget build(BuildContext context) {
    final learn = hub == 'learn';
    return FutureBuilder<List<Lesson>>(
      future: Lesson.all(),
      builder: (c, snap) {
        final list = (snap.data ?? const <Lesson>[]).where((l) => l.hub == hub).toList();
        return AppPage(
          title: learn ? 'تعلّم' : 'الحج والعمرة',
          subtitle: learn ? 'الوضوء، والفاتحة، والصلاة: خطوة بخطوة مع الأخطاء الشائعة' : 'مناسك العمرة والحج وزيارة المسجد النبوي، مع الأدعية',
          icon: learn ? Icons.school_rounded : Icons.mosque_rounded,
          children: [
            if (snap.connectionState != ConnectionState.done) const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator())),
            for (final l in list)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => go(context, LessonScreen(lesson: l)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(children: [
                      CircleAvatar(radius: 28, backgroundColor: Color(l.color), child: Icon(l.iconData, color: Colors.white, size: 30)),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(l.title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 2),
                          Text(l.sub, style: TextStyle(color: Theme.of(context).hintColor)),
                        ]),
                      ),
                      const Icon(Icons.chevron_right_rounded),
                    ]),
                  ),
                ),
              ),
            const SizedBox(height: 6),
            Text('المادة العلمية تحت إشراف الشيخ وحيد بالي، وما فيه خلاف بين العلماء يُرجع فيه إلى أهل العلم.',
                textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).hintColor, fontSize: 12.5)),
          ],
        );
      },
    );
  }
}

/// صفحة الدرس: أقسامه بألوان مميّزة، والأدعية في بطاقات ذهبية مع زر النسخ.
class LessonScreen extends StatelessWidget {
  final Lesson lesson;
  const LessonScreen({super.key, required this.lesson});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final c = Color(lesson.color);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final txt = TextStyle(fontSize: 16.5, height: 1.9, color: dark ? null : const Color(0xFF1D2A24));
    Widget section(LessonSection x) {
      switch (x.kind) {
        case 'dua':
          return LabeledCard(
            icon: Icons.volunteer_activism_rounded,
            accent: SectionColors.message,
            tone: Tone.gold,
            titleColor: SectionColors.heading,
            label: x.title,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final d in x.items.cast<Map<String, dynamic>>())
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: dark ? const Color(0x22FFFFFF) : Colors.white.withValues(alpha: .75),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(Brand.goldLight)),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    if (d['when'] != null) Text('${d['when']}', style: TextStyle(fontSize: 13, color: Theme.of(context).hintColor, fontWeight: FontWeight.w700)),
                    Text('${d['text']}', textAlign: TextAlign.center, style: quranStyle(20, context)),
                    Row(children: [
                      Expanded(child: Text('${d['src'] ?? ''}', style: TextStyle(fontSize: 12.5, color: Theme.of(context).hintColor))),
                      CopyButton('${d['text']}'),
                    ]),
                  ]),
                ),
            ]),
          );
        case 'warn':
          return LabeledCard(
            icon: Icons.report_gmailerrorred_rounded,
            accent: const Color(0xFFB3261E),
            titleColor: SectionColors.heading,
            label: x.title,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final it in x.items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Padding(padding: EdgeInsets.only(top: 6), child: Icon(Icons.close_rounded, size: 20, color: Color(0xFFB3261E))),
                    const SizedBox(width: 6),
                    Expanded(child: Text('$it', style: txt)),
                  ]),
                ),
              if (x.note != null) _Note(x.note!),
            ]),
          );
        case 'fatiha':
          return LabeledCard(
            icon: Icons.headphones_rounded,
            accent: c,
            titleColor: SectionColors.heading,
            label: x.title,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (var a = 1; a <= 7; a++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), alignment: AlignmentDirectional.centerStart),
                    onPressed: () => go(context, AyahScreen(surah: 1, ayah: a)),
                    child: Row(children: [
                      CircleAvatar(radius: 14, backgroundColor: c, child: Text(digits(a, true), style: const TextStyle(color: Colors.white, fontSize: 13))),
                      const SizedBox(width: 10),
                      Expanded(child: Text(s.repo.ayahText(1, a) ?? '', textDirection: TextDirection.rtl, style: quranStyle(20, context))),
                      const Icon(Icons.play_circle_fill_rounded, color: Color(Brand.green)),
                    ]),
                  ),
                ),
            ]),
          );
        // أمر المالك (٢ يناير ٢٠٢٧): الملصقات المصوّرة والمصوّرات، كبيرة وواضحة، وتُكبَّر بالضغط
        case 'image':
          return LabeledCard(
            icon: Icons.image_rounded,
            accent: c,
            titleColor: SectionColors.heading,
            label: x.title,
            child: Column(children: [
              for (final a in x.items.cast<String>())
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    key: Key('poster:$a'),
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => go(context, PosterView(asset: a, title: x.title)),
                    child: ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.asset(a, width: double.infinity, fit: BoxFit.fitWidth)),
                  ),
                ),
              Text('اضغط الصورة لتكبيرها', style: TextStyle(fontSize: 12.5, color: Theme.of(context).hintColor)),
            ]),
          );
        case 'steps':
        case 'list':
          final steps = x.kind == 'steps';
          return LabeledCard(
            icon: steps ? Icons.format_list_numbered_rounded : Icons.checklist_rounded,
            accent: c,
            titleColor: SectionColors.heading,
            label: x.title,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (var i = 0; i < x.items.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(
                      width: 28,
                      height: 28,
                      margin: const EdgeInsets.only(top: 3),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: steps ? c : null, shape: BoxShape.circle, border: Border.all(color: c, width: 1.6)),
                      child: Text(digits(i + 1, true), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: steps ? Colors.white : c)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text('${x.items[i]}', style: txt)),
                  ]),
                ),
              if (x.note != null) _Note(x.note!),
            ]),
          );
        default:
          return LabeledCard(
            icon: Icons.auto_awesome_rounded,
            accent: c,
            titleColor: SectionColors.heading,
            label: x.title,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final it in x.items) Text('$it', style: txt),
              if (x.note != null) _Note(x.note!),
            ]),
          );
      }
    }

    return AppPage(title: lesson.title, subtitle: lesson.sub, icon: lesson.iconData, children: [
      for (final x in lesson.sections) section(x),
    ]);
  }
}

/// الصورة ملء الشاشة مع التكبير بالأصابع
class PosterView extends StatelessWidget {
  final String asset, title;
  const PosterView({super.key, required this.asset, required this.title});
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(title: Text(title), backgroundColor: Colors.black, foregroundColor: Colors.white),
        body: InteractiveViewer(
          minScale: 1,
          maxScale: 5,
          constrained: false,
          child: SizedBox(width: MediaQuery.sizeOf(context).width, child: Image.asset(asset, fit: BoxFit.fitWidth)),
        ),
      );
}

class _Note extends StatelessWidget {
  final String text;
  const _Note(this.text);
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 6),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: const Color(0x14D9A63A), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0x55D9A63A))),
        child: Text(text, style: const TextStyle(fontSize: 14.5, height: 1.8)),
      );
}

/// المساجد القريبة: يفتح الخريطة على المساجد حول موقع الهاتف.
class MosquesScreen extends StatelessWidget {
  const MosquesScreen({super.key});

  static Future<void> open(BuildContext context) async {
    final s = AppScope.of(context);
    final w = s.city.startsWith('w:');
    final lat = s.city == 'gps' ? s.gpsLat : (w ? s.prefs.getDouble('place_lat') : null);
    final lng = s.city == 'gps' ? s.gpsLng : (w ? s.prefs.getDouble('place_lng') : null);
    final geo = Uri.parse(lat != null ? 'geo:$lat,$lng?q=${Uri.encodeComponent('مسجد')}' : 'geo:0,0?q=${Uri.encodeComponent('مسجد')}');
    final web = Uri.parse(lat != null
        ? 'https://www.google.com/maps/search/${Uri.encodeComponent('مسجد')}/@$lat,$lng,15z'
        : 'https://www.google.com/maps/search/${Uri.encodeComponent('مساجد قريبة')}');
    var ok = false;
    try {
      ok = await launchUrl(geo, mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!ok) {
      try {
        ok = await launchUrl(web, mode: LaunchMode.externalApplication);
      } catch (_) {}
    }
    if (!ok && context.mounted) toast(context, 'تعذّر فتح الخريطة. ثبّت تطبيق خرائط Google أو افتح المتصفح ثم حاول مرة أخرى.');
  }

  @override
  Widget build(BuildContext context) {
    final hint = Theme.of(context).hintColor;
    return AppPage(title: 'المساجد القريبة', subtitle: 'أقرب المساجد حولك على الخريطة', icon: Icons.location_on_rounded, children: [
      const SizedBox(height: 10),
      const Center(child: CircleAvatar(radius: 48, backgroundColor: Color(0xFF0E7A45), child: Icon(Icons.mosque_rounded, color: Colors.white, size: 54))),
      const SizedBox(height: 16),
      Text('اضغط الزر لتفتح الخريطة على المساجد القريبة منك، ومنها تعرف المسافة والطريق إلى المسجد.',
          textAlign: TextAlign.center, style: const TextStyle(fontSize: 16.5, height: 1.8)),
      const SizedBox(height: 16),
      FilledButton.icon(
        style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
        onPressed: () => open(context),
        icon: const Icon(Icons.map_rounded),
        label: const Text('افتح الخريطة: المساجد القريبة', style: TextStyle(fontSize: 17)),
      ),
      const SizedBox(height: 14),
      Text('تحتاج اتصالاً بالإنترنت، وتشغيل خدمة الموقع (GPS) في الهاتف. وتُفتح في تطبيق خرائط Google إن كان مثبّتاً، وإلا ففي المتصفح.',
          textAlign: TextAlign.center, style: TextStyle(color: hint, fontSize: 13)),
    ]);
  }
}
