import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets.dart';

/// رقم إصدار هذه النسخة، يضعه البناء التلقائي (--dart-define=APP_BUILD=رقم البناء).
/// صفر يعني نسخة تطوير: لا فحص للتحديث.
const appBuild = int.fromEnvironment('APP_BUILD');
const _releases = 'https://api.github.com/repos/ghajaj2018/sharia-fi-hayatik/releases?per_page=1';
const _pkg = 'org.waqf.sharia_fi_hayatik';

/// رابط ثابت يحمّل دائماً أحدث نسخة من التطبيق (يصلح للمشاركة).
String downloadLink() => 'https://github.com/ghajaj2018/sharia-fi-hayatik/releases/latest/download/${apkNameFor(Platform.version)}';

/// رقم الإصدار من وسم مثل v1.0.17، أو null.
int? buildOfTag(String tag) {
  final m = RegExp(r'(\d+)$').firstMatch(tag.trim());
  return m == null ? null : int.parse(m.group(1)!);
}

/// اسم ملف التطبيق المناسب لمعالج الهاتف: الحديثة (arm64) أو القديمة (arm 32).
String apkNameFor(String platformVersion) =>
    platformVersion.contains('"android_arm"') ? 'sharia-fi-hayatik-old-phones.apk' : 'sharia-fi-hayatik.apk';

/// عند فتح التطبيق: إن صدر إصدار أحدث في صفحة الإصدارات، تظهر رسالة «تحديث جديد متاح»
/// وزر «تحديث الآن» يحمّل الملف المناسب، فيثبّته المستخدم فوق النسخة الحالية وتبقى بياناته.
class Updater {
  static bool _checked = false;

  /// manual: من زر «البحث عن تحديث» في الإعدادات، فيُخبَر المستخدم بالنتيجة دائماً.
  static Future<void> check(BuildContext context, {required bool ar, bool manual = false}) async {
    if (!manual && (_checked || appBuild == 0 || !Platform.isAndroid)) return;
    _checked = true;
    void say(String a, String e) {
      if (manual && context.mounted) toast(context, ar ? a : e);
    }
    try {
      final r = await http
          .get(Uri.parse(_releases), headers: {'Accept': 'application/vnd.github+json'})
          .timeout(const Duration(seconds: 10));
      if (r.statusCode != 200) { say('تعذّر الفحص الآن، حاول لاحقاً.', 'Could not check now; try later.'); return; }
      final list = jsonDecode(r.body) as List;
      if (list.isEmpty) return;
      final rel = list.first as Map<String, dynamic>;
      final latest = buildOfTag(rel['tag_name'] as String? ?? '');
      if (latest == null || latest <= appBuild) { say('لديك أحدث إصدار ✓', 'You have the latest version ✓'); return; }
      final want = apkNameFor(Platform.version);
      String url = rel['html_url'] as String;
      for (final a in (rel['assets'] as List).cast<Map<String, dynamic>>()) {
        if (a['name'] == want) url = a['browser_download_url'] as String;
      }
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(ar ? 'تحديث جديد متاح' : 'Update available'),
          content: Text(ar
              ? 'صدر إصدار جديد من التطبيق (رقم $latest)، ونسختك رقم $appBuild.\nاضغط «تحديث الآن» ليُحمَّل الملف، ثم افتحه واضغط «تحديث». تبقى إعداداتك ومحفوظاتك كما هي.'
              : 'A new version ($latest) is available; you have $appBuild.\nTap “Update now” to download it, then open it and tap “Update”. Your settings and saved items stay.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: Text(ar ? 'لاحقاً' : 'Later')),
            FilledButton(
              onPressed: () {
                Navigator.pop(c);
                launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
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

  /// تحميل أحدث نسخة في المتصفح.
  static Future<void> download() => launchUrl(Uri.parse(downloadLink()), mode: LaunchMode.externalApplication);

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
