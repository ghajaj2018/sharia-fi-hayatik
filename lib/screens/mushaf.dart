import 'package:flutter/foundation.dart';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../logic/system_bars.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import '../data/quran_remote.dart';
import '../logic/mushaf.dart';
import '../logic/recitation.dart';
import 'speed_button.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../widgets.dart';
import '../config.dart';
import 'quran.dart';
import 'mushaf_image.dart';
import 'mushaf_scroll.dart';
import '../logic/ayah_boxes.dart';
import '../logic/mushaf_spread.dart';
import '../logic/native.dart';
import '../nav.dart';
import '../data/tafsir_videos.dart';
import 'memorize.dart';
import 'quran_menu.dart';

/// ألوان المصحف الأزرق
class MushafColors {
  static const blue = Color(0xFF1D5FA8);
  static const blueDeep = Color(0xFF123E73);
  static const blueSoft = Color(0xFFDCEAF8);
  static const paper = Color(0xFFFFFDF5);
  static const paperDark = Color(0xFF14202B);
  static const highlight = Color(0x552E7CD6);
}

/// خط المصحف: Amiri Quran، وإن تعذّر فالخط القرآني المعتاد في التطبيق.
TextStyle mushafText(double size, bool dark) {
  final color = dark ? const Color(0xFFEDE6D6) : const Color(0xFF1B1B1B);
  try {
    return GoogleFonts.getFont('Amiri Quran', fontSize: size, height: 2.05, color: color);
  } catch (_) {
    return GoogleFonts.amiri(fontSize: size, height: 2.05, color: color);
  }
}

/// المصحف بصفحات طبعة المدينة (604 صفحات) في إطار أزرق.
/// المؤشر يقف على الآية المختارة، ويتحرك مع التلاوة، وتُقلب الصفحة تلقائياً.
class MushafScreen extends StatefulWidget {
  final int page;
  final (int, int)? focus; // آية يُبدأ بالإشارة إليها
  const MushafScreen({super.key, this.page = 1, this.focus});
  @override
  State<MushafScreen> createState() => _MushafScreenState();
}

class _MushafScreenState extends State<MushafScreen> {
  late final PageController _pc = PageController(initialPage: widget.page - 1);
  // أمر المالك (٢٧ ديسمبر ٨:٥٢ م): «حينما اقرأ في القران افقي الصفحة لا تتحرك يدويا اريد ان تتحرك تمرير وكذلك يدويا»
  // في الوضع الأفقي تُعرض الصفحات متتابعة في قائمة واحدة تُسحب بالإصبع من صفحة إلى التي بعدها بلا توقف
  final ScrollController _lc = ScrollController();
  double _lw = 0; // عرض الصفحة في القائمة الأفقية
  bool _listJumped = false;
  double _ph(int p, double w) => w / (_boxes[p]?.shownAspect ?? .66);
  void _onList() {
    if (_lw <= 0 || !_lc.hasClients) return;
    var y = _lc.offset + 40, top = 0.0;
    for (var p = 1; p <= mushafPages; p++) {
      final h = _ph(p, _lw);
      if (y < top + h) {
        if (p != _page) _onPage(p - 1);
        return;
      }
      top += h;
    }
  }
  double _listOffset(int page) {
    var o = 0.0;
    for (var p = 1; p < page; p++) {
      o += _ph(p, _lw);
    }
    return o;
  }
  final _remote = QuranRemote();
  final _pages = <int, List<PageAyah>>{};
  final _failed = <int>{};
  final _loading = <int>{};
  Map<int, PageBoxes> _boxes = const {};
  Map<int, PageSpread> _spread = const {};
  /// أمر المالك (ط): الصفحة ملء الشاشة، والأزرار تظهر وتختفي باللمس خارج الكتابة.
  bool _bars = true;
  late int _page = widget.page;
  (int, int)? _selected;
  bool _seekDone = false;
  int _seekSteps = 0;
  (int, int)? _playing;
  bool _continuous = false;
  StreamSubscription<(int, int)?>? _sub;

  @override
  void initState() {
    super.initState();
    // شريط الحالة بلون ترويسة المصحف (بعد الإطار: تغييره أثناء البناء كان يُظهر خطأ في اختبار نسخة الكمبيوتر)
    WidgetsBinding.instance.addPostFrameCallback((_) => statusStripColor.value = MushafColors.blueDeep);
    _selected = widget.focus;
    _sub = Recitation.instance.current.listen((x) {
      if (!mounted) return;
      setState(() => _playing = x);
      // المؤشر: إن انتقلت التلاوة إلى آية في صفحة أخرى نقلب إليها
      if (x != null && _pages[_page]?.any((a) => a.surah == x.$1 && a.ayah == x.$2) == false) {
        int? p;
        for (final e in _pages.entries) {
          if (e.value.any((a) => a.surah == x.$1 && a.ayah == x.$2)) p = e.key;
        }
        if (p != null) _animPage(p);
      }
    });
    _ensure(_page);
    AyahBoxes.load().then((b) {
      if (mounted) setState(() => _boxes = b);
    });
    MushafSpread.load().then((b) {
      if (mounted) setState(() => _spread = b);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _applyDevice());
  }

  /// عدم إطفاء الشاشة واتجاه المصحف (قائمة القرآن الكريم).
  bool? _keepOn;
  int? _orient;
  void _applyDevice() {
    if (!mounted) return;
    final s = AppScope.of(context);
    if (_keepOn != s.keepScreenOn) {
      _keepOn = s.keepScreenOn;
      NativeBridge.keepScreenOn(s.keepScreenOn);
    }
    if (_orient != s.mushafOrientation) {
      _orient = s.mushafOrientation;
      SystemChrome.setPreferredOrientations(switch (s.mushafOrientation) {
        1 => const [DeviceOrientation.portraitUp],
        2 => const [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight],
        _ => const <DeviceOrientation>[],
      });
    }
  }

  /// انتقال ناعم إلى الصفحة [p] (رقمها من ١) في الوضعين
  void _animPage(int p) {
    if (_land && _lc.hasClients && _lw > 0) {
      _lc.animateTo(_listOffset(p).clamp(0, _lc.position.maxScrollExtent), duration: const Duration(milliseconds: 350), curve: Curves.easeOut).then((_) => _onList());
    } else if (_pc.hasClients) {
      _pc.animateToPage(p - 1, duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
    }
  }

  void _goPage(int p) {
    final q = (p - 1).clamp(0, mushafPages - 1) + 1;
    if (_land && _lc.hasClients && _lw > 0) {
      _lc.jumpTo(_listOffset(q).clamp(0, _lc.position.maxScrollExtent));
      _onPage(q - 1);
    } else if (_pc.hasClients) {
      _pc.jumpToPage(q - 1);
    }
  }

  /// إخفاء الأزرار = ملء الشاشة: يختفي معها شريط الساعة والبطارية، ويعودان معاً.
  /// (لا يُخفى شريط الهاتف عند فتح المصحف حتى لا تظهر رسالة أندرويد «Viewing full screen» لكل مستخدم.)
  void _setBars(bool on) {
    if (on == _bars) return;
    setState(() => _bars = on);
    on ? SystemBars.normal() : SystemBars.full();
  }

  void _toggleBars() => _setBars(!_bars);

  /// اتجاه تقليب الصفحات الذي اختاره المستخدم (يُحفظ)
  bool _vertical(AppState s) => s.prefs.getBool('mushaf_vertical') ?? false;

  /// أدوات أسفل الصفحة تظهر وتختفي (أمر المالك ٢٤ ديسمبر ٨:٤٧ ص)، ويُحفظ الاختيار
  bool _tools(AppState s) => s.prefs.getBool('mushaf_tools') ?? true;
  Widget _toolsHandle(AppState s, bool open) => InkWell(
        key: const Key('mushafToolsBtn'),
        onTap: () {
          s.prefs.setBool('mushaf_tools', !open);
          setState(() {});
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(open ? Icons.keyboard_arrow_down_rounded : Icons.keyboard_arrow_up_rounded, color: Colors.white),
            const SizedBox(width: 4),
            Text(s.ar ? (open ? 'إخفاء الأدوات' : 'إظهار الأدوات') : (open ? 'Hide tools' : 'Show tools'),
                style: const TextStyle(color: Color(0xFFDCEAF8), fontWeight: FontWeight.w700, fontSize: 13)),
          ]),
        ),
      );

  /// عند تدوير الهاتف أفقياً تُخفى الأشرطة لتتسع الصفحة (اللمس يُظهرها)، وتعود عند الرجوع رأسياً.
  Orientation? _lastOrient;
  void _onOrientation(Orientation o) {
    if (_lastOrient == o) return;
    final first = _lastOrient == null;
    _lastOrient = o;
    if (first && o == Orientation.portrait) return;
    _listJumped = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!_desktop) _setBars(o == Orientation.portrait); // على الكمبيوتر تبقى الأدوات ظاهرة
      // الرجوع رأسياً: تُفتح الصفحة نفسها التي وصل إليها القارئ في القائمة الأفقية
      if (o == Orientation.portrait && _pc.hasClients) _pc.jumpToPage(_page - 1);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _pc.dispose();
    _lc.dispose();
    WidgetsBinding.instance.addPostFrameCallback((_) => statusStripColor.value = const Color(0x00000000));
    SystemBars.normal();
    NativeBridge.keepScreenOn(false);
    SystemChrome.setPreferredOrientations(const <DeviceOrientation>[]);
    super.dispose();
  }

  Future<void> _ensure(int p) async {
    if (p < 1 || p > mushafPages || _pages.containsKey(p) || _loading.contains(p)) return;
    _loading.add(p);
    final list = await _remote.page(p);
    _loading.remove(p);
    if (!mounted) return;
    setState(() {
      if (list == null) {
        _failed.add(p);
      } else {
        _pages[p] = list;
        _failed.remove(p);
      }
    });
    _seekFocus(p);
  }

  /// «اقرأها في المصحف»: إن لم تكن الآية المطلوبة في هذه الصفحة ننتقل إلى التالية حتى نجدها.
  void _seekFocus(int p) {
    final f = _selected;
    final list = _pages[p];
    if (f == null || list == null || p != _page || _seekDone) return;
    if (list.any((a) => a.surah == f.$1 && a.ayah == f.$2)) {
      _seekDone = true;
      return;
    }
    final last = list.last;
    final after = last.surah < f.$1 || (last.surah == f.$1 && last.ayah < f.$2);
    if (after && p < mushafPages && _seekSteps++ < 60) {
      _goPage(p + 1); // الصفحة p+1
    } else {
      _seekDone = true;
    }
  }

  /// مؤشر القراءة: ينتقل آيةً آية، ويقلب الصفحة عند أولها أو آخرها.
  Future<void> _step(int d) async {
    final list = _pages[_page];
    if (list == null) return;
    final refs = [for (final a in list) (a.surah, a.ayah)];
    var i = _selected == null ? -1 : refs.indexOf(_selected!);
    if (i < 0) i = d > 0 ? -1 : refs.length;
    final j = i + d;
    if (j >= 0 && j < refs.length) {
      setState(() => _selected = refs[j]);
      AppScope.of(context).markRead(refs[j].$1, refs[j].$2);
      return;
    }
    final np = _page + (d > 0 ? 1 : -1);
    if (np < 1 || np > mushafPages) return;
    await _ensure(np);
    final m = _pages[np];
    if (m == null || !mounted) return;
    final x = d > 0 ? m.first : m.last;
    setState(() => _selected = (x.surah, x.ayah));
    _seekDone = true;
    _animPage(np);
  }

  void _onPage(int i) {
    final p = i + 1;
    setState(() => _page = p);
    AppScope.of(context).setLastPage(p);
    AppScope.of(context).markKhatmaPage(p); // الختمة
    _ensure(p).then((_) {
      _seekFocus(p);
      final l = _pages[p];
      if (mounted && l != null && l.isNotEmpty && _page == p) AppScope.of(context).setLastStop(l.first.surah, l.first.ayah, p); // «علامة توقف سابقة»
    });
    _ensure(p + 1); // الصفحة التالية مسبقاً
  }

  /// تلاوة من آية إلى آخر الصفحة، ثم تكمل الصفحات التالية إن كانت التلاوة متصلة.
  bool _audioLoading = false; // التلاوة قيد التحميل: يظهر مؤشر انتظار حتى لا يضغط المستخدم مرة أخرى
  int _gen = 0; // يزيد عند الإيقاف فتُلغى أي تلاوة ما زالت تُحمَّل

  Future<void> _playFrom(int p, (int, int)? start) async {
    final s = AppScope.of(context);
    final g = ++_gen;
    if (mounted) setState(() => _audioLoading = true);
    try {
      await _play(s, p, start, g);
    } finally {
      if (mounted) setState(() => _audioLoading = false);
    }
  }

  Future<void> _play(AppState s, int p, (int, int)? start, int g) async {
    await _ensure(p);
    if (g != _gen) return; // أوقفها المستخدم أثناء التحميل
    final list = _pages[p];
    if (list == null) {
      if (mounted) toast(context, s.t('surahOffline'));
      return;
    }
    var refs = [for (final a in list) (a.surah, a.ayah)];
    if (start != null) {
      final i = refs.indexOf(start);
      if (i > 0) refs = refs.sublist(i);
    }
    _continuous = true;
    unawaited(_ensure(p + 1));
    try {
      await Recitation.instance.playRefs(reciterById(s.reciter), refs, onDone: () {
        if (_continuous && mounted && p < mushafPages) {
          _animPage(p + 1);
          _playFrom(p + 1, null);
        }
      });
    } catch (_) {
      if (mounted) toast(context, s.t('audioFail'));
    }
  }

  Future<void> _stop() async {
    _gen++;
    _continuous = false;
    await Recitation.instance.stop();
    if (mounted) setState(() => _playing = null);
  }

  Widget _menuTile(IconData icon, Color color, String title, String? sub, VoidCallback onTap) => ListTile(
        leading: CircleAvatar(radius: 21, backgroundColor: color, child: Icon(icon, color: Colors.white, size: 23)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16.5)),
        subtitle: sub == null ? null : Text(sub),
        onTap: onTap,
      );

  /// زر «التفسير» في أسفل المصحف: يفتح تفسير الآية المحددة، أو أول آية في الصفحة.
  /// (ملاحظة الشيخ وحيد: كان يفتح آخر آية حُدّدت ولو في صفحة أخرى، كالرعد ٤٣ وهو في صفحات إبراهيم والحجر.)
  void _openTafsir() {
    final list = _pages[_page];
    if (list == null || list.isEmpty) return;
    bool here((int, int)? r) => r != null && list.any((a) => a.surah == r.$1 && a.ayah == r.$2);
    final ref = here(_playing) ? _playing! : here(_selected) ? _selected! : (list.first.surah, list.first.ayah);
    go(context, AyahScreen(surah: ref.$1, ayah: ref.$2));
  }

  void _ayahMenu(PageAyah a) {
    final s = AppScope.of(context);
    setState(() => _selected = (a.surah, a.ayah));
    _setBars(true);
    s.markRead(a.surah, a.ayah);
    s.setLastStop(a.surah, a.ayah, _page);
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (c) => Directionality(
        textDirection: s.ar ? TextDirection.rtl : TextDirection.ltr,
        child: SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text('${s.repo.surah(a.surah).name(s.ar)} – ${digits(a.ayah, s.ar)}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            ),
            _menuTile(Icons.menu_book_rounded, SectionColors.tafsir, s.t('tafsirApply'), s.ar ? 'خلاصة التفسير، ورسالة الآية، وكيف نطبّقها' : 'Summary, message and practice', () {
              Navigator.pop(c);
              go(context, AyahScreen(surah: a.surah, ayah: a.ayah));
            }),
            if (_vids[a.surah] != null)
              _menuTile(Icons.ondemand_video_rounded, SectionColors.video, s.ar ? 'تفسير الشيخ وحيد بالي (فيديو)' : 'Video tafsir', null, () {
                Navigator.pop(c);
                TafsirVideos.open(_vids[a.surah]!);
              }),
            _menuTile(Icons.headphones_rounded, MushafColors.blue, s.t('listenFrom'), null, () {
              Navigator.pop(c);
              _playFrom(_page, (a.surah, a.ayah));
            }),
            _menuTile(s.isFav('ayah:${a.surah}:${a.ayah}') ? Icons.star_rounded : Icons.star_border_rounded, const Color(0xFFB8860B), s.t('q_fav'), null, () {
              Navigator.pop(c);
              s.toggleFav('ayah:${a.surah}:${a.ayah}');
            }),
            _menuTile(s.isBookmarked(a.surah, a.ayah) ? Icons.bookmark_remove_rounded : Icons.bookmark_add_rounded, const Color(0xFFB8860B),
                s.isBookmarked(a.surah, a.ayah) ? (s.ar ? 'حذف العلامة المرجعية' : 'Remove bookmark') : (s.ar ? 'إضافة علامة مرجعية' : 'Add bookmark'), null, () {
              Navigator.pop(c);
              final added = s.toggleBookmark(a.surah, a.ayah, _page);
              toast(context, added ? (s.ar ? 'أُضيفت العلامة المرجعية' : 'Bookmark added') : (s.ar ? 'حُذفت العلامة المرجعية' : 'Bookmark removed'));
            }),
            _menuTile(Icons.repeat_rounded, const Color(0xFF6A1B9A), s.ar ? 'احفظ من هذه الآية' : 'Memorize from here', null, () {
              Navigator.pop(c);
              go(context, MemorizeScreen(surah: a.surah, ayah: a.ayah));
            }),
            _menuTile(Icons.share_rounded, const Color(0xFF2A9D8F), s.ar ? 'مشاركة الآية' : 'Share ayah', null, () {
              Navigator.pop(c);
              _share(a);
            }),
            const SizedBox(height: 8),
          ]),
        ),
      ),
    );
  }

  Future<void> _share(PageAyah a) async {
    final s = AppScope.of(context);
    final txt = '${a.text}\n﴿${s.repo.surah(a.surah).name(true)}: ${digits(a.ayah, true)}﴾\n— تطبيق الشريعة في حياتك';
    if (!await NativeBridge.shareText(txt)) {
      await Clipboard.setData(ClipboardData(text: txt));
      if (mounted) toast(context, s.ar ? 'نُسخت الآية، الصقها حيث تشاء' : 'Ayah copied');
    }
  }

  @override
  Widget build(BuildContext context) {
    // على الكمبيوتر النافذة عريضة دائماً: تُعامَل كالهاتف عمودياً فتبقى الأدوات ظاهرة
    _onOrientation(_desktop ? (_land ? Orientation.landscape : Orientation.portrait) : MediaQuery.orientationOf(context));
    final s = AppScope.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) => _applyDevice());
    final dark = Theme.of(context).brightness == Brightness.dark || s.mushafNight;
    final list = _pages[_page];
    final head = list == null || list.isEmpty ? null : list.first;
    final appBar = AppBar(
        backgroundColor: MushafColors.blueDeep,
        foregroundColor: Colors.white,
        leadingWidth: 116,
        leading: const NavArrows(light: true, always: true),
        titleSpacing: 4,
        // اسم السورة كاملاً دائماً: يصغر الخط إن ضاق المكان بجانب زر «القائمة» بدل أن يُقطع
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(head == null ? s.t('mushaf') : s.repo.surah(head.surah).name(s.ar), style: GoogleFonts.amiri(fontWeight: FontWeight.w700, fontSize: 21)),
        ),
        actions: [
          if (_videosHere.isNotEmpty)
            IconButton(tooltip: s.ar ? 'تفسير الشيخ وحيد بالي' : 'Tafsir by Sheikh Waheed Bali', icon: const Icon(Icons.ondemand_video), onPressed: _tafsirVideo),
          // زر ظاهر بنصّه كما في المقترح المعتمد: «☰ القائمة»
          Builder(
            builder: (c) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFF7FD18B), width: 1.6),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: () => Scaffold.of(c).openDrawer(),
                icon: const Icon(Icons.menu_rounded, size: 20),
                label: Text(s.ar ? 'القائمة' : 'Menu', style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ),
          IconButton(tooltip: s.t('goPage'), icon: const Icon(Icons.format_list_numbered), onPressed: _pickPage),
          // أمر المالك (٢٤ ديسمبر ٨:٤٧ ص): «أجعل صفحات المصحف مرنه عمودي او أفقي في سحبها»
          IconButton(
            key: const Key('mushafDirBtn'),
            tooltip: s.ar ? (_vertical(s) ? 'التقليب عمودي (اضغط للأفقي)' : 'التقليب أفقي (اضغط للعمودي)') : 'Page swipe direction',
            icon: Icon(_vertical(s) ? Icons.swap_vert_rounded : Icons.swap_horiz_rounded),
            onPressed: () {
              // الحفظ أولاً ثم إعادة الرسم (كان الحفظ داخل setState فيُظهر خطأ — كشفه اختبار أيقونات الكمبيوتر)
              s.prefs.setBool('mushaf_vertical', !_vertical(s));
              setState(() {});
            },
          ),
          // على الكمبيوتر: زر واحد يبدّل بين الصفحة كاملة (عمودي) وملء عرض النافذة (أفقي) — أمر المالك ٣٠ ديسمبر ٤:٣٢ م
          if (_desktop)
            IconButton(
              key: const Key('mushafDeskLand'),
              tooltip: _land ? 'عرض أفقي (اضغط للصفحة كاملة)' : 'الصفحة كاملة (اضغط للعرض الأفقي)',
              icon: Icon(_land ? Icons.crop_landscape_rounded : Icons.crop_portrait_rounded),
              onPressed: () => s.setMushafOrientation(_land ? 1 : 2),
            ),
          IconButton(tooltip: s.ar ? 'ملء الشاشة' : 'Full screen', icon: const Icon(Icons.fullscreen_rounded), onPressed: _toggleBars),
        ],
      );
    // عند إخفاء الشريطين تملأ الصفحة الشاشة كلها (أمر المالك ط)، وعند ظهورهما لا يغطيان شيئاً من الكتابة
    final scaffold = Scaffold(
      backgroundColor: dark ? const Color(0xFF0E151C) : const Color(0xFFEFF4FA),
      appBar: _bars ? appBar : null,
      drawerEnableOpenDragGesture: false, // السحب يقلّب الصفحات ولا يفتح القائمة
      drawer: QuranMenu(page: _page, surahName: head == null ? null : s.repo.surah(head.surah).name(s.ar), goPage: _goPage, surahIndex: _surahIndex, tafsir: _openTafsir),
      body: Stack(children: [
        Positioned.fill(child: Directionality(
        textDirection: TextDirection.rtl, // تقليب الصفحات من اليمين إلى اليسار كالمصحف الورقي
        child: _land
            ? LayoutBuilder(builder: (c, k) {
                _lw = k.maxWidth;
                if (!_listJumped) {
                  _listJumped = true;
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted && _lc.hasClients) _lc.jumpTo(_listOffset(_page).clamp(0, _lc.position.maxScrollExtent));
                  });
                }
                return NotificationListener<ScrollEndNotification>(
                  onNotification: (_) {
                    _onList();
                    return false;
                  },
                  child: ScrollConfiguration(
                    behavior: ScrollConfiguration.of(context).copyWith(dragDevices: {...PointerDeviceKind.values}),
                    child: ListView.builder(
                    key: const Key('mushafLandList'),
                    controller: _lc,
                    itemCount: mushafPages,
                    itemBuilder: (context, i) => SizedBox(
                      height: _ph(i + 1, k.maxWidth),
                      child: GestureDetector(behavior: HitTestBehavior.translucent, onTap: _toggleBars, child: _pageView(i + 1, dark)),
                    ),
                  ),
                  ),
                );
              })
            : Listener(
                // عجلة الفأرة على الكمبيوتر تقلّب الصفحات في التقليب الأفقي أيضاً
                onPointerSignal: (e) {
                  if (!_desktop || _vertical(s) || e is! PointerScrollEvent) return;
                  final d = e.scrollDelta.dy.abs() > e.scrollDelta.dx.abs() ? e.scrollDelta.dy : e.scrollDelta.dx;
                  if (d.abs() < 1) return;
                  final np = (_page + (d > 0 ? 1 : -1)).clamp(1, mushafPages);
                  if (np != _page) _animPage(np);
                },
                child: ScrollConfiguration(
                // على الكمبيوتر تُقلَّب الصفحات بسحب الفأرة أيضاً
                behavior: ScrollConfiguration.of(context).copyWith(dragDevices: {...PointerDeviceKind.values}),
                child: PageView.builder(
                controller: _pc,
                scrollDirection: _vertical(s) ? Axis.vertical : Axis.horizontal,
                itemCount: mushafPages,
                onPageChanged: _onPage,
                // اللمس في المساحة حول الصفحة يُظهر الأزرار أو يخفيها
                itemBuilder: (context, i) => GestureDetector(behavior: HitTestBehavior.translucent, onTap: _toggleBars, child: _pageView(i + 1, dark)),
              ),
              ),
              ),
      )),
        // أمر المالك (٢٥ ديسمبر ٦:٣٥ ص والصورة المعتمدة): زر «تمرير» عائم مكتوب تحته اسمه، يُسحب بالإصبع،
        // ويختفي مع الأدوات ويظهر بلمسة على الصفحة
        Positioned(
          left: 12 + _scrollBtn.dx,
          bottom: 24 + _scrollBtn.dy,
          child: IgnorePointer(
            ignoring: !_bars,
            child: AnimatedOpacity(
              opacity: _bars ? 1 : 0,
              duration: const Duration(milliseconds: 300),
              child: GestureDetector(
                onPanUpdate: (d) {
                  final sz = MediaQuery.sizeOf(context);
                  setState(() => _scrollBtn = Offset(
                        (_scrollBtn.dx + d.delta.dx).clamp(0.0, (sz.width - 90).clamp(0.0, 4000.0)),
                        (_scrollBtn.dy - d.delta.dy).clamp(0.0, (sz.height - 360).clamp(0.0, 4000.0)),
                      ));
                },
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Material(
                    color: const Color(Brand.gold),
                    shape: const CircleBorder(side: BorderSide(color: MushafColors.blueDeep, width: 2)),
                    elevation: 5,
                    child: IconButton(
                      key: const Key('autoScrollBtn'),
                      tooltip: s.ar ? 'القراءة بالتمرير التلقائي' : 'Auto-scroll reading',
                      iconSize: 30,
                      color: MushafColors.blueDeep,
                      icon: const Icon(Icons.slow_motion_video_rounded),
                      onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => MushafAutoScrollScreen(page: _page))),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                    decoration: BoxDecoration(color: const Color(0xEEFFFFFF), borderRadius: BorderRadius.circular(10)),
                    child: Text(s.ar ? 'تمرير' : 'Scroll', style: const TextStyle(color: MushafColors.blueDeep, fontWeight: FontWeight.w800, fontSize: 13)),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ]),
      bottomNavigationBar: _bars ? _bar(s) : null,
    );
    if (!_desktop) return scaffold;
    // أمر المالك (٣٠ ديسمبر ٤:٣٥ م) «ليس حر يدوياً»: على الكمبيوتر تقلّب أسهم لوحة المفاتيح وPageUp/PageDown الصفحات
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _animPage((_page + 1).clamp(1, mushafPages)),
        const SingleActivator(LogicalKeyboardKey.pageDown): () => _animPage((_page + 1).clamp(1, mushafPages)),
        const SingleActivator(LogicalKeyboardKey.arrowDown): () => _animPage((_page + 1).clamp(1, mushafPages)),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => _animPage((_page - 1).clamp(1, mushafPages)),
        const SingleActivator(LogicalKeyboardKey.pageUp): () => _animPage((_page - 1).clamp(1, mushafPages)),
        const SingleActivator(LogicalKeyboardKey.arrowUp): () => _animPage((_page - 1).clamp(1, mushafPages)),
      },
      child: Focus(autofocus: true, child: scaffold),
    );
  }

  Offset _scrollBtn = Offset.zero;

  Widget _labeled(IconData i, String t, VoidCallback f) => InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: f,
        child: Padding(
          // أمر المالك (٢٧ ديسمبر ١:٤٤ ص بالصورة المعتمدة): لوحة أصغر، والأيقونتان صغيرتان على جانبي «أقرأ بنفسي / أستمع لقارئ»
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 0),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            CircleAvatar(radius: 15, backgroundColor: const Color(Brand.gold), child: Icon(i, size: 18, color: MushafColors.blueDeep)),
            Text(t, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 10.5, height: 1.2)),
          ]),
        ),
      );

  Widget _bar(AppState s) {
    final on = _playing != null || _continuous && Recitation.instance.player.playing;
    return Material(
      color: MushafColors.blueDeep,
      child: SafeArea(
        top: false,
        // الإظهار والإخفاء بحركة ناعمة (زر «إخفاء الأدوات»، ولمس الصفحة يُخفي الشريطين ويُظهرهما)
        child: AnimatedSize(
          duration: const Duration(milliseconds: 220),
          alignment: Alignment.bottomCenter,
          child: !_tools(s)
            ? _toolsHandle(s, false)
            : Column(mainAxisSize: MainAxisSize.min, children: [
          _toolsHandle(s, true),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 0),
            // أمر المالك (١٨ ديسمبر ٥:٣٣ م): «التالي على اليمين والسابق في اليسار»، والسهم يشير إلى جهته.
            // الصف مرسوم من اليسار لليمين في اللغتين حتى لا تنقلب الأسهم مع العربية.
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Row(children: [
                TextButton(
                  key: const Key('prevAyahBtn'),
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  onPressed: () => _step(-1),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.chevron_left), const SizedBox(width: 4), Text(s.t('prevAyah'))]),
                ),
                Expanded(child: Text(s.t('pointer'), textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFDCEAF8), fontWeight: FontWeight.w800))),
                TextButton(
                  key: const Key('nextAyahBtn'),
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  onPressed: () => _step(1),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [Text(s.t('nextAyah')), const SizedBox(width: 4), const Icon(Icons.chevron_right)]),
                ),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 6, 0),
            child: Row(children: [
              _labeled(Icons.menu_book_rounded, s.ar ? 'التفسير' : 'Tafsir', _openTafsir),
              const SizedBox(width: 6),
              Expanded(child: SegmentedButton<String>(
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                visualDensity: const VisualDensity(vertical: -3),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                foregroundColor: Colors.white,
                selectedForegroundColor: MushafColors.blueDeep,
                selectedBackgroundColor: Colors.white,
                side: const BorderSide(color: Colors.white70),
              ),
              segments: [
                ButtonSegment(value: 'read', label: Text(s.t('mRead'))),
                ButtonSegment(value: 'listen', label: Text(s.t('mListen'))),
              ],
              selected: {s.mushafMode},
              onSelectionChanged: (v) {
                if (v.first == 'read' && on) _stop();
                s.setMushafMode(v.first);
              },
              )),
              const SizedBox(width: 6),
              Builder(builder: (c) => _labeled(Icons.menu_rounded, s.ar ? 'القائمة' : 'Menu', () => Scaffold.of(c).openDrawer())),
            ]),
          ),
          if (s.mushafMode == 'listen')
          Padding(
          padding: const EdgeInsets.fromLTRB(10, 2, 10, 4),
          child: Row(children: [
            IconButton.filled(
              visualDensity: VisualDensity.compact,
              tooltip: s.t(on || _audioLoading ? 'stop' : 'listenPage'),
              style: IconButton.styleFrom(backgroundColor: Colors.white),
              onPressed: () => on || _audioLoading ? _stop() : _playFrom(_page, _selected),
              icon: _audioLoading && !on
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: MushafColors.blueDeep))
                  : Icon(on ? Icons.stop : Icons.play_arrow, color: MushafColors.blueDeep),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  dropdownColor: MushafColors.blueDeep,
                  iconEnabledColor: Colors.white,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                  value: reciterById(s.reciter).id,
                  items: [for (final (id, name, header) in reciterMenu(s.ar)) DropdownMenuItem(value: id ?? 'h:$name', enabled: !header, child: Text(name, overflow: TextOverflow.ellipsis, style: header ? const TextStyle(color: Color(0xFFE9C46A), fontWeight: FontWeight.w800) : null))],
                  onChanged: (v) {
                    if (v != null) s.setReciter(v);
                  },
                ),
              ),
            ),
            // زر سرعة التلاوة لكل القرّاء (أمر المالك ٢٣ ديسمبر)
            SpeedButton(ar: s.ar),
            const SizedBox(width: 8),
            Text('${s.t('page')} ${digits(_page, s.ar)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          ]),
          ),
        ]),
        ),
      ),
    );
  }

  /// فهرس السور: بحث بالاسم أو الرقم، ولمس السورة يفتح صفحة بدايتها.
  Future<void> _surahIndex() async {
    final s = AppScope.of(context);
    // أمر المالك (٣٠ ديسمبر ٧:٣٦ م): مؤشر السور في الفهرس حرّ الحركة، يثبت عند آخر سورة وقف عليها المستخدم
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final last = prefs.getInt(_lastSurahKey);
    final cur = (last != null && pageInSurah(last, _page)) ? last : surahAtPage(_page);
    const rowH = 76.0;
    final green = Theme.of(context).colorScheme.primary;
    final scroll = ScrollController(initialScrollOffset: ((cur - 1) * rowH - rowH * 3).clamp(0, 113 * rowH));
    final p = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) {
        var q = '';
        return StatefulBuilder(builder: (c, set) {
          final all = s.repo.surahs.where((x) {
            final t = q.trim().replaceFirst(RegExp(r'^سور[ةه]\s*'), '');
            return t.isEmpty || x.name(true).contains(t) || x.name(false).toLowerCase().contains(t.toLowerCase()) || '${x.number}' == t;
          }).toList();
          return SizedBox(
            height: MediaQuery.sizeOf(c).height * .8,
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  autofocus: false,
                  decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: s.t('surahFind'), border: const OutlineInputBorder()),
                  onChanged: (v) => set(() => q = v),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  key: const Key('surahIndexList'),
                  controller: scroll,
                  itemExtent: rowH,
                  itemCount: all.length,
                  itemBuilder: (c, i) {
                    final x = all[i];
                    final on = x.number == cur;
                    return ListTile(
                      selected: on,
                      selectedColor: green,
                      selectedTileColor: green.withValues(alpha: .14),
                      shape: on ? RoundedRectangleBorder(side: BorderSide(color: green, width: 2), borderRadius: BorderRadius.circular(10)) : null,
                      trailing: on ? Icon(Icons.bookmark, color: green) : null,
                      leading: CircleAvatar(backgroundColor: MushafColors.blueDeep, foregroundColor: Colors.white, child: Text(digits(x.number, s.ar))),
                      title: Text(x.name(s.ar), style: GoogleFonts.amiri(fontWeight: FontWeight.w700, fontSize: 20)),
                      subtitle: Text('${s.t('page')} ${digits(startPageOf(x.number), s.ar)} · ${digits(x.ayahCount, s.ar)}'),
                      onTap: () {
                        prefs.setInt(_lastSurahKey, x.number);
                        Navigator.pop(c, startPageOf(x.number));
                      },
                    );
                  },
                ),
              ),
            ]),
          );
        });
      },
    );
    scroll.dispose();
    if (p != null) _goPage(p);
  }

  Map<int, String> _vids = {};
  bool _vidsAsked = false;

  /// مقاطع تفسير الشيخ وحيد للسور الظاهرة في الصفحة الحالية.
  List<(int, String)> get _videosHere {
    if (!_vidsAsked) {
      _vidsAsked = true;
      TafsirVideos.load().then((m) {
        if (mounted) setState(() => _vids = m);
      });
    }
    return [for (final su in TafsirVideos.surahsOnPage(_page)) if (_vids[su] != null) (su, _vids[su]!)];
  }

  Future<void> _tafsirVideo() async {
    final s = AppScope.of(context);
    final v = _videosHere;
    if (v.length == 1) return TafsirVideos.open(v.first.$2);
    await showModalBottomSheet<void>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final (su, url) in v)
            ListTile(
              leading: const Icon(Icons.ondemand_video),
              title: Text('${s.ar ? 'تفسير سورة ' : 'Tafsir of '}${s.repo.surah(su).name(s.ar)}'),
              onTap: () {
                Navigator.pop(c);
                TafsirVideos.open(url);
              },
            ),
        ]),
      ),
    );
  }

  /// أمر الشيخ وحيد (٣٠ ديسمبر ٢:٤٩ م): في «انتقل إلى صفحة» تكون قائمة السور واقفة على آخر سورة
  /// بحث عنها المستخدم (أو سورة الصفحة الحالية)، وعليها مؤشر ظاهر، لا على «الفاتحة» كل مرة.
  static const _lastSurahKey = 'mushaf_last_surah';
  static const _surahRowH = 48.0;

  /// موضع السورة في القائمة بحيث تظهر في وسط المساحة (ارتفاعها ٢٦٠).
  static double _surahOffset(int surah) => ((surah - 1) * _surahRowH - (260 - _surahRowH) / 2).clamp(0, 113 * _surahRowH);

  Future<void> _pickPage() async {
    final s = AppScope.of(context);
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final last = prefs.getInt(_lastSurahKey);
    var sel = (last != null && pageInSurah(last, _page)) ? last : surahAtPage(_page);
    var picked = false;
    final ctl = TextEditingController(text: '$_page');
    final green = Theme.of(context).colorScheme.primary;
    final scroll = ScrollController(initialScrollOffset: _surahOffset(sel));
    final v = await showDialog<int>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setD) => AlertDialog(
          title: Text(s.t('goPage')),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              controller: ctl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: '${s.t('page')} (1–604)'),
              // كتابة رقم صفحة تنقل المؤشر إلى سورتها
              onChanged: (t) {
                final n = int.tryParse(t);
                if (n == null || n < 1 || n > mushafPages) return;
                setD(() {
                  sel = surahAtPage(n);
                  picked = false;
                });
                if (scroll.hasClients) scroll.animateTo(_surahOffset(sel), duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
              },
            ),
            const SizedBox(height: 10),
            // أمر المالك (٣٠ ديسمبر ٢:٥٥ م): «مؤشر متحرك بين السور»: قائمة السور ظاهرة داخل النافذة،
            // واقفة على السورة المختارة، والمؤشر الأخضر ينتقل متحركاً إلى السورة التي يضغطها المستخدم.
            Align(alignment: AlignmentDirectional.centerStart, child: Text(s.t('orSurah'), style: Theme.of(c).textTheme.bodySmall)),
            const SizedBox(height: 4),
            SizedBox(
              key: const Key('mushafSurahPick'),
              height: 260,
              width: double.maxFinite,
              child: ListView.builder(
                controller: scroll,
                itemExtent: _surahRowH,
                itemCount: s.repo.surahs.length,
                itemBuilder: (_, i) {
                  final x = s.repo.surahs[i];
                  final on = x.number == sel;
                  return InkWell(
                    onTap: () {
                      setD(() {
                        sel = x.number;
                        picked = true;
                      });
                      ctl.text = '${startPageOf(x.number)}';
                      scroll.animateTo(_surahOffset(x.number), duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 350),
                      curve: Curves.easeOut,
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: on ? green.withValues(alpha: .16) : Colors.transparent,
                        border: Border.all(color: on ? green : Colors.transparent, width: 2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(children: [
                        AnimatedScale(
                          scale: on ? 1 : 0,
                          duration: const Duration(milliseconds: 350),
                          child: Icon(Icons.arrow_left, color: green, size: 26),
                        ),
                        Expanded(
                          child: Text('${digits(x.number, s.ar)}. ${x.name(s.ar)}',
                              style: TextStyle(fontSize: 17, color: on ? green : null, fontWeight: on ? FontWeight.w800 : FontWeight.w500)),
                        ),
                        if (on) Icon(Icons.bookmark, color: green, size: 20),
                      ]),
                    ),
                  );
                },
              ),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: Text(s.t('cancel'))),
            FilledButton(onPressed: () => Navigator.pop(c, int.tryParse(ctl.text)), child: Text(s.t('go'))),
          ],
        ),
      ),
    );
    scroll.dispose();
    if (v != null && v >= 1 && v <= mushafPages) {
      // يُحفظ آخر بحث: السورة المختارة، أو سورة الصفحة المكتوبة
      prefs.setInt(_lastSurahKey, picked && pageInSurah(sel, v) ? sel : surahAtPage(v));
      _goPage(v);
    }
  }

  /// أمر المالك (٢٣ ديسمبر ١٠:٤٩ م): في الوضع الأفقي يُفعَّل «سميك» تلقائياً لتكون الحروف المكبّرة أوضح.
  /// أمر المالك (٣٠ ديسمبر ٣:٣٧ م): على الكمبيوتر النافذة عريضة دائماً فكانت الصفحة تتكبّر وتُقصّ؛
  /// على الكمبيوتر تظهر الصفحة كاملة داخل النافذة (مثل الهاتف عمودياً) مهما كان شكل النافذة.
  static final bool _desktop = !kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS);
  // أمر المالك (٣٠ ديسمبر ٤:٣٢ م): على الكمبيوتر يختار المستخدم «أفقي» من «اتجاه المصحف» في القائمة
  // فتملأ الصفحة عرض النافذة ويُمرَّر عليها، وإلا فالصفحة كاملة داخل النافذة
  bool get _land => _desktop ? AppScope.of(context).mushafOrientation == 2 : MediaQuery.orientationOf(context) == Orientation.landscape;

  Widget _zoom(PageBoxes b, Widget child) {
    // على الكمبيوتر بلا مكبّر: كان يأخذ سحب الفأرة فلا تتقلّب الصفحات أفقياً (التكبير بوضع «أفقي»)
    if (_desktop) return child;
    if (MediaQuery.orientationOf(context) != Orientation.landscape) return InteractiveViewer(maxScale: 3, child: child);
    return child; // في الوضع الأفقي القائمة نفسها هي التي تُسحب
  }

  Widget _pageView(int p, bool dark) {
    final s = AppScope.of(context);
    final list = _pages[p];
    final bx0 = _boxes[p];
    if (list == null && bx0 != null) {
      // الصفحة الحقيقية مضمّنة في التطبيق: تُعرض فوراً حتى بلا إنترنت، ويظهر المؤشر حين تصل بيانات الآيات.
      if (!_failed.contains(p)) Future.microtask(() => _ensure(p));
      final sp = _spread[p];
      if (sp != null) {
        return _zoom(bx0, 
          MushafSpreadPage(page: p, boxes: bx0, spread: sp, highlight: null, bold: s.mushafBold, tint: s.mushafTint, night: s.mushafNight, hide: s.mushafHide, onTapAyah: (_) {}, onTapEmpty: _toggleBars, fallback: const SizedBox()),
        );
      }
      return _zoom(bx0, 
        Padding(
          padding: const EdgeInsets.all(2),
          child: MushafImagePage(page: p, boxes: bx0, highlight: null, onTapAyah: (_) {}, fallback: const SizedBox(), onTapEmpty: _toggleBars, tint: s.mushafTint, bold: s.mushafBold),
        ),
      );
    }
    if (list == null) {
      if (!_failed.contains(p)) {
        Future.microtask(() => _ensure(p));
        return const Center(child: CircularProgressIndicator());
      }
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(s.t('surahOffline'), textAlign: TextAlign.center),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () {
                setState(() => _failed.remove(p));
                _ensure(p);
              },
              icon: const Icon(Icons.refresh),
              label: Text(s.t('retry')),
            ),
          ]),
        ),
      );
    }
    final textPage = _textPage(p, dark, list);
    final bx = _boxes[p];
    if (bx != null && bx.markers.length == list.length) {
      final cur = _playing ?? _selected;
      final k = cur == null ? -1 : list.indexWhere((a) => a.surah == cur.$1 && a.ayah == cur.$2);
      final sp = _spread[p];
      if (sp != null) {
        return _zoom(bx, 
          MushafSpreadPage(page: p, boxes: bx, spread: sp, highlight: k < 0 ? null : k, bold: s.mushafBold, tint: s.mushafTint, night: s.mushafNight, hide: s.mushafHide, onTapAyah: (i) => _ayahMenu(list[i]), onTapEmpty: _toggleBars, fallback: textPage),
        );
      }
      return _zoom(bx, 
        Padding(
          padding: const EdgeInsets.all(2),
          child: MushafImagePage(page: p, boxes: bx, highlight: k < 0 ? null : k, onTapAyah: (i) => _ayahMenu(list[i]), fallback: textPage, onTapEmpty: _toggleBars, tint: s.mushafTint, bold: s.mushafBold),
        ),
      );
    }
    return textPage;
  }

  Widget _textPage(int p, bool dark, List<PageAyah> list) {
    final s = AppScope.of(context);
    final w = MediaQuery.sizeOf(context).width;
    final size = (w * .052).clamp(19.0, 30.0) * (s.quranFont / 26);
    final spans = <InlineSpan>[];
    final blocks = <Widget>[];
    void flush() {
      if (spans.isEmpty) return;
      blocks.add(Text.rich(TextSpan(children: List.of(spans)), textAlign: TextAlign.justify, textDirection: TextDirection.rtl, style: mushafText(size, dark)));
      spans.clear();
    }

    for (final a in list) {
      if (a.ayah == 1) {
        flush();
        blocks.add(_surahBanner(a.surah, dark));
        if (a.surah != 1 && a.surah != 9) {
          blocks.add(Text('بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ', textAlign: TextAlign.center, style: mushafText(size, dark)));
        }
      }
      final ref = (a.surah, a.ayah);
      final hl = _playing == ref || (_playing == null && _selected == ref);
      spans.add(TextSpan(
        text: '${a.text} ',
        style: hl ? const TextStyle(backgroundColor: MushafColors.highlight) : null,
        recognizer: TapGestureRecognizer()..onTap = () => _ayahMenu(a),
      ));
      spans.add(TextSpan(
        text: '﴿${digits(a.ayah, true)}﴾ ',
        style: TextStyle(color: dark ? const Color(0xFF7FB2EA) : MushafColors.blue, backgroundColor: hl ? MushafColors.highlight : null),
      ));
    }
    flush();

    final juz = list.first.juz;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Container(
            decoration: BoxDecoration(
              color: dark ? MushafColors.paperDark : MushafColors.paper,
              border: Border.all(color: MushafColors.blue, width: 3),
              borderRadius: BorderRadius.circular(6),
              boxShadow: const [BoxShadow(color: Color(0x33123E73), blurRadius: 14, offset: Offset(0, 4))],
            ),
            padding: const EdgeInsets.all(5),
            child: Container(
              decoration: BoxDecoration(border: Border.all(color: MushafColors.blue.withAlpha(150), width: 1)),
              child: Stack(children: [
                for (final (top, start, fx, fy) in [(true, true, false, false), (true, false, true, false), (false, true, false, true), (false, false, true, true)])
                  Positioned.directional(
                    textDirection: TextDirection.rtl,
                    top: top ? 0 : null,
                    bottom: top ? null : 0,
                    start: start ? 0 : null,
                    end: start ? null : 0,
                    width: 46,
                    child: Opacity(opacity: .7, child: Transform.flip(flipX: fx, flipY: fy, child: SvgPicture.asset('assets/art/corner_blue.svg'))),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    // ترويسة الصفحة: السورة والجزء
                    Row(textDirection: TextDirection.rtl, children: [
                      Text(s.repo.surah(list.first.surah).nameAr, style: GoogleFonts.amiri(color: MushafColors.blue, fontWeight: FontWeight.w700)),
                      const Spacer(),
                      Text('الجزء ${digits(juz, true)}', style: GoogleFonts.amiri(color: MushafColors.blue, fontWeight: FontWeight.w700)),
                    ]),
                    const Divider(color: MushafColors.blue, height: 10),
                    ...blocks,
                    const SizedBox(height: 8),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                        decoration: BoxDecoration(border: Border.all(color: MushafColors.blue), borderRadius: BorderRadius.circular(14), color: MushafColors.blueSoft),
                        child: Text(digits(p, true), style: const TextStyle(color: MushafColors.blueDeep, fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _surahBanner(int surah, bool dark) => Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF1B3550) : MushafColors.blueSoft,
          border: Border.all(color: MushafColors.blue, width: 2),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text('سُورَةُ ${AppScope.of(context).repo.surah(surah).nameAr}', textAlign: TextAlign.center, style: GoogleFonts.amiri(fontSize: 22, fontWeight: FontWeight.w700, color: dark ? const Color(0xFFBFD8F2) : MushafColors.blueDeep)),
      );
}
