import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/logic/adhan.dart';

void main() {
  test('أمر ٢٨ ديسمبر ٥:٢٣ م: التنبيهات المنطوقة بالفصحى مشكولة، وبصوت رجل من محرك جوجل', () {
    expect(Adhan.fusha('الآن حان وقت صلاة الظهر'), 'الآنَ حانَ وَقْتُ صَلاةِ الظُّهْرِ');
    expect(Adhan.fusha('الآن حان وقت قراءة سورة الكهف'), 'الآنَ حانَ وَقْتُ قِراءَةِ سُورَةِ الكَهْفِ');
    expect(Adhan.preSay(10, 'العصر'), 'بَقِيَ عَشْرُ دَقائِقَ عَلى أَذانِ العَصْرِ');
    expect(Adhan.preSay(15, 'الفجر'), 'بَقِيَ رُبْعُ ساعَةٍ عَلى أَذانِ الفَجْرِ');
    final k = File('android_extra/kotlin/AdhanPlayer.kt').readAsStringSync();
    expect(k.contains('com.google.android.tts'), isTrue);
    expect(k.contains('ar-xa-x-ard'), isTrue);
    expect(File('android_extra/kotlin/MainActivity.kt').readAsStringSync().contains('AdhanVoice.engine(this)'), isTrue);
  });
}
