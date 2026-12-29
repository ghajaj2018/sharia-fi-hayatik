import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('خادم قاف الدائم (أمر الشيخ وحيد ٢٩ ديسمبر: الخيار ب ونقل البحث إلى خادم)', () {
    final w = File('tools/turath-worker/worker.js').readAsStringSync();
    expect(w.contains('env.QAF_API_KEY'), isTrue);
    expect(RegExp(r'qaf_[A-Za-z0-9]{8,}').hasMatch(w), isFalse); // لا مفتاح سري في الشيفرة
    expect(w.contains("'/turath/status'"), isTrue);
    expect(w.contains('bookIds'), isFalse); // مكتبة قاف كلها بلا قائمة
    final t = File('lib/logic/turath.dart').readAsStringSync();
    expect(t.contains('turath-url/turath.json'), isTrue);
    expect(t.indexOf('await permanent()') < t.indexOf('await SmartServer.url()'), isTrue);
    // مغلق للعامة حتى يأذن الشيخ (الضابط السادس)
    expect(t.contains('static bool _permOpen = false;'), isTrue);
    expect(t.contains('if (!_permOpen) return const TurathResult([], closed);'), isTrue);
  });
}
