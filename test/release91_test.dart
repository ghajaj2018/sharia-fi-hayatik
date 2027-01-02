import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('أمر المالك ٢ يناير ٢٠٢٧ ٧:٥٤ ص: صورة الشيخ على قناة الفتاوى', () {
    expect(File('assets/channels/fatawa_banner.jpg').existsSync(), isTrue);
    final s = File('lib/screens/waheed_channels.dart').readAsStringSync();
    expect(File('assets/channels/fatawa.jpg').existsSync(), isTrue);
    expect(s.contains("'https://www.youtube.com/@fatawabaly': 'assets/channels/fatawa.jpg'"), isTrue);
    // ثم ٨:٠١ ص: كل القنوات بالشكل نفسه ولكل قناة شعارها
    expect(s.contains('for (final c in waheedChannels) _ChannelPageCard(c)'), isTrue);
    expect(s.contains('GridView'), isFalse);
    // ثم ٧:٥٧ ص: بطاقة عريضة كصفحة القناة الرسمية، بلا اللون الأحمر
    expect(File('assets/channels/fatawa_banner.jpg').existsSync(), isTrue);
    expect(s.contains("'@fatawabaly'),"), isTrue);
    expect(File('pubspec.yaml').readAsStringSync().contains('- assets/channels/'), isTrue);
  });
}
