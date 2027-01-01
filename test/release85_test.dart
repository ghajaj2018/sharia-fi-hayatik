import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('طلب الشيخ وحيد ١ يناير ٢٠٢٧ ٤:٣٦ م: «صحيح الآداب الإسلامية» نسخة تفاعلية مشكّلة، و«أدلة بداية المتفقه» المنسّقة', () {
    final a = File('assets/books/interactive/adab.html').readAsStringSync();
    expect(a.contains('صحيح الآداب الإسلامية'), isTrue);
    expect(a.contains('googleapis'), isFalse, reason: 'الخطوط من التطبيق لا من الإنترنت');
    expect(a.contains("../../fonts/Amiri-Bold.ttf"), isTrue);
    expect(a.contains('id="toggleSidebar"'), isTrue, reason: 'زر الفهرس الجانبي');
    final b = File('assets/books/interactive/bidaya.html').readAsStringSync();
    expect(b.contains('أدلة بداية المتفقه'), isTrue);
    expect(b.contains('googleapis'), isFalse);
    expect(File('lib/screens/interactive_book.dart').readAsStringSync().contains("adabInteractive = InteractiveBookScreen(id: '27'"), isTrue);
    expect(File('lib/screens/home.dart').readAsStringSync().contains('go(context, adabInteractive)'), isTrue);
    final menu = File('lib/screens/general_menu.dart').readAsStringSync();
    expect(menu.contains('_go(h, adabInteractive)'), isTrue);
    expect(menu.contains("BookIndexScreen(id: '27')"), isTrue, reason: 'الفهرس السابق باقٍ، لا حذف دون أمر');
  });
}
