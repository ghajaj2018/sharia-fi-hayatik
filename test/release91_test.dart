import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('أمر المالك ٢ يناير ٢٠٢٧ ٧:٥٤ ص: صورة الشيخ على قناة الفتاوى', () {
    expect(File('assets/channels/fatawa_banner.jpg').existsSync(), isTrue);
    final s = File('lib/screens/waheed_channels.dart').readAsStringSync();
    expect(File('assets/channels/fatawa.jpg').existsSync(), isTrue);
    expect(s.contains("const waheedPhoto = 'assets/channels/fatawa.jpg'"), isTrue);
    // ثم ٨:٠١ ص: كل القنوات بالشكل نفسه ولكل قناة شعارها
    // ثم ٨:٠٤ ص: صورة الشيخ على كل قناة، وصفّان متقابلان
    expect(s.contains('[for (final c in waheedChannels) _ChannelPageCard(c)]'), isTrue);
    expect(s.contains('crossAxisCount: 2'), isTrue);
    expect(s.contains('AssetImage(waheedPhoto)'), isTrue);
    // ١٠:٥٦ ص: يكبر المحتوى مع البطاقة على الشاشات الواسعة
    expect(s.contains('final bh = at(52, .42)'), isTrue);
    // ثم ١٠:٥٥ ص: العنوان والشعار والصورة تكبر مع عرض البطاقة
    expect(s.contains('final bh = w * .34;'), isTrue);
    // ثم ٧:٥٧ ص: بطاقة عريضة كصفحة القناة الرسمية، بلا اللون الأحمر
    expect(File('assets/channels/fatawa_banner.jpg').existsSync(), isTrue);
    expect(s.contains("'@fatawabaly'),"), isTrue);
    // ثم ٨:١١ ص: لافتة لكل قناة مثل لافتة الفتاوى
    for (final k in ['youtube', 'site', 'facebook', 'telegram', 'twitter', 'instagram', 'soundcloud']) {
      expect(File('assets/channels/${k}_banner.jpg').existsSync(), isTrue, reason: k);
    }
    expect(File('pubspec.yaml').readAsStringSync().contains('- assets/channels/'), isTrue);
  });
}
