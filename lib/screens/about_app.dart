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
