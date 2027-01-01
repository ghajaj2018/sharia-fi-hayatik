import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('أمر الشيخ وحيد ٢٩ ديسمبر: «بداية المتفقه» نسخة تفاعلية تعمل دون إنترنت', () {
    final h = File('assets/books/interactive/bidaya.html').readAsStringSync();
    expect(h.contains('googleapis'), isFalse, reason: 'الخطوط من التطبيق لا من الإنترنت');
    expect(h.contains("../../fonts/Amiri-Bold.ttf"), isTrue);
    expect(h.contains('id="toggleSidebar"'), isTrue, reason: 'زر الفهرس الجانبي');
    expect(h.replaceAll(RegExp('[\u064B-\u0652]'), '').contains('أقسام المياه'), isTrue);
    for (final f in ['Amiri-Bold.ttf', 'Cairo-Black.ttf', 'NotoNaskhArabic-Bold.ttf']) {
      expect(File('assets/fonts/$f').existsSync(), isTrue, reason: f);
    }
    expect(File('pubspec.yaml').readAsStringSync().contains('assets/books/interactive/'), isTrue);
    expect(File('lib/screens/home.dart').readAsStringSync().contains('go(context, bidayaInteractive)'), isTrue);
  });
}
