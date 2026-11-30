import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

/// رقم إصدار هذه النسخة، يضعه البناء التلقائي (--dart-define=APP_BUILD=رقم البناء).
/// صفر يعني نسخة تطوير: لا فحص للتحديث.
const appBuild = int.fromEnvironment('APP_BUILD');
const _releases = 'https://api.github.com/repos/ghajaj2018/sharia-fi-hayatik/releases?per_page=1';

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

  static Future<void> check(BuildContext context, {required bool ar}) async {
    if (_checked || appBuild == 0 || !Platform.isAndroid) return;
    _checked = true;
    try {
      final r = await http
          .get(Uri.parse(_releases), headers: {'Accept': 'application/vnd.github+json'})
          .timeout(const Duration(seconds: 10));
      if (r.statusCode != 200) return;
      final list = jsonDecode(r.body) as List;
      if (list.isEmpty) return;
      final rel = list.first as Map<String, dynamic>;
      final latest = buildOfTag(rel['tag_name'] as String? ?? '');
      if (latest == null || latest <= appBuild) return;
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
      // لا اتصال أو خطأ في الشبكة: لا شيء، ويُفحص في المرة القادمة.
    }
  }
}
