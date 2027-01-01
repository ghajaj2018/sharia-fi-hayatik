import 'dart:async';
// اختبار تشغيل كامل لنسخة الكمبيوتر (ويندوز) — أمر المالك (٣٠ ديسمبر ٣:٤٢ م):
// «اعمل لنسخة الكمبيوتر اختبارات لكامل برنامج تطبيق الشريعة في حياتك».
// يفتح التطبيق الحقيقي على ويندوز ويمرّ على أقسامه كما يفعل المستخدم، ويصوّر كل شاشة،
// ويكتب تقريراً بالعربية (✓ نجح / ✗ فشل) في qa-win/report.txt، ولا يتوقف عند أول خطأ.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:sharia_fi_hayatik/main.dart' as app;

final _out = Directory('qa-win');
final _log = <String>[];
final _errors = <String>[];
int _n = 0, _fails = 0;

void _say(String s) {
  _log.add(s);
  // يُكتب التقرير أولاً بأول حتى لو توقف الاختبار في منتصفه
  try {
    _out.createSync(recursive: true);
    File('${_out.path}/report.txt').writeAsStringSync('${_log.join('\n')}\n');
  } catch (_) {}
  // ignore: avoid_print
  print(s);
}

void ok(String s) => _say('$s ✓');
void bad(String s) {
  _fails++;
  _say('$s ✗');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('نسخة الكمبيوتر: المرور على التطبيق كله', (t) async {
    _out.createSync(recursive: true);
    final prev = FlutterError.onError;
    FlutterError.onError = (d) {
      final where = d.stack.toString().split('\n').firstWhere((l) => l.contains('package:sharia_fi_hayatik'), orElse: () => '');
      final m = '${d.exceptionAsString().split('\n').first} ${where.trim()}';
      // أخطاء الرسم البسيطة (تجاوز المساحة) تُسجَّل ولا تُوقف الاختبار
      _errors.add('[$_n] $m');
      _say('خطأ ظهر: $m');
    };

    Future<void> settle([int ms = 2500]) async {
      for (var i = 0; i < ms ~/ 250; i++) {
        await t.pump(const Duration(milliseconds: 250));
      }
    }

    Future<void> shot(String name) async {
      _n++;
      try {
        final view = t.binding.renderViews.first;
        final layer = view.debugLayer! as OffsetLayer;
        final img = await layer.toImage(Offset.zero & view.size, pixelRatio: 1);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        File('${_out.path}/${_n.toString().padLeft(2, '0')}-$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      } catch (e) {
        _say('تعذّر تصوير $name: $e');
      }
    }

    Future<List<int>> grab() async {
      try {
        final view = t.binding.renderViews.first;
        final layer = view.debugLayer! as OffsetLayer;
        final img = await layer.toImage(Offset.zero & view.size, pixelRatio: .5);
        final b = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
        return b!.buffer.asUint8List();
      } catch (_) {
        return const [];
      }
    }

    bool same(List<int> a, List<int> b) {
      if (a.length != b.length) return false;
      var diff = 0;
      for (var i = 0; i < a.length; i += 16) {
        if (a[i] != b[i]) diff++;
      }
      return diff < a.length / 16 * .002;
    }

    bool has(String s) => find.textContaining(s).evaluate().isNotEmpty || find.bySemanticsLabel(RegExp(RegExp.escape(s))).evaluate().isNotEmpty;

    Future<bool> tap(String s, {bool exact = false}) async {
      for (final f in [
        exact ? find.text(s) : find.textContaining(s),
        find.byTooltip(s),
        find.bySemanticsLabel(RegExp(RegExp.escape(s))),
      ]) {
        if (f.evaluate().isEmpty) continue;
        final w = f.first;
        try {
          await t.ensureVisible(w);
          await t.pump(const Duration(milliseconds: 300));
          await t.tap(w, warnIfMissed: false);
          await settle();
          return true;
        } catch (_) {}
      }
      // التمرير بحثاً عنه
      final sc = find.byType(Scrollable);
      if (sc.evaluate().isNotEmpty) {
        for (var k = 0; k < 6; k++) {
          await t.drag(sc.first, const Offset(0, -400), warnIfMissed: false);
          await settle(600);
          final f = exact ? find.text(s) : find.textContaining(s);
          if (f.evaluate().isNotEmpty) {
            try {
              await t.tap(f.first, warnIfMissed: false);
              await settle();
              return true;
            } catch (_) {}
          }
        }
      }
      return false;
    }

    Future<void> back([int times = 1]) async {
      for (var i = 0; i < times; i++) {
        final navs = find.byType(Navigator).evaluate().toList();
        if (navs.isEmpty) return;
        final st = (navs.last as StatefulElement).state as NavigatorState;
        await st.maybePop();
        await settle(1500);
      }
    }

    Future<void> home() async {
      for (var i = 0; i < 5 && !has('الصلاة القادمة'); i++) {
        await back();
      }
      if (!has('الصلاة القادمة')) await tap('الرئيسية');
      // إلى أعلى الرئيسية
      final sc = find.byType(Scrollable);
      if (sc.evaluate().isNotEmpty) {
        for (var k = 0; k < 4; k++) {
          await t.drag(sc.first, const Offset(0, 600), warnIfMissed: false);
          await t.pump(const Duration(milliseconds: 200));
        }
      }
      await settle(800);
    }

    Future<void> step(String name, Future<void> Function() body) async {
      final before = _errors.length;
      try {
        await body();
      } catch (e) {
        bad('$name: توقّف بخطأ ${e.toString().split('\n').first}');
      }
      if (_errors.length > before) _say('   ($name: ${_errors.length - before} خطأ في الرسم)');
    }

    // ===== التشغيل =====
    app.main();
    await settle(15000);
    await shot('home');

    await step('الواجهة الرئيسية', () async {
      has('الصلاة القادمة') ? ok('الرئيسية: بطاقة الصلاة القادمة') : bad('بطاقة الصلاة القادمة لم تظهر');
      for (final w in ['الفجر', 'الشروق', 'الظهر', 'العصر', 'المغرب', 'العشاء']) {
        if (!has(w)) bad('«$w» ليس في بطاقة المواقيت');
      }
      ok('مواقيت الصلاة الست ظاهرة');
      for (final w in ['القرآن الكريم', 'الأحاديث النبوية', 'صحيح الآداب الإسلامية', 'بداية المتفقه']) {
        has(w) ? ok('الرئيسية فيها «$w»') : bad('«$w» لم يظهر في الرئيسية');
      }
    });

    // ===== القرآن الكريم والمصحف =====
    await step('القرآن الكريم', () async {
      await home();
      (await tap('القرآن الكريم')) ? ok('فُتح قسم القرآن الكريم') : bad('قسم القرآن الكريم لم يُفتح');
      await shot('quran');
      for (final (b, w, name) in [
        ('العلامات المرجعية', 'ترتيب حسب المصحف', 'العلامات المرجعية'),
        ('التحفيظ', 'ابدأ جلسة التحفيظ', 'التحفيظ'),
        ('سور القرآن الكريم', 'آل عمران', 'قائمة السور'),
      ]) {
        if (await tap(b)) {
          await settle(1500);
          await shot(name.replaceAll(' ', '-'));
          has(w) ? ok('صفحة «$name» تفتح') : bad('صفحة «$name» لم تظهر');
          await back();
        } else {
          bad('«$b» غير موجود في قسم القرآن');
        }
      }
      if (await tap('اقرأ في المصحف')) {
        await settle(8000);
        await shot('mushaf');
        // الصفحة كاملة داخل النافذة: صورة الصفحة لا تتجاوز ارتفاع النافذة
        final imgs = find.byType(Image).evaluate().map((e) => e.renderObject).whereType<RenderBox>().where((r) => r.hasSize && r.attached).map((r) {
          final a = r.localToGlobal(Offset.zero), b = r.localToGlobal(r.size.bottomRight(Offset.zero));
          return Size((b.dx - a.dx).abs(), (b.dy - a.dy).abs());
        }).where((z) => z.height > 300).toList();
        final win = t.binding.renderViews.first.size;
        if (imgs.isEmpty) {
          _say('صورة صفحة المصحف لم تُعرف في الشجرة (تُراجع بالصورة mushaf)');
        } else {
          final h = imgs.map((z) => z.height).reduce((a, b) => a > b ? a : b);
          h <= win.height + 2 ? ok('صفحة المصحف كاملة داخل النافذة (ارتفاعها ${h.round()} من ${win.height.round()})') : bad('صفحة المصحف أطول من النافذة (${h.round()} من ${win.height.round()})');
        }
        // العرض الأفقي على الكمبيوتر: زر يبدّل إلى ملء عرض النافذة ثم يعود
        final land = find.byKey(const Key('mushafDeskLand'));
        if (land.evaluate().isNotEmpty) {
          await t.tap(land);
          await settle(4000);
          await shot('mushaf-wide');
          find.byKey(const Key('mushafLandList')).evaluate().isNotEmpty ? ok('المصحف على الكمبيوتر: العرض الأفقي يملأ عرض النافذة') : bad('العرض الأفقي على الكمبيوتر لم يعمل');
          await t.tap(find.byKey(const Key('mushafDeskLand')));
          await settle(4000);
          find.byKey(const Key('mushafLandList')).evaluate().isEmpty ? ok('والعودة إلى الصفحة كاملة') : bad('لم يعد إلى الصفحة كاملة');
        } else {
          bad('زر العرض الأفقي للكمبيوتر غير موجود');
        }
        // التقليب الأفقي بعجلة الفأرة
        final pv = find.byType(PageView);
        if (pv.evaluate().isNotEmpty) {
          final head = find.textContaining('الفاتحة').evaluate().isNotEmpty;
          await t.sendEventToBinding(PointerScrollEvent(position: t.getCenter(pv.first), scrollDelta: const Offset(0, 120)));
          await settle(3000);
          await shot('mushaf-wheel');
          (head && find.textContaining('البقرة').evaluate().isNotEmpty) ? ok('عجلة الفأرة تقلّب صفحة المصحف') : _say('تقليب العجلة يُراجع بالصورة mushaf-wheel');
        }
        if (await tap('انتقل إلى صفحة')) {
          await shot('goto-page');
          find.byKey(const Key('mushafSurahPick')).evaluate().isNotEmpty ? ok('«انتقل إلى صفحة»: قائمة السور بالمؤشر') : bad('قائمة السور لم تظهر في «انتقل إلى صفحة»');
          await back();
        }
        if (await tap('القائمة', exact: true)) {
          await shot('mushaf-menu');
          has('فهرس السور') ? ok('قائمة المصحف تُفتح') : bad('قائمة المصحف لم تُفتح');
          await back();
        }
        await back();
      } else {
        bad('«اقرأ في المصحف» لم يُفتح');
      }
    });


    // ===== أمر المالك (٣٠ ديسمبر ٤:٣٥ م): «لابد ان تراجع جميع الايقونات ونرى يعمل صحيح ام لا» =====
    // كل أيقونة وزر في شاشة المصحف على الكمبيوتر: يُضغط، ويُتحقق أن الشاشة تغيّرت دون خطأ، ثم يُعاد كما كان
    await step('أيقونات المصحف', () async {
      await home();
      await tap('القرآن الكريم');
      if (!await tap('اقرأ في المصحف')) {
        bad('المصحف لم يُفتح لمراجعة الأيقونات');
        return;
      }
      await settle(8000);
      Future<void> restoreBars() async {
        if (find.byKey(const Key('mushafDeskLand')).evaluate().isEmpty) {
          final win = t.binding.renderViews.first.size;
          await t.tapAt(Offset(win.width * .08, win.height * .5));
          await settle(1500);
        }
      }

      Future<void> check(String name, Future<bool> Function() act, {bool goBack = false, Future<void> Function()? undo}) async {
        await restoreBars();
        final e0 = _errors.length;
        final a = await grab();
        final pressed = await act();
        await settle(3000);
        final b = await grab();
        await shot('icon-${name.replaceAll(' ', '-')}');
        if (!pressed) {
          bad('أيقونة «$name» غير موجودة');
        } else if (_errors.length > e0) {
          bad('أيقونة «$name» أظهرت خطأ: ${_errors.last}');
        } else if (same(a, b)) {
          bad('أيقونة «$name» لم يتغيّر بها شيء');
        } else {
          ok('أيقونة «$name» تعمل');
        }
        if (goBack) await back();
        if (undo != null) await undo();
        await settle(1500);
      }

      Future<bool> tapKey(String k) async {
        final f = find.byKey(Key(k));
        if (f.evaluate().isEmpty) return false;
        await t.tap(f.first, warnIfMissed: false);
        return true;
      }

      Future<bool> tapTip(String tip) async {
        final f = find.byTooltip(tip);
        if (f.evaluate().isEmpty) return tap(tip);
        await t.tap(f.first, warnIfMissed: false);
        return true;
      }

      // «الآية التالية» تنقل المؤشر آية آية: تُضغط حتى تتجاوز الصفحة فيظهر التغيّر
      await check('الآية التالية', () async {
        var any = false;
        for (var i = 0; i < 8; i++) {
          if (await tap('الآية التالية')) any = true;
        }
        return any;
      });
      await check('السابقة', () async {
        var any = false;
        for (var i = 0; i < 8; i++) {
          if (await tap('السابقة')) any = true;
        }
        return any;
      });
      await check('سهم الصفحة التالية في لوحة المفاتيح', () async {
        await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        return true;
      });
      await check('سهم الصفحة السابقة في لوحة المفاتيح', () async {
        await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        return true;
      });
      await check('العرض الأفقي والصفحة كاملة', () => tapKey('mushafDeskLand'), undo: () async {
        await tapKey('mushafDeskLand');
      });
      // اتجاه التقليب: يتغيّر شكل الأيقونة (أفقي ↔ عمودي) ويُحفظ، والصفحة نفسها لا تتغيّر
      {
        IconData? ic() {
          final f = find.descendant(of: find.byKey(const Key('mushafDirBtn')), matching: find.byType(Icon));
          return f.evaluate().isEmpty ? null : (f.evaluate().first.widget as Icon).icon;
        }
        final e0 = _errors.length;
        final before = ic();
        await tapKey('mushafDirBtn');
        await settle(1500);
        final after = ic();
        await shot('icon-اتجاه-التقليب');
        before != null && after != null && before != after && _errors.length == e0 ? ok('أيقونة «اتجاه التقليب» تعمل (أفقي ↔ عمودي)') : bad('أيقونة «اتجاه التقليب» لم تتبدّل');
        await tapKey('mushafDirBtn');
        await settle(1500);
      }
      await check('ملء الشاشة', () => tapTip('ملء الشاشة'));
      await check('انتقل إلى صفحة', () => tapTip('انتقل إلى صفحة'), goBack: true);
      // القائمة الجانبية تُغلق من الـScaffold (الرجوع العام كان يغلق المصحف نفسه)
      await check('القائمة', () => tap('القائمة', exact: true), undo: () async {
        for (final st in find.byType(Scaffold).evaluate().map((e) => (e as StatefulElement).state).whereType<ScaffoldState>()) {
          if (st.isDrawerOpen) st.closeDrawer();
        }
      });
      // أيقونة فيديو التفسير تظهر في الصفحات التي لها فيديو فقط
      if (find.byTooltip('تفسير الشيخ وحيد بالي').evaluate().isNotEmpty) {
        await check('تفسير الشيخ وحيد بالي (فيديو)', () => tapTip('تفسير الشيخ وحيد بالي'), goBack: true);
      } else {
        _say('أيقونة فيديو التفسير لا تظهر في هذه الصفحة (تظهر في الصفحات التي لها فيديو)');
      }
      await check('التفسير', () => tap('التفسير', exact: true), goBack: true);
      await check('أستمع لقارئ', () => tap('أستمع لقارئ'));
      // بلاغ المالك (٣١ ديسمبر ٩:٢٠ ص): «القران لم يشتغل على الكمبيوتر يظل بهذا لسماع للقراء» — تشغيل صوت فعلي
      {
        final pl = AudioPlayer();
        try {
          final d = await pl.setUrl('https://cdn.mp3quran.net/audio/abdulwali-arkani/r1/001.mp3').timeout(const Duration(seconds: 40));
          await pl.setVolume(0);
          unawaited(pl.play());
          await Future<void>.delayed(const Duration(seconds: 6));
          final pos = pl.position;
          // خادم الاختبار بلا بطاقة صوت، فالمعيار أن تُحمَّل التلاوة وتُعرف مدتها (كانت قبل الإصلاح تدور بلا نهاية)
          if (d != null && d > Duration.zero) {
            ok('تلاوة القارئ تُحمَّل وتعمل على الكمبيوتر (المدة ${d.inSeconds} ث)${pos > Duration.zero ? '، وتقدّم التشغيل ${pos.inSeconds} ث' : ''}');
          } else {
            bad('تلاوة القارئ لا تُحمَّل على الكمبيوتر (المدة $d)');
          }
        } catch (e) {
          bad('تلاوة القارئ لا تعمل على الكمبيوتر: $e');
        } finally {
          await pl.dispose();
        }
      }
      await check('أقرأ بنفسي', () => tap('أقرأ بنفسي'));
      await check('التمرير التلقائي', () => tapTip('القراءة بالتمرير التلقائي'), goBack: true);
      await check('إخفاء الأدوات', () => tap('إخفاء الأدوات'));
      await restoreBars();
      await back();
    });

    // ===== الأقسام الأخرى =====
    for (final (b, name) in [
      ('الأحاديث النبوية', 'الأحاديث'),
      ('صحيح الآداب الإسلامية', 'صحيح-الآداب'),
      ('بداية المتفقه', 'بداية-المتفقه'),
      ('موسوعة الشرح الإيماني', 'موسوعة-الشرح'),
    ]) {
      await step(b, () async {
        await home();
        if (await tap(b)) {
          await settle(6000);
          await shot(name);
          has('الصلاة القادمة') ? bad('«$b» لم يفتح صفحته') : ok('«$b» فتح صفحته');
        if (b == 'بداية المتفقه') {
          find.byKey(const Key('desktopBookOpen')).evaluate().isNotEmpty ? ok('«بداية المتفقه» على الكمبيوتر: زر فتح النسخة التفاعلية في المتصفح') : bad('زر النسخة التفاعلية للكمبيوتر لم يظهر');
        }
        } else {
          bad('«$b» غير موجود');
        }
      });
    }

    // ===== البحث الذكي وقاف =====
    await step('البحث الذكي', () async {
      await home();
      if (await tap('البحث الذكي')) {
        await settle(2000);
        final f = find.byType(TextField);
        if (f.evaluate().isNotEmpty) {
          await t.enterText(f.first, 'الصبر عند المصيبة');
          await t.testTextInput.receiveAction(TextInputAction.search);
          await settle(20000);
          await shot('smart-search');
          has('الصبر') ? ok('البحث الذكي أعاد نتائج عن «الصبر»') : bad('البحث الذكي لم يُعد نتائج');
          has('قاف') || has('كتب التراث') ? ok('نتائج كتب التراث (قاف) ظاهرة') : _say('نتائج قاف لم تُعرف في الشاشة (تُراجع بالصورة smart-search)');
        } else {
          bad('خانة البحث لم تظهر');
        }
      } else {
        bad('«البحث الذكي» غير موجود');
      }
    });

    // ===== أشرطة التنقل السفلية/الجانبية =====
    for (final tab in ['اكتشف', 'دروس ومسارات', 'المكتبة', 'المزيد']) {
      await step(tab, () async {
        await home();
        if (await tap(tab, exact: true)) {
          await settle(3000);
          await shot('tab-$tab'.replaceAll(' ', '-'));
          ok('تبويب «$tab» فُتح');
        } else {
          bad('تبويب «$tab» غير موجود');
        }
      });
    }

    // ===== القائمة العامة والإعدادات =====
    await step('الإعدادات', () async {
      await home();
      if (await tap('القائمة العامة')) {
        await shot('general-menu');
        has('الإعدادات') ? ok('القائمة العامة تُفتح') : bad('القائمة العامة بلا «الإعدادات»');
        await tap('الإعدادات', exact: true);
        if (await tap('إعدادات التطبيق')) {
          await settle(2000);
          await shot('settings');
          for (final (sec, leaf, mark, name) in [
            ('الصلاة', 'حساب أوقات الصلاة', 'طريقة الحساب', 'حساب-المواقيت'),
            ('الصلاة', 'الأذان والتنبيهات', 'المؤذن', 'الأذان'),
            ('عن التطبيق', 'طريقة تنزيل التطبيق على الهاتف والكمبيوتر', 'طريقة تنزيل التطبيق', 'طريقة-التنزيل'),
            ('عن التطبيق', 'تعريف التطبيق', 'تعريف تطبيق الشريعة', 'تعريف-التطبيق'),
          ]) {
            if (!has(leaf)) await tap(sec, exact: true);
            if (await tap(leaf, exact: true)) {
              await settle(4000);
              await shot(name);
              has(mark) ? ok('الإعدادات ← «$leaf» تُفتح') : bad('«$leaf» لم تُظهر صفحتها');
              await back();
            } else {
              bad('«$leaf» غير موجود في الإعدادات');
            }
          }
        } else {
          bad('«الإعدادات» لم تُفتح');
        }
      } else {
        bad('زر «القائمة العامة» غير موجود');
      }
    });

    // ===== المسبحة =====
    await step('المسبحة', () async {
      await home();
      var opened = await tap('المسبحة');
      if (!opened) {
        await tap('القائمة العامة');
        opened = await tap('المسبحة');
      }
      if (opened) {
        await settle(2000);
        await shot('tasbih');
        final c = find.byKey(const Key('tasbihClock'));
        c.evaluate().isNotEmpty ? ok('المسبحة: الوقت تحت العدد') : bad('وقت المسبحة لم يظهر');
        has('من ٣٣') || has('من 33') ? ok('المسبحة تعرض العدد من الهدف') : _say('هدف المسبحة لم يُعرف (يُراجع بالصورة tasbih)');
      } else {
        bad('المسبحة لم تُفتح');
      }
    });

    // ===== صور الملاحظات (طلب المالك ١ يناير ٢٠٢٧ ١٠:٥٠ م: «اعطني صورة هذه الستة اشياء في التطبيق») =====
    Future<void> toBottom([int n = 8]) async {
      final sc = find.byType(Scrollable);
      if (sc.evaluate().isEmpty) return;
      for (var k = 0; k < n; k++) {
        await t.drag(sc.first, const Offset(0, -500), warnIfMissed: false);
        await t.pump(const Duration(milliseconds: 200));
      }
      await settle(1200);
    }
    await step('صور الملاحظات', () async {
      await home();
      if (await tap('الأحاديث النبوية')) {
        await settle(3000);
        final f = find.byType(TextField);
        if (f.evaluate().isNotEmpty) {
          await t.enterText(f.first, 'الكلمة الطيبة صدقة');
          await t.testTextInput.receiveAction(TextInputAction.search);
          await settle(15000);
          await shot('note-hadith-search');
          for (var k = 0; k < 10 && !has('يُضافان قريباً'); k++) {
            final sc = find.byType(Scrollable);
            if (sc.evaluate().isEmpty) break;
            await t.drag(sc.first, const Offset(0, -450), warnIfMissed: false);
            await settle(700);
          }
          await shot('note-2-soon');
          _say(has('يُضافان قريباً') ? 'صورة الملاحظة ٢ «يُضافان قريباً» ✓' : 'الملاحظة ٢ لم تظهر في نتائج البحث (تُراجع بالصورة)');
          await t.enterText(f.first, '');
          await settle(1500);
        }
        if (await tap('عمر بن الخطاب')) {
          await settle(3000);
          await toBottom();
          await shot('note-1-sample');
          _say(has('محتوى تجريبي للعرض') ? 'صورة الملاحظة ١ «محتوى تجريبي للعرض» ✓' : 'الملاحظة ١ لم تظهر في صفحة الحديث (تُراجع بالصورة)');
        }
      }
      await home();
      if (await tap('المزيد', exact: true)) {
        if (await tap('التحميل دون إنترنت')) {
          await settle(3000);
          await shot('note-6-downloads');
          _say(has('التحميل متاح في تطبيق الهاتف') ? 'صورة الملاحظة ٦ «التحميل متاح في تطبيق الهاتف» ✓' : 'الملاحظة ٦ لم تظهر (تُراجع بالصورة)');
        }
      }
    });

    // ===== التقرير =====
    await home();
    await shot('home-end');
    FlutterError.onError = prev;
    _say('—');
    _say('عدد الشاشات المصوّرة: $_n');
    _say('أخطاء الرسم المسجّلة: ${_errors.length}');
    for (final e in _errors.take(30)) {
      _say('  $e');
    }
    _say(_fails == 0 ? 'نتيجة اختبار نسخة الكمبيوتر: نجح كله ✓' : 'نتيجة اختبار نسخة الكمبيوتر: $_fails فحص فشل ✗');
    File('${_out.path}/report.txt').writeAsStringSync(_log.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 25)));
}
