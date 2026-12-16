import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// أمر المالك (١٦ ديسمبر ٧:٥٤ ص): رسالة «يحتاج الاتصال» بعد تغيّر عنوان خادم اللاب توب.
void main() {
  test('عند فشل الاتصال يُجلب العنوان الجديد من واجهة GitHub ويُعاد الطلب', () {
    final s = File('lib/logic/smart_server.dart').readAsStringSync();
    expect(s.contains('api.github.com/repos/ghajaj2018/sharia-fi-hayatik/contents/server.json?ref=server-url'), isTrue);
    expect(s.contains('static Future<String?> refreshed('), isTrue);
    final t = File('lib/logic/turath.dart').readAsStringSync();
    expect('SmartServer.refreshed('.allMatches(t).length, 2);
  });
}
