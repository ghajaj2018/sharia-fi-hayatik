import 'backup.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:io';
import '../config.dart';
import '../logic/native.dart';
import '../logic/updater.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../nav.dart';
import 'downloads.dart';
import 'about_app.dart';
import 'adhan_adhkar.dart' show AdhanScreen;
import 'prayer_settings.dart';
import '../widgets.dart';
import '../logic/mushaf_tint.dart';

/// الإعدادات (أمر المالك ١٥ ديسمبر ٤:٤١ م و٤:٥١ م، ووافق على الصورة ٥:٠٧ م «رقم 3 هذا هو المطلوب»):
/// أقسام رئيسية تتفرّع مثل القائمة العامة: الضغط على القسم يُظهر ما تحته، والضغط على الفرع يفتح صفحته.
/// ثم ٥:٠٨ م: «واضف الدخول والخروج من التطبيق» → «الخروج من التطبيق» في «عن التطبيق».

class _Leaf {
  final IconData icon;
  final String title;
  final String? sub;
  final void Function(BuildContext c) open;
  const _Leaf(this.icon, this.title, this.open, {this.sub});
}

class _Branch {
  final IconData icon;
  final int color;
  final String title;
  final List<_Leaf> leaves;
  const _Branch(this.icon, this.color, this.title, this.leaves);
}

/// صفحة فرعية بعنوان وبطاقات.
class _Sub extends StatelessWidget {
  final String title;
  final IconData icon;
  final String? subtitle;
  final List<Widget> Function(BuildContext context, AppState s) cards;
  const _Sub(this.title, this.icon, this.cards, {this.subtitle});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return AppPage(title: title, icon: icon, subtitle: subtitle, children: cards(context, s));
  }
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int? _open; // القسم المتفرّع الآن (واحد في كل مرة)

  static Future<void> _mail(BuildContext context, AppState s, String subject) async {
    final body = 'الإصدار ${appRelease > 0 ? appRelease : AppConfig.version} (البناء $appBuild)${Flavor.lite ? ' – نسخة الهواتف القديمة' : ''}\n\n';
    final ok = await launchUrl(
        Uri(scheme: 'mailto', path: AppConfig.contactEmail, query: 'subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}'),
        mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      await Clipboard.setData(const ClipboardData(text: AppConfig.contactEmail));
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.ar ? 'نُسخ البريد، الصقه في تطبيق البريد' : 'Email copied')));
    }
  }

  /// تقييم التطبيق: من ١ إلى ٥ نجوم مع رأي اختياري، يُرسل بالبريد ويُحفظ آخر تقييم على الهاتف.
  static Future<void> _rate(BuildContext context, AppState s) async {
    var stars = s.prefs.getInt('app_rating') ?? 0;
    final note = TextEditingController();
    final send = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: const Text('قيّم تطبيق الشريعة في حياتك', textAlign: TextAlign.center),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  key: Key('rateStar$i'),
                  tooltip: '${digits(i, true)} من ٥',
                  onPressed: () => set(() => stars = i),
                  icon: Icon(i <= stars ? Icons.star_rounded : Icons.star_border_rounded, size: 36, color: const Color(0xFFF9A825)),
                ),
            ]),
            Text(stars == 0 ? 'اضغط النجوم' : ['', 'ضعيف', 'مقبول', 'جيد', 'جيد جداً', 'ممتاز'][stars], style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            TextField(controller: note, maxLines: 3, maxLength: 500, decoration: const InputDecoration(hintText: 'رأيك أو اقتراحك (اختياري)', border: OutlineInputBorder())),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
            FilledButton(key: const Key('rateSend'), onPressed: stars == 0 ? null : () => Navigator.pop(c, true), child: const Text('أرسل التقييم')),
          ],
        ),
      ),
    );
    if (send != true || stars == 0) return;
    await s.prefs.setInt('app_rating', stars);
    final body = 'التقييم: ${'★' * stars}${'☆' * (5 - stars)} (${digits(stars, true)} من ٥)\n'
        '${note.text.trim().isEmpty ? '' : 'الرأي: ${note.text.trim()}\n'}\n'
        'الإصدار ${appRelease > 0 ? appRelease : AppConfig.version} (البناء $appBuild)${Flavor.lite ? ' – نسخة الهواتف القديمة' : ''}';
    final ok = await launchUrl(
        Uri(scheme: 'mailto', path: AppConfig.contactEmail, query: 'subject=${Uri.encodeComponent('تقييم التطبيق ${digits(stars, true)} من ٥ – ${AppConfig.nameAr}')}&body=${Uri.encodeComponent(body)}'),
        mode: LaunchMode.externalApplication);
    if (!context.mounted) return;
    if (!ok) await Clipboard.setData(ClipboardData(text: '${AppConfig.contactEmail}\n$body'));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? 'جزاك الله خيراً على تقييمك' : 'نُسخ تقييمك والبريد، الصقهما في تطبيق البريد')));
    }
  }

  static Future<void> _exit(BuildContext context, AppState s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(s.ar ? 'الخروج من التطبيق' : 'Exit the app'),
        content: Text(s.ar ? 'هل تريد الخروج من التطبيق؟ يبقى الأذان والتنبيهات تعمل في وقتها.' : 'Exit the app? Adhan and reminders keep working.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(s.ar ? 'إلغاء' : 'Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(s.ar ? 'خروج' : 'Exit')),
        ],
      ),
    );
    if (ok == true) await SystemNavigator.pop();
  }

  List<_Branch> _branches(AppState s) {
    final ver = appBuild == 0 ? (s.ar ? 'نسخة تطوير' : 'Development build') : 'الإصدار ${digits(appRelease, true)} (البناء ${digits(appBuild, true)})';
    return [
      _Branch(Icons.mosque_rounded, 0xFF1B6B3F, 'الصلاة', [
        _Leaf(Icons.calculate_rounded, 'حساب أوقات الصلاة', (c) => go(c, const PrayerCalcScreen()), sub: 'المدينة، طريقة الحساب، مذهب العصر، التعديل بالدقائق'),
        _Leaf(Icons.schedule_rounded, 'التوقيت والتقويم', (c) => go(c, const TimeCalendarScreen()), sub: 'المنطقة الزمنية، التاريخ الهجري، ١٢ أو ٢٤ ساعة'),
        _Leaf(Icons.campaign_rounded, 'الأذان والتنبيهات', (c) => go(c, const AdhanScreen()), sub: 'المؤذن، التنبيه قبل الأذان، الصامت، الاهتزاز، الإشعار المستمر'),
        _Leaf(Icons.widgets_rounded, 'مواقيت الصلاة على شاشة الهاتف', (c) => go(c, const PrayerWidgetHelpScreen()), sub: 'البطاقة الخضراء وطريقة وضعها'),
      ]),
      _Branch(Icons.palette_rounded, 0xFF7E57C2, s.ar ? 'المظهر واللغة' : 'Appearance & language', [
        _Leaf(Icons.translate_rounded, s.ar ? 'اللغة والمظهر وحجم الخط' : 'Language, theme & font size',
            (c) => go(c, _Sub(s.ar ? 'اللغة والمظهر' : 'Language & theme', Icons.translate_rounded, (context, s) => [
          LabeledCard(
            label: s.t('settings'),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(s.t('lang'), style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              SegmentedButton<bool>(
                segments: const [ButtonSegment(value: true, label: Text('العربية')), ButtonSegment(value: false, label: Text('English'))],
                selected: {s.ar},
                onSelectionChanged: (x) {
                  if (x.first != s.ar) s.toggleLang();
                },
              ),
              const SizedBox(height: 14),
              Text(s.t('themeL'), style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              SegmentedButton<int>(
                segments: [
                  ButtonSegment(value: 0, label: Text(s.t('thSys'))),
                  ButtonSegment(value: 1, label: Text(s.t('thLight'))),
                  ButtonSegment(value: 2, label: Text(s.t('thDark'))),
                ],
                selected: {s.theme},
                onSelectionChanged: (x) => s.setTheme(x.first),
              ),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(child: Text(s.t('fontL'), style: const TextStyle(fontWeight: FontWeight.w700))),
                IconButton(onPressed: () => s.changeFont(-2), icon: const Icon(Icons.text_decrease)),
                Text(digits(s.quranFont.round(), s.ar)),
                IconButton(onPressed: () => s.changeFont(2), icon: const Icon(Icons.text_increase)),
              ]),
              Text('بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ', textDirection: TextDirection.rtl, textAlign: TextAlign.center, style: quranStyle(s.quranFont, context)),
            ]),
          ),
                ])), sub: s.ar ? 'العربية أو English، فاتح أو داكن' : null),
        _Leaf(Icons.format_color_fill_rounded, s.ar ? 'لوّن مصحفك' : 'Mushaf colour',
            (c) => go(c, _Sub(s.ar ? 'لوّن مصحفك' : 'Mushaf colour', Icons.palette_outlined, (context, s) => [
          // أمر المالك (٩ ديسمبر): «لوّن مصحفك»: الألوان التسعة التي اختارها (١:٥٠ م)
          LabeledCard(
            label: s.ar ? 'لوّن مصحفك' : 'Mushaf colour',
            icon: Icons.palette_outlined,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Wrap(alignment: WrapAlignment.spaceEvenly, spacing: 8, runSpacing: 8, children: [
                for (var i = 0; i < mushafTints.length; i++)
                  Semantics(
                    button: true,
                    selected: s.mushafTint == i,
                    label: s.ar ? mushafTints[i].ar : mushafTints[i].en,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => s.setMushafTint(i),
                      child: Container(
                        width: 46,
                        height: 46,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: s.mushafTint == i ? mushafTints[i].swatch : Colors.transparent, width: 2.5)),
                        child: DecoratedBox(decoration: BoxDecoration(shape: BoxShape.circle, color: mushafTints[i].swatch)),
                      ),
                    ),
                  ),
              ]),
              const SizedBox(height: 6),
              Text(s.ar ? 'اللون المختار: ${mushafTints[s.mushafTint.clamp(0, mushafTints.length - 1)].ar}. يتغيّر لون الإطار والورقة عند العرض فقط، والكتابة وصفحة مصحف المدينة كما هي.' : 'Only the frame and page colour change on screen.',
                  style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13)),
            ]),
          ),
                ]))),
        _Leaf(Icons.format_bold_rounded, s.ar ? 'خط المصحف' : 'Mushaf script',
            (c) => go(c, _Sub(s.ar ? 'خط المصحف' : 'Mushaf script', Icons.format_bold_rounded, (context, s) => [
          // أمر المالك (٨ ديسمبر، ي): خط المصحف أسود سميك واضح، والأصل «سميك»
          LabeledCard(
            label: s.ar ? 'خط المصحف' : 'Mushaf script',
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(value: false, label: Text(s.ar ? 'عادي' : 'Normal')),
                  ButtonSegment(value: true, icon: const Icon(Icons.format_bold), label: Text(s.ar ? 'سميك' : 'Bold')),
                ],
                selected: {s.mushafBold},
                onSelectionChanged: (v) => s.setMushafBold(v.first),
              ),
              const SizedBox(height: 6),
              Text(s.ar ? '«سميك»: الكتابة سوداء أوضح للقراءة، وصفحة مصحف المدينة نفسها لا تتغيّر.' : 'Bold: darker, clearer script; the Madinah page itself is unchanged.',
                  style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13)),
            ]),
          ),
                ])), sub: s.ar ? 'عادي أو سميك' : null),
      ]),
      _Branch(Icons.download_rounded, 0xFF1E88E5, s.ar ? 'المحتوى والتحميل' : 'Content & downloads', [
        _Leaf(Icons.sync_rounded, s.t('contentL'), (c) => go(c, const _ContentPage())),
        // أمر المالك (٢ يناير ٢٠٢٧ ١١:١٣ ص): حفظ بياناتي ونقلها لجهاز جديد
        _Leaf(Icons.sync_alt_rounded, 'نقل بياناتي إلى جهاز جديد', (c) => go(c, const BackupScreen()), sub: 'المفضلة والعلامات والختمة والتحفيظ والمنبّهات'),
        if (Platform.isAndroid) ...[
          _Leaf(Icons.download_for_offline_rounded, s.ar ? 'التحميل للعمل دون إنترنت' : 'Downloads for offline use', (c) => go(c, const DownloadsScreen()),
              sub: s.ar ? 'التلاوات وصوت الأذكار' : null),
        ],
      ]),
      // أمر المالك (١٦ ديسمبر ٩:٠٠ ص): «يجب ان يكون في قائمة الإعدادات تحديث»، ثم ٩:٠٤ ص على الصورة المقترحة: «جميل هذا نفذه»
      if (Platform.isAndroid)
        _Branch(Icons.system_update_rounded, 0xFF2E7D32, s.ar ? 'تحديث التطبيق' : 'App update', [
          _Leaf(Icons.system_update, s.ar ? 'البحث عن تحديث' : 'Check for update', (c) => Updater.check(c, ar: s.ar, manual: true),
              sub: s.ar ? 'يبحث عن إصدار أحدث ويثبّته' : null),
          _Leaf(Icons.download_rounded, s.ar ? 'تحميل أحدث نسخة' : 'Download latest version', (c) => Updater.installLatest(c, ar: s.ar)),
            _Leaf(Icons.info_outline_rounded, s.ar ? 'النسخة المثبّتة والإزالة' : 'Installed version & uninstall',
              (c) => go(c, _Sub(s.ar ? 'تحديث التطبيق' : 'App update', Icons.system_update_rounded, (context, s) => [
          LabeledCard(
            label: s.ar ? 'التطبيق: التحميل والتحديث والإزالة' : 'App: download, update, uninstall',
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              FilledButton.tonalIcon(
                onPressed: () => go(context, const DownloadsScreen()),
                icon: const Icon(Icons.download_for_offline_rounded),
                label: Text(s.ar ? 'التحميل للعمل دون إنترنت (التلاوات وصوت الأذكار)' : 'Downloads for offline use'),
              ),
              const SizedBox(height: 10),
              Text(appBuild == 0 ? (s.ar ? 'نسخة تطوير' : 'Development build') : s.ar ? 'النسخة المثبّتة: الإصدار ${digits(appRelease, true)} (البناء ${digits(appBuild, true)})' : 'Installed: Release $appRelease (build $appBuild)',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(s.ar ? Flavor.nameAr : (Flavor.lite ? 'Old-phones (lite) edition' : 'Modern-phones (full) edition'),
                  style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13)),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: () => Updater.check(context, ar: s.ar, manual: true),
                icon: const Icon(Icons.system_update),
                label: Text(s.ar ? 'البحث عن تحديث' : 'Check for update'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => Updater.installLatest(context, ar: s.ar),
                icon: const Icon(Icons.download),
                label: Text(s.ar ? 'تحميل أحدث نسخة' : 'Download latest version'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => Updater.copyLink(context, ar: s.ar),
                icon: const Icon(Icons.link),
                label: Text(s.ar ? 'نسخ رابط التحميل لمشاركته' : 'Copy download link to share'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: Colors.red.shade700),
                onPressed: () => Updater.uninstall(context, ar: s.ar),
                icon: const Icon(Icons.delete_outline),
                label: Text(s.ar ? 'إزالة تثبيت التطبيق' : 'Uninstall the app'),
              ),
            ]),
          ),
                  ])), sub: s.ar ? 'رقم الإصدار، ونسخ رابط التحميل، وإزالة التثبيت' : null),
        ]),
      // أمر المالك (٣١ ديسمبر ٨:٤٠ ص): «ضع تقييم للتطبيق في قائمة الإعدادات»
      _Branch(Icons.star_rounded, 0xFFF9A825, s.ar ? 'قيّم التطبيق' : 'Rate the app', [
        _Leaf(Icons.star_rate_rounded, s.ar ? 'ضع تقييمك بالنجوم واكتب رأيك' : 'Give stars and your opinion', (c) => _rate(c, s), sub: s.ar ? 'يصل تقييمك إلى القائمين على التطبيق' : null),
      ]),
      // «اتصل بنا» (أمر المالك ٥ ديسمبر) صار قسم «تواصل معنا»: البريد، والبلاغ عن خطأ، واقتراح ميزة
      _Branch(Icons.mail_rounded, 0xFFE57373, s.ar ? 'تواصل معنا' : 'Contact us', [
        _Leaf(Icons.email_rounded, s.ar ? 'راسلنا بالبريد' : 'Email us', (c) => _mail(c, s, AppConfig.nameAr), sub: AppConfig.contactEmail),
        _Leaf(Icons.bug_report_rounded, s.ar ? 'بلّغ عن خطأ' : 'Report a bug', (c) => _mail(c, s, 'بلاغ عن خطأ – ${AppConfig.nameAr}')),
        _Leaf(Icons.lightbulb_rounded, s.ar ? 'اقترح ميزة جديدة' : 'Suggest a feature', (c) => _mail(c, s, 'اقتراح ميزة – ${AppConfig.nameAr}')),
        _Leaf(Icons.copy_rounded, s.ar ? 'نسخ البريد' : 'Copy email', (c) async {
          await Clipboard.setData(const ClipboardData(text: AppConfig.contactEmail));
          if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(s.ar ? 'نُسخ البريد' : 'Email copied')));
        }),
      ]),
      _Branch(Icons.info_rounded, 0xFF00897B, s.ar ? 'عن التطبيق' : 'About', [
        _Leaf(Icons.picture_as_pdf_rounded, s.ar ? 'تعريف التطبيق' : 'About the app (PDF)', (c) => go(c, const AboutAppScreen())),
        _Leaf(Icons.install_mobile_rounded, s.ar ? 'طريقة تنزيل التطبيق على الهاتف والكمبيوتر' : 'How to install on phone & computer', (c) => go(c, const InstallGuideScreen())),
        _Leaf(Icons.verified_user_rounded, s.ar ? 'الحقوق والمصادر والخصوصية' : 'Rights, sources & privacy',
            (c) => go(c, _Sub(s.t('about'), Icons.info_rounded, (context, s) => [
          LabeledCard(
            label: s.t('about'),
            tone: Tone.green,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(AppConfig.name(s.ar), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(Brand.green))),
              Text(s.t('tag')),
              const SizedBox(height: 4),
              Text(appRelease > 0 ? (s.ar ? 'الإصدار ${digits(appRelease, true)}' : 'Release $appRelease') : '${s.t('version')} ${digits(AppConfig.version, s.ar)}', style: TextStyle(color: Theme.of(context).hintColor)),
              const Divider(height: 24),
              Text(s.t('waqf'), style: const TextStyle(fontWeight: FontWeight.w800, color: Color(Brand.goldText))),
              Text(s.t('waqfD')),
              const SizedBox(height: 10),
              Text(s.t('aboutT'), style: const TextStyle(fontWeight: FontWeight.w800, color: Color(Brand.green))),
              Text(s.t('credit'), style: const TextStyle(height: 1.7)),
              Text(s.t('rights')),
              const Divider(height: 24),
              Text(s.t('srcL'), style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(s.t('tanzil')),
              const SizedBox(height: 6),
              Text(s.t('review')), // أمر المالك (٢ يناير ٦:٥٧ ص): تبقى عبارة «كل شرح وحكم يمر بمراجعة اللجنة العلمية»
              const SizedBox(height: 6),
              Text(s.t('privacy')),
            ]),
          ),
                ]))),
        if (Platform.isAndroid)
          _Leaf(Icons.share_rounded, s.ar ? 'شارك التطبيق' : 'Share the app', (c) async {
            final text = '${AppConfig.nameAr}\nحمّله من هنا: ${downloadLink()}';
            if (!await NativeBridge.shareText(text) && c.mounted) await Updater.copyLink(c, ar: s.ar);
          }),
        _Leaf(Icons.pin_rounded, s.ar ? 'الإصدار الحالي' : 'Current version',
            (c) => go(c, _Sub(s.t('about'), Icons.info_rounded, (context, s) => [
          LabeledCard(
            label: s.t('about'),
            tone: Tone.green,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(AppConfig.name(s.ar), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(Brand.green))),
              Text(s.t('tag')),
              const SizedBox(height: 4),
              Text(appRelease > 0 ? (s.ar ? 'الإصدار ${digits(appRelease, true)}' : 'Release $appRelease') : '${s.t('version')} ${digits(AppConfig.version, s.ar)}', style: TextStyle(color: Theme.of(context).hintColor)),
              const Divider(height: 24),
              Text(s.t('waqf'), style: const TextStyle(fontWeight: FontWeight.w800, color: Color(Brand.goldText))),
              Text(s.t('waqfD')),
              const SizedBox(height: 10),
              Text(s.t('aboutT'), style: const TextStyle(fontWeight: FontWeight.w800, color: Color(Brand.green))),
              Text(s.t('credit'), style: const TextStyle(height: 1.7)),
              Text(s.t('rights')),
              const Divider(height: 24),
              Text(s.t('srcL'), style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(s.t('tanzil')),
              const SizedBox(height: 6),
              Text(s.t('review')), // أمر المالك (٢ يناير ٦:٥٧ ص): تبقى عبارة «كل شرح وحكم يمر بمراجعة اللجنة العلمية»
              const SizedBox(height: 6),
              Text(s.t('privacy')),
            ]),
          ),
                ])), sub: ver),
        _Leaf(Icons.logout_rounded, s.ar ? 'الخروج من التطبيق' : 'Exit the app', (c) => _exit(c, s)),
        if (Platform.isAndroid) _Leaf(Icons.delete_outline_rounded, s.ar ? 'إزالة تثبيت التطبيق' : 'Uninstall the app', (c) => Updater.uninstall(c, ar: s.ar)),
      ]),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final br = _branches(s);
    final hint = Theme.of(context).hintColor;
    return Scaffold(
      body: Directionality(
        textDirection: s.ar ? TextDirection.rtl : TextDirection.ltr,
        child: Column(children: [
          PageHeader(title: s.t('settings'), subtitle: s.ar ? 'اضغط القسم ليظهر ما فيه' : 'Tap a section to open it', icon: Icons.settings_rounded, topInset: MediaQuery.paddingOf(context).top),
          Expanded(
            child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
              for (var i = 0; i < br.length; i++) ...[
                ListTile(
                  tileColor: _open == i ? const Color(0x1A0E7A45) : null,
                  leading: CircleAvatar(radius: 19, backgroundColor: Color(br[i].color), child: Icon(br[i].icon, color: Colors.white, size: 21)),
                  title: Text(br[i].title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16.5)),
                  trailing: Icon(_open == i ? Icons.expand_less_rounded : Icons.expand_more_rounded),
                  onTap: () => setState(() => _open = _open == i ? null : i),
                ),
                if (_open == i)
                  Container(
                    margin: const EdgeInsetsDirectional.only(start: 30, bottom: 6),
                    decoration: const BoxDecoration(border: BorderDirectional(start: BorderSide(color: Color(0xFF0E7A45), width: 3))),
                    child: Column(children: [
                      for (final l in br[i].leaves)
                        ListTile(
                          dense: true,
                          leading: CircleAvatar(radius: 14, backgroundColor: Color(br[i].color), child: Icon(l.icon, color: Colors.white, size: 16)),
                          title: Text(l.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                          subtitle: l.sub == null ? null : Text(l.sub!, style: TextStyle(color: hint, fontSize: 12.5)),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => l.open(context),
                        ),
                    ]),
                  ),
                const Divider(height: 1),
              ],
              // أمر المالك (١٥ ديسمبر ٦:٢٩ م): «حول البرنامج» أسفل كل صفحة
            ]),
          ),
        ]),
      ),
    );
  }
}

/// «تحديث المادة»: رقم حزمة المحتوى وآخر مزامنة وزر التحديث.
class _ContentPage extends StatefulWidget {
  const _ContentPage();
  @override
  State<_ContentPage> createState() => _ContentPageState();
}

class _ContentPageState extends State<_ContentPage> {
  bool _syncing = false;

  Future<void> _sync() async {
    final s = AppScope.of(context);
    setState(() => _syncing = true);
    final got = await s.repo.refresh(force: true);
    if (!mounted) return;
    setState(() => _syncing = false);
    toast(context, s.t(got ? 'synced' : (Server.enabled ? 'syncNone' : 'askOff')));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final v = s.repo.contentVersion;
    final content = v == 'bundled' ? s.t('bundled') : '${s.t('packV')} ${digits(v, s.ar)}';
    return AppPage(title: s.t('contentL'), icon: Icons.sync_rounded, children: [
          LabeledCard(
            label: s.t('contentL'),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(content),
              if (s.repo.lastSync != null) Text('${s.t('lastSync')}: ${TimeOfDay.fromDateTime(s.repo.lastSync!).format(context)}', style: TextStyle(color: Theme.of(context).hintColor)),
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: OutlinedButton.icon(
                  onPressed: _syncing ? null : _sync,
                  icon: _syncing ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.sync),
                  label: Text(s.t('syncNow')),
                ),
              ),
            ]),
          ),
    ]);
  }
}
