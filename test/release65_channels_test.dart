import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('قنوات الشيخ وحيد الرسمية (أمر المالك ٢٦ ديسمبر ٧:٥٦ ص)', () {
    final c = File('lib/screens/waheed_channels.dart').readAsStringSync();
    for (final u in [
      'https://www.youtube.com/c/wahidbaly',
      'https://www.facebook.com/Wahidbaly',
      'https://t.me/wahidbaly',
      'https://twitter.com/wahidbaly',
      'https://www.instagram.com/wahidbaly',
      'https://m.soundcloud.com/wahidbaly',
      'https://mixlr.com/wahidbaly',
      'https://ask.fm/waheedbaly',
    ]) {
      expect(c.contains(u), isTrue, reason: u);
    }
    expect(c.contains('plus.google.com'), isFalse);
    expect(File('lib/screens/books.dart').readAsStringSync().contains('WaheedChannelsButton()'), isTrue);
    expect(File('lib/screens/tools.dart').readAsStringSync().contains('WaheedChannelsScreen()'), isTrue);
  });
}
