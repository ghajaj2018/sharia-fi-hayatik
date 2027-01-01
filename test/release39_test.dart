import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/logic/tafsir_search.dart';

/// الإصدار ٣٩ — ملاحظات المالك على قائمة القرآن (١٠ ديسمبر).
void main() {
  test('العلامة المرجعية وعلامة التوقف تفتحان المصحف على الآية نفسها', () {
    final b = File('lib/screens/bookmarks.dart').readAsStringSync();
    expect(b.contains('MushafScreen(page: page, focus: (surah, ayah))'), isTrue);
    expect(b.contains(r'_open(stop.$3, stop.$1, stop.$2)'), isTrue);
    expect(b.contains(r'_open(b.$3, b.$1, b.$2)'), isTrue);
  });

  test('أول بحث في تفسير الشيخ وحيد سريع: الملفات تُفكّ داخل خيط البحث', () {
    final bytes = File('assets/manar/020.json').readAsBytesSync();
    final r = searchBodies({'q': normQuery('وقل رب زدني علما'), 'manar': true, 'bodies': [bytes], 'surahs': [20]});
    expect(r[0], 1);
    expect([r[1], r[2]], [20, 114]);
    final logic = File('lib/logic/tafsir_search.dart').readAsStringSync();
    expect(logic.contains("rootBundle.load('assets/manar/"), isTrue);
    expect(logic.contains('loadString'), isFalse);
    expect(logic.contains('store.keys()'), isTrue);
    expect(jsonDecode(utf8.decode(bytes))['s'], 20);
  });

  test('تفسير الشيخ وحيد يُفتح للقراءة من قائمة التفاسير مثل غيره', () {
    final e = File('lib/screens/extra_texts.dart').readAsStringSync();
    expect(e.contains('onTap: () => go(context, const ManarReaderScreen())'), isTrue);
    expect(e.contains('class ManarSurahScreen'), isTrue);
    expect(e.contains("_head('خلاصة التفسير'"), isTrue);
    expect(e.contains("_head('رسالة الآية إليك'"), isTrue);
    expect(e.contains("'مقدمة التفسير'"), isTrue);
    expect(File('lib/data/manar.dart').readAsStringSync().contains('static List<AyahTafsir> units(int s)'), isTrue);
  });

  test('«أحزاب القرآن» و«المفضلة» في قائمة المصحف', () {
    final m = File('lib/screens/quran_menu.dart').readAsStringSync();
    expect(m.indexOf("'الأجزاء'") < m.indexOf("'أحزاب القرآن'"), isTrue);
    expect(m.indexOf("'العلامة المرجعية'") < m.indexOf("'المفضلة'"), isTrue);
    expect(m.contains('class HizbScreen'), isTrue);
    expect(m.contains('class QuranFavoritesScreen'), isTrue);
    expect(m.contains('MushafScreen(page: startPageOf(su), focus: (su, a))'), isTrue);
  });

  test('صفحات الأحزاب الستين: الحزب الفردي أول الجزء، والصفحات متزايدة', () {
    final src = File('lib/logic/mushaf.dart').readAsStringSync();
    List<int> nums(String name) {
      final i = src.indexOf('const $name = <int>[');
      return RegExp(r'\d+').allMatches(src.substring(src.indexOf('[', i), src.indexOf('];', i))).map((m) => int.parse(m[0]!)).toList();
    }

    final h = nums('hizbStartPage'), j = nums('juzStartPage');
    expect(h.length, 60);
    for (var i = 0; i < 30; i++) {
      expect(h[2 * i], j[i]);
    }
    for (var i = 1; i < 60; i++) {
      expect(h[i] > h[i - 1], isTrue);
    }
    expect(h[11], 112); // المائدة ٢٧
  });

  test('القائمة العامة: زر في الركن الأيسر، والأقسام تتفرّع، وفيها الإعدادات', () {
    final g = File('lib/screens/general_menu.dart').readAsStringSync();
    for (final w in ['القرآن الكريم', 'الأحاديث النبوية', 'صحيح الآداب الإسلامية', 'بداية المتفقه', 'الصلاة', 'الذكر والدعاء', 'تعلّم', 'مكتبتي', 'الإعدادات']) {
      expect(g.contains("'$w'"), isTrue, reason: w);
    }
    expect(g.contains("'أحزاب القرآن'") && g.contains("'البحث في كل التفاسير'"), isTrue);
    expect(g.contains('alignment: Alignment.centerLeft'), isTrue); // تُفتح من اليسار
    final h = File('lib/screens/home.dart').readAsStringSync();
    expect(h.contains('GeneralMenuButton(size:'), isTrue);
    // النصف العلوي كما هو: الجرس والبحث والملف الشخصي باقية
    // أمر المالك ٢٥ ديسمبر: الجرس والبحث صارا زرّين في صف واحد مع القائمة وزر اللغة
    expect(h.contains("tip: s.t('notif')"), isTrue);
    expect(h.contains("tip: s.t('search')"), isTrue);
  });

  test('القائمة العامة: زر في الركن الأيسر، والأقسام تتفرّع', () {
    final g = File('lib/screens/general_menu.dart').readAsStringSync();
    for (final w in ['القرآن الكريم', 'الأحاديث النبوية', 'صحيح الآداب الإسلامية', 'الصلاة', 'الذكر والدعاء', 'تعلّم', 'مكتبتي', 'الإعدادات']) {
      expect(g.contains("'$w', ["), isTrue, reason: w);
    }
    expect(g.contains("'البحث الذكي', const [], open:"), isTrue); // يُفتح مباشرة
    expect(g.contains("'بداية المتفقه', const [], open:"), isTrue); // طلب الشيخ ١ يناير ٢٠٢٧: يفتح النسخة التفاعلية مباشرة
    for (final w in ['أحزاب القرآن', 'البحث في كل التفاسير', 'الكتب الستة', 'المساجد القريبة', 'حاسبة الزكاة']) {
      expect(g.contains("'$w'"), isTrue, reason: w);
    }
    expect(g.contains('Alignment.centerLeft'), isTrue); // تُفتح من اليسار
    final home = File('lib/screens/home.dart').readAsStringSync();
    expect(home.contains('GeneralMenuButton(size:'), isTrue);
    expect(home.contains("tip: s.t('notif')"), isTrue); // الجرس والبحث باقيان
  });
}
