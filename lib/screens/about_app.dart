import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';
import '../widgets.dart';

/// ملف «تعريف تطبيق الشريعة في حياتك» (فكرته وأهدافه وأقسامه وتصميمه) داخل التطبيق،
/// يُفتح من الإعدادات (أمر المالك ١٣ ديسمبر ٥:٣١ م). الملف مضمَّن فيعمل دون إنترنت.
class AboutAppScreen extends StatelessWidget {
  static const asset = 'assets/docs/about_app.pdf';
  const AboutAppScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      body: Column(children: [
        PageHeader(title: 'تعريف تطبيق الشريعة في حياتك', subtitle: 'الفكرة والأهداف والأقسام والتصميم', icon: Icons.info_outline_rounded, topInset: top),
        Expanded(
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: PdfViewer.asset(asset, params: const PdfViewerParams(backgroundColor: Color(0xFFEDE6D6))),
          ),
        ),
      ]),
    );
  }
}

/// ملف «طريقة تنزيل التطبيق على الهاتف والكمبيوتر» داخل التطبيق، يُفتح من الإعدادات
/// (أمر المالك ٣٠ ديسمبر ٣:٢٢ م). الملف مضمَّن فيعمل دون إنترنت.
class InstallGuideScreen extends StatelessWidget {
  static const asset = 'assets/docs/install_guide.pdf';
  const InstallGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      body: Column(children: [
        PageHeader(title: 'طريقة تنزيل التطبيق', subtitle: 'على الهاتف (أندرويد) وعلى الكمبيوتر (ويندوز)', icon: Icons.install_mobile_rounded, topInset: top),
        Expanded(
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: PdfViewer.asset(asset, params: const PdfViewerParams(backgroundColor: Color(0xFFEDE6D6))),
          ),
        ),
      ]),
    );
  }
}
