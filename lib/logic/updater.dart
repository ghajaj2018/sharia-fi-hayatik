import '../config.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'native.dart';
import '../util/arabic.dart' show digits;

/// رقم إصدار هذه النسخة، يضعه البناء التلقائي (--dart-define=APP_BUILD=رقم البناء).
/// صفر يعني نسخة تطوير: لا فحص للتحديث.
const appBuild = int.fromEnvironment('APP_BUILD');

/// رقم الإصدار الذي يعرفه المستخدم (الإصدار 5، 6، …) من ملف release.txt عند البناء.
const appRelease = int.fromEnvironment('APP_RELEASE');

/// رقم الإصدار من وسم مثل v5.40 (الإصدار 5، البناء 40). الوسوم القديمة v1.0.N ليس فيها رقم إصدار.
int? releaseOfTag(String tag) {
  final m = RegExp(r'^v(\d+)\.(\d+)$').firstMatch(tag.trim());
  return m == null ? null : int.parse(m.group(1)!);
}

/// «الإصدار 5» أو رقم البناء للنسخ القديمة.
String releaseLabel(int? release, int? build, bool ar) => release != null && release > 0
    ? (ar ? 'الإصدار ${digits(release, true)}' : 'Release $release')
    : (ar ? 'رقم $build' : '#$build');
const _latestPage = 'https://github.com/ghajaj2018/sharia-fi-hayatik/releases/latest';
const _pkg = 'org.waqf.sharia_fi_hayatik';

/// رابط ثابت يحمّل دائماً أحدث نسخة من التطبيق (يصلح للمشاركة).
String downloadLink() => 'https://github.com/ghajaj2018/sharia-fi-hayatik/releases/latest/download/${apkNameFor(Platform.version)}';

/// رقم الإصدار من وسم مثل v1.0.17، أو null.
int? buildOfTag(String tag) {
  final m = RegExp(r'(\d+)$').firstMatch(tag.trim());
  return m == null ? null : int.parse(m.group(1)!);
}

/// اسم ملف التطبيق المناسب لمعالج الهاتف: الحديثة (arm64) أو القديمة (arm 32).
String apkNameFor(String platformVersion) => Flavor.lite
    ? 'sharia-fi-hayatik-old-phones.apk' // الخفيفة تبقى خفيفة
    : platformVersion.contains('"android_arm"')
        ? 'sharia-fi-hayatik-32bit.apk' // الكاملة على هاتف 32-بت تبقى كاملة
        : 'sharia-fi-hayatik.apk';

/// عند فتح التطبيق: إن صدر إصدار أحدث في صفحة الإصدارات، تظهر رسالة «تحديث جديد متاح»
/// وزر «تحديث الآن» يحمّل الملف المناسب، فيثبّته المستخدم فوق النسخة الحالية وتبقى بياناته.
class Updater {
  static bool _checked = false;

  /// manual: من زر «البحث عن تحديث» في الإعدادات، فيُخبَر المستخدم بالنتيجة دائماً.
  static Future<void> check(BuildContext context, {required bool ar, bool manual = false}) async {
    if (!manual && (_checked || appBuild == 0 || !Platform.isAndroid)) return;
    _checked = true;
    void say(String a, String e) {
      if (manual && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ar ? a : e), duration: const Duration(seconds: 5)));
      }
    }
    try {
      // صفحة «أحدث إصدار» تحوّل إلى وسم الإصدار (…/releases/tag/v1.0.N)، بلا حدود استعمال كواجهة GitHub البرمجية
      final req = http.Request('GET', Uri.parse(_latestPage))..followRedirects = false;
      final r = await http.Client().send(req).timeout(const Duration(seconds: 10));
      final loc = r.headers['location'] ?? '';
      final tag = loc.split('/').last;
      final latest = buildOfTag(tag);
      final latestRel = releaseOfTag(tag);
      if (latest == null) { say('تعذّر الفحص الآن، حاول لاحقاً.', 'Could not check now; try later.'); return; }
      if (latest <= appBuild) { say('لديك أحدث إصدار ✓', 'You have the latest version ✓'); return; }
      final url = downloadLink();
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(ar ? 'تحديث جديد متاح' : 'Update available'),
          content: Text(ar
              ? 'صدر ${releaseLabel(latestRel, latest, true)} الجديد من التطبيق، ونسختك ${releaseLabel(appRelease, appBuild, true)}.\nاضغط «تحديث الآن»: يُنزَّل ${releaseLabel(latestRel, latest, true)} داخل التطبيق، ثم تظهر نافذة التثبيت فاضغط «تحديث». تبقى إعداداتك ومحفوظاتك كما هي.'
              : 'A new version (${releaseLabel(latestRel, latest, false)}) is available; you have ${releaseLabel(appRelease, appBuild, false)}.\nTap “Update now”: it downloads inside the app, then the installer opens; tap “Update”. Your settings and saved items stay.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: Text(ar ? 'لاحقاً' : 'Later')),
            FilledButton(
              onPressed: () {
                Navigator.pop(c);
                install(context, ar: ar, tag: tag, release: latestRel, fallbackUrl: url);
              },
              child: Text(ar ? 'تحديث الآن' : 'Update now'),
            ),
          ],
        ),
      );
    } catch (_) {
      // لا اتصال: لا شيء عند الفحص التلقائي، ويُفحص في المرة القادمة.
      say('لا يوجد اتصال بالإنترنت.', 'No internet connection.');
    }
  }

  /// تحميل أحدث نسخة في المتصفح (احتياط).
  static Future<void> download() => launchUrl(Uri.parse(downloadLink()), mode: LaunchMode.externalApplication);

  /// أمر المالك (٦ ديسمبر): تنزيل أحدث إصدار داخل التطبيق برقمه، ثم فتح نافذة التثبيت مباشرة.
  /// يُنزَّل ملف الوسم نفسه (…/releases/download/v27.92/…) فيطابق الرقمُ المعروضُ الملفَّ المثبَّت.
  static Future<void> install(BuildContext context, {required bool ar, required String tag, required int? release, required String fallbackUrl}) async {
    final label = releaseLabel(release, buildOfTag(tag), ar);
    if (!Platform.isAndroid || !NativeBridge.supported) {
      await launchUrl(Uri.parse(fallbackUrl), mode: LaunchMode.externalApplication);
      return;
    }
    // إذن «السماح من هذا المصدر» مرة واحدة
    if (!await NativeBridge.canInstall()) {
      if (!context.mounted) return;
      final go = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(ar ? 'إذن تثبيت التحديثات' : 'Allow updates'),
          content: Text(ar
              ? 'ليثبّت التطبيق $label بنفسه يحتاج إذناً مرة واحدة: اضغط «اسمح»، ثم فعّل «السماح من هذا المصدر»، وارجع إلى التطبيق واضغط «تحديث الآن» مرة أخرى.'
              : 'To install $label the app needs a one-time permission: tap “Allow”, enable “Allow from this source”, then come back and tap “Update now” again.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(ar ? 'لاحقاً' : 'Later')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(ar ? 'اسمح' : 'Allow')),
          ],
        ),
      );
      if (go == true) await NativeBridge.installPermission();
      return;
    }
    if (!context.mounted) return;
    final progress = ValueNotifier<double>(0);
    final cancel = ValueNotifier<bool>(false);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        title: Text(ar ? 'تنزيل $label' : 'Downloading $label'),
        content: ValueListenableBuilder<double>(
          valueListenable: progress,
          builder: (_, v, __) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            LinearProgressIndicator(value: v > 0 ? v : null),
            const SizedBox(height: 10),
            Text(v > 0 ? (ar ? '${digits((v * 100).round(), true)}٪' : '${(v * 100).round()}%') : (ar ? 'جارٍ البدء…' : 'Starting…'), textAlign: TextAlign.center),
          ]),
        ),
        actions: [TextButton(onPressed: () { cancel.value = true; Navigator.pop(c); }, child: Text(ar ? 'إلغاء' : 'Cancel'))],
      ),
    );
    final apk = apkNameFor(Platform.version);
    final url = 'https://github.com/ghajaj2018/sharia-fi-hayatik/releases/download/$tag/$apk';
    String? path;
    final client = http.Client();
    try {
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/update-$tag.apk');
      final r = await client.send(http.Request('GET', Uri.parse(url))).timeout(const Duration(seconds: 30));
      if (r.statusCode != 200) throw Exception('HTTP ${r.statusCode}');
      final total = r.contentLength ?? 0;
      final sink = f.openWrite();
      var got = 0;
      await for (final chunk in r.stream) {
        if (cancel.value) break;
        sink.add(chunk);
        got += chunk.length;
        // تحديث الشريط عند كل ١٪ فقط، حتى تبقى الشاشة خفيفة ويستجيب زر «إلغاء» فوراً
        if (total > 0 && got / total - progress.value >= .01) progress.value = got / total;
      }
      await sink.close();
      if (!cancel.value && (total == 0 || got == total)) path = f.path;
    } catch (_) {
      path = null;
    } finally {
      client.close();
    }
    if (cancel.value) return;
    if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
    if (path != null && await NativeBridge.installApk(path)) return; // تظهر نافذة التثبيت من أندرويد
    if (!context.mounted) return;
    toast(context, ar ? 'تعذّر التنزيل داخل التطبيق؛ يُفتح التحميل في المتصفح.' : 'In-app download failed; opening the browser.');
    await launchUrl(Uri.parse(fallbackUrl), mode: LaunchMode.externalApplication);
  }

  /// زر «تحميل أحدث نسخة وتثبيتها» في الإعدادات: يجد أحدث إصدار ثم يثبّته برقمه.
  static Future<void> installLatest(BuildContext context, {required bool ar}) async {
    try {
      final req = http.Request('GET', Uri.parse(_latestPage))..followRedirects = false;
      final r = await http.Client().send(req).timeout(const Duration(seconds: 10));
      final tag = (r.headers['location'] ?? '').split('/').last;
      if (buildOfTag(tag) == null) throw Exception('no tag');
      if (!context.mounted) return;
      await install(context, ar: ar, tag: tag, release: releaseOfTag(tag), fallbackUrl: downloadLink());
    } catch (_) {
      if (context.mounted) toast(context, ar ? 'لا يوجد اتصال بالإنترنت.' : 'No internet connection.');
    }
  }

  /// نسخ رابط التحميل لمشاركته مع الآخرين.
  static Future<void> copyLink(BuildContext context, {required bool ar}) async {
    await Clipboard.setData(ClipboardData(text: downloadLink()));
    if (context.mounted) toast(context, ar ? 'نُسخ رابط التحميل، الصقه لمن تريد.' : 'Download link copied.');
  }

  /// إزالة تثبيت التطبيق بعد التأكيد: يفتح نافذة الإزالة في أندرويد، والقرار الأخير للمستخدم.
  static Future<void> uninstall(BuildContext context, {required bool ar}) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(ar ? 'إزالة تثبيت التطبيق' : 'Uninstall the app'),
        content: Text(ar
            ? 'ستُحذف من هاتفك النسخة المثبّتة وإعداداتك ومحفوظاتك فيه. هل تريد المتابعة؟'
            : 'The installed app and its settings and saved items will be removed from your phone. Continue?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(ar ? 'إلغاء' : 'Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.pop(c, true),
            child: Text(ar ? 'إزالة' : 'Uninstall'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await const AndroidIntent(action: 'android.intent.action.DELETE', data: 'package:$_pkg').launch();
    } catch (_) {
      // احتياط: صفحة معلومات التطبيق في الإعدادات، وفيها زر «إلغاء التثبيت».
      await const AndroidIntent(action: 'android.settings.APPLICATION_DETAILS_SETTINGS', data: 'package:$_pkg').launch();
    }
  }
}
