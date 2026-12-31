import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('أمر ٢٨ ديسمبر ٨:٠٩ م: قائمة «الأذان والتنبيهات»، والإيقاف بقلب الهاتف أو تحريكه', () {
    final ui = File('lib/screens/adhan_adhkar.dart').readAsStringSync();
    for (final w in ['الأذان والتنبيهات', 'الإشعار المستمر', 'التحويل إلى الصامت بعد الأذان', 'الأذان في الوضع الصامت', 'التنبيهات والتذكير في الوضع الصامت', 'اهتزاز مع الأذان', 'مستوى صوت الأذان', 'رنّة الشيخ وحيد مع التنبيهات', 'تشغيل الشاشة أثناء الأذان', 'إيقاف الأذان عند قلب الهاتف', 'إيقاف الأذان عند تحريك الهاتف']) {
      expect(ui.contains(w), isTrue, reason: w);
    }
    final l = File('lib/logic/adhan.dart').readAsStringSync();
    for (final w in ["'flip': _flip", "'shake': _shake", "'wake': _wake", "'alarm': _remSilent"]) {
      expect(l.contains(w), isTrue, reason: w);
    }
    final k = File('android_extra/kotlin/AdhanPlayer.kt').readAsStringSync();
    for (final w in ['TYPE_ACCELEROMETER', 'ACTION_SCREEN_OFF', 'ACQUIRE_CAUSES_WAKEUP', 'unwatch()']) {
      expect(k.contains(w), isTrue, reason: w);
    }
  });
}
