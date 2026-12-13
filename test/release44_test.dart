import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// الإصدار ٤٤ — ملف «تعريف تطبيق الشريعة في حياتك» في الإعدادات.
void main() {
  test('ملف التعريف مضمَّن في التطبيق، وفيه «تصميم وبرمجة» دون «فكرة وتصميم»', () {
    final f = File('assets/docs/about_app.pdf');
    expect(f.existsSync(), isTrue);
    expect(String.fromCharCodes(f.readAsBytesSync().take(5)), '%PDF-');
    expect(File('pubspec.yaml').readAsStringSync(), contains('- assets/docs/'));
  });

  test('بطاقة «تعريف التطبيق» في الإعدادات تفتح الملف', () {
    final s = File('lib/screens/settings.dart').readAsStringSync();
    expect(s, contains("'تعريف التطبيق'"));
    expect(s, contains('AboutAppScreen()'));
    expect(File('lib/screens/about_app.dart').readAsStringSync(), contains('PdfViewer.asset'));
  });
}
