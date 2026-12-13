import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:io';
import '../config.dart';
import '../logic/updater.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../nav.dart';
import 'downloads.dart';
import 'about_app.dart';
import 'adhan_adhkar.dart' show AdhanScreen;
import '../widgets.dart';
import '../logic/mushaf_tint.dart';

/// الإعدادات و«عن التطبيق»: اللغة، السمة، خط المصحف، تحديث المادة، الإسناد والحقوق.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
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
    return Scaffold(
      body: Directionality(
        textDirection: s.ar ? TextDirection.rtl : TextDirection.ltr,
        child: Column(children: [
         PageHeader(title: s.t('settings'), subtitle: s.ar ? 'اللغة والمظهر والتحديث وعن التطبيق' : 'Language, appearance, updates and about', icon: Icons.settings_rounded, topInset: MediaQuery.paddingOf(context).top),
         Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [
          // الأذان: التنبيه قبله، والصامت بعده، ومصغّرة المواقيت (أوامر المالك ٣ ديسمبر)
          ItemRow(
            badge: '',
            leading: const CircleAvatar(radius: 21, backgroundColor: Color(0xFF00897B), child: Icon(Icons.campaign_rounded, color: Colors.white)),
            title: s.ar ? 'الأذان والتنبيهات والصامت' : 'Adhan, reminders and silent mode',
            subtitle: s.ar ? 'التنبيه قبل الأذان، والصامت بعده، ومواقيت الصلاة على شاشة الهاتف' : 'Reminder before adhan, silent after it, prayer-times widget',
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AdhanScreen())),
          ),
          const SizedBox(height: 8),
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
          if (Platform.isAndroid)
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
          // أمر المالك (١٣ ديسمبر): ملف تعريف التطبيق في الإعدادات
          LabeledCard(
            label: s.ar ? 'تعريف التطبيق' : 'About the app',
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(s.ar ? 'فكرة التطبيق وأهدافه وأقسامه وتصميمه، مع صور من شاشاته.' : 'The app\'s idea, goals, sections and design (Arabic).', style: const TextStyle(height: 1.7)),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: () => go(context, const AboutAppScreen()),
                icon: const Icon(Icons.picture_as_pdf_rounded),
                label: Text(s.ar ? 'اقرأ تعريف التطبيق' : 'Read about the app'),
              ),
            ]),
          ),
          // أمر المالك (٥ ديسمبر): «اتصل بنا» ببريده
          LabeledCard(
            label: s.ar ? 'اتصل بنا' : 'Contact us',
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(s.ar ? 'لاقتراح أو ملاحظة أو خطأ وجدته، راسلنا على البريد:' : 'For a suggestion, note or error you found, write to us:', style: const TextStyle(height: 1.7)),
              const SizedBox(height: 4),
              SelectableText(AppConfig.contactEmail, textDirection: TextDirection.ltr, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(Brand.green))),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: () async {
                  final ok = await launchUrl(Uri(scheme: 'mailto', path: AppConfig.contactEmail, query: 'subject=${Uri.encodeComponent(AppConfig.nameAr)}'), mode: LaunchMode.externalApplication);
                  if (!ok && context.mounted) {
                    await Clipboard.setData(const ClipboardData(text: AppConfig.contactEmail));
                    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.ar ? 'نُسخ البريد، الصقه في تطبيق البريد' : 'Email copied')));
                  }
                },
                icon: const Icon(Icons.email_rounded),
                label: Text(s.ar ? 'راسلنا بالبريد' : 'Email us'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  await Clipboard.setData(const ClipboardData(text: AppConfig.contactEmail));
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.ar ? 'نُسخ البريد' : 'Email copied')));
                },
                icon: const Icon(Icons.copy_rounded),
                label: Text(s.ar ? 'نسخ البريد' : 'Copy email'),
              ),
            ]),
          ),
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
              Text(s.t('review')),
              const SizedBox(height: 6),
              Text(s.t('privacy')),
            ]),
          ),
        ])),
        ]),
      ),
    );
  }
}
