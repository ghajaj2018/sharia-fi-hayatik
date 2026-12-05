import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// الإصدار ٢٦: سطر الإشراف (أمر المالك)، وربط «البحث الذكي» بخادم اللابتوب (المرحلة الثالثة).
void main() {
  test('سطر الإشراف: «تحت إشراف الشيخ وحيد بالي» بالعربية والإنجليزية', () {
    final s = File('lib/l10n.dart').readAsStringSync();
    expect(s.contains('تحت إشراف الشيخ وحيد بالي'), isTrue);
    expect(s.contains('Under the supervision of Sheikh Waheed Bali'), isTrue);
    expect(s.contains('تحت إشراف وحيد بالي'), isFalse);
    expect(s.contains('وقفٌ لله تعالى وصدقة جارية'), isTrue);
  });

  test('عنوان الخادم يُقرأ من فرع server-url، والبحث يعمل دونه', () {
    final s = File('lib/logic/smart_server.dart').readAsStringSync();
    expect(s.contains('raw.githubusercontent.com/ghajaj2018/sharia-fi-hayatik/server-url/server.json'), isTrue);
    expect(s.contains("startsWith('https://')"), isTrue);
    final ui = File('lib/screens/smart_search.dart').readAsStringSync();
    expect(ui.contains('SmartServer.url()'), isTrue);
    expect(ui.contains('الجواب من مكتبة التطبيق'), isTrue);
    expect(ui.contains('لا تكتب اسمك أو معلومات شخصية'), isTrue);
  });
}
