import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('قنوات الشيخ وحيد الرسمية (أمر المالك ٢٦ ديسمبر ٧:٥٦ ص)', () {
    final c = File('lib/screens/waheed_channels.dart').readAsStringSync();
    for (final u in [
      'https://wahedbaly.com/',
      'https://www.youtube.com/c/wahidbaly',
      'https://www.youtube.com/@fatawabaly',
      'https://www.facebook.com/Wahidbaly',
      'https://t.me/wahidbaly',
      'https://twitter.com/wahidbaly',
      'https://www.instagram.com/wahidbaly',
      'https://m.soundcloud.com/wahidbaly',
    ]) {
      expect(c.contains(u), isTrue, reason: u);
    }
    expect(c.contains('plus.google.com'), isFalse);
    expect(c.indexOf('@fatawabaly') > c.indexOf('youtube.com/c/wahidbaly') && c.indexOf('@fatawabaly') < c.indexOf('wahedbaly.com'), isTrue, reason: 'قناة الفتاوى بجانب يوتيوب في الصف الأول');
    // أمر المالك (١ يناير ٢٠٢٧ ١٠:١٦ م): حُذف البث المباشر واسأل الشيخ وسطر «أرسلها الشيخ بنفسه»
    for (final x in ['mixlr.com', 'ask.fm', 'أرسلها الشيخ بنفسه']) {
      expect(c.contains(x), isFalse, reason: x);
    }
    expect(File('lib/screens/books.dart').readAsStringSync().contains('WaheedChannelsButton()'), isTrue);
    expect(File('lib/screens/tools.dart').readAsStringSync().contains('WaheedChannelsScreen()'), isTrue);
  });

  test('مؤشر قراءة الآيات مع التمرير (أمر المالك ٢٦ ديسمبر ٨:٢٨ ص)', () {
    final m = File('lib/screens/mushaf_scroll.dart').readAsStringSync();
    for (final k in ['_updatePointer', 'مؤشر قراءة الآيات', 'scrollPointerY', 'إخفاء المؤشر', 'onVerticalDragUpdate', 'highlight: _pointer && p == _hp ? _hk : null', "' · الآية '".replaceAll("'", '')]) {
      expect(m.contains(k), isTrue, reason: k);
    }
  });
  test('سهمان على طرفي شريط الخطوط والألوان والبراويز (أمر المالك ٢٦ ديسمبر ١١:٠٥ ص)', () {
    final m = File('lib/screens/dawah_cards.dart').readAsStringSync();
    for (final k in ['class ArrowStrip', 'chevron_right_rounded', 'chevron_left_rounded', "'التالي'", "'السابق'", 'ArrowStrip(key: ValueKey(_tool)']) {
      expect(m.contains(k), isTrue, reason: k);
    }
  });
}
