// القراءة بالتمرير التلقائي (طلب الشيخ وحيد بمقطع أرسله المالك ٢٤ ديسمبر ٢٠٢٦ ١١:٣٧ ص: «الشيخ وحيد يريد مثل هذا في القرآن»):
// صفحات المصحف متتابعة من أعلى إلى أسفل، وتتحرك وحدها بسرعة يختارها القارئ (+ / −)، مع تشغيل وإيقاف مؤقت وإيقاف.
// الصفحات هي صور مصحف المدينة نفسها دون أي تغيير.
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../logic/ayah_boxes.dart';
import '../logic/native.dart';
import '../state.dart';
import '../logic/mushaf.dart' show mushafPages, PageAyah;
import '../util/arabic.dart' show digits;
import 'mushaf_image.dart';
import '../data/quran_remote.dart';

/// سرعة القراءة من ١ إلى ١٥ (أمر المالك ٢٥ ديسمبر: «اريد زيادة السرعة الى 15»)، وكل درجة تساوي هذا القدر من النقاط في الثانية.
const autoScrollStep = 3.0;

class MushafAutoScrollScreen extends StatefulWidget {
  final int page;
  const MushafAutoScrollScreen({super.key, required this.page});
  @override
  State<MushafAutoScrollScreen> createState() => _MushafAutoScrollState();
}

class _MushafAutoScrollState extends State<MushafAutoScrollScreen> with SingleTickerProviderStateMixin {
  final _sc = ScrollController();
  late final Ticker _ticker = createTicker(_tick);
  Map<int, PageBoxes>? _boxes;
  bool _playing = false, _jumped = false;
  int _speed = 4;
  Duration _last = Duration.zero;
  String? _flash; // «سرعة القراءة (n)» لحظة التغيير
  AppState? _st;
  AppState get _s => _st!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_st == null) {
      _st = AppScope.of(context);
      _speed = (_s.prefs.getInt('autoScrollSpeed') ?? 4).clamp(1, 15);
      _pointer = _s.prefs.getBool('scrollPointer') ?? true;
      _lineY = (_s.prefs.getDouble('scrollPointerY') ?? .33).clamp(.12, .85);
    }
  }

  // أمر المالك (٢٦ ديسمبر ٨:٠٧ ص و٨:٢٨ ص بالصورة المعتمدة): «اريد مع التمرير مؤشر قراءة الآيات»
  // شريط ذهبي شفاف ثابت (يُسحب لأعلى وأسفل)، وفوقه اسم السورة ورقم الآية التي تحته، ويُخفى ويُظهر من زر «المؤشر».
  double _lineY = .33; // موضع الشريط من ارتفاع الشاشة
  bool _pointer = true;
  String? _cur;
  int? _hp, _hk; // الصفحة وترتيب الآية المظلَّلة فيها
  double _viewH = 600, _w = 400;
  final _remote = QuranRemote();
  final Map<int, List<PageAyah>> _ay = {};
  final Set<int> _ayLoading = {};

  void _updatePointer() {
    final b = _boxes;
    if (b == null || !_sc.hasClients || !_pointer) return;
    var y = _sc.offset + _lineY * _viewH, top = 0.0;
    for (var p = 1; p <= mushafPages; p++) {
      final bx = b[p];
      final h = _h(bx, _w);
      if (y < top + h) {
        if (bx == null) return;
        final py = bx.toPage(Offset(.5, (y - top) / h)).dy;
        int? k;
        var best = -1.0;
        for (var i = 0; i < bx.markers.length; i++) {
          for (final r in bx.rectsFor(i)) {
            if (py >= r.top && py <= r.bottom && r.right > best) {
              best = r.right;
              k = i;
            }
          }
        }
        if (k == null) return;
        if (p != _hp || k != _hk) setState(() {
          _hp = p;
          _hk = k;
        });
        final list = _ay[p];
        if (list == null) {
          if (_ayLoading.add(p)) {
            _remote.page(p).then((l) {
              _ayLoading.remove(p);
              if (l != null && mounted) {
                _ay[p] = l;
                _updatePointer();
              }
            });
          }
          return;
        }
        if (list.length != bx.markers.length || k >= list.length) return;
        final a = list[k];
        final t = '${_s.repo.surah(a.surah).name(true)} · الآية ${digits(a.ayah, true)}';
        if (t != _cur) setState(() => _cur = t);
        return;
      }
      top += h;
    }
  }

  @override
  void initState() {
    super.initState();
    _sc.addListener(_updatePointer);
    AyahBoxes.load().then((b) {
      if (mounted) setState(() => _boxes = b);
    });
    NativeBridge.keepScreenOn(true);
  }

  @override
  void dispose() {
    _hideT?.cancel();
    _ticker.dispose();
    _sc.removeListener(_updatePointer);
    _sc.dispose();
    NativeBridge.keepScreenOn(_st?.keepScreenOn ?? true);
    super.dispose();
  }

  /// أمر الشيخ وحيد (٣٠ ديسمبر ٤:٢٤ ص): «اجعل المصحف يتحرك بإصبعك إلى أعلى أو أسفل حتى أثناء تحركه»
  /// ما دام الإصبع على الشاشة يقف التمرير التلقائي، ثم يكمل من حيث تركه الإصبع.
  bool _dragging = false;

  bool _onScroll(ScrollNotification n) {
    if (n is ScrollStartNotification && n.dragDetails != null) {
      _dragging = true;
    } else if (n is ScrollEndNotification && _dragging) {
      _dragging = false;
    }
    return false;
  }

  void _tick(Duration t) {
    final dt = (t - _last).inMicroseconds / 1e6;
    _last = t;
    if (_dragging) return;
    if (!_sc.hasClients || dt <= 0 || dt > .5) return;
    final max = _sc.position.maxScrollExtent;
    final next = (_sc.offset + _speed * autoScrollStep * dt).clamp(0.0, max);
    _sc.jumpTo(next);
    if (next >= max) _pause();
  }

  // أمر المالك (٢٤ ديسمبر ٩:١٢ م): «اريد هذه الايقونه متحركه وتظهر وتختفي»
  // الشريط يُسحب بالإصبع إلى أي مكان، ويختفي وحده أثناء القراءة بعد ثلاث ثوانٍ، ولمسة على الصفحة تُظهره أو تخفيه.
  Offset _barShift = Offset.zero;
  bool _barShown = true;
  Timer? _hideT;

  void _showBar() {
    _hideT?.cancel();
    if (!_barShown && mounted) setState(() => _barShown = true);
    if (_playing) _hideT = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _barShown = false);
    });
  }

  // أمر الشيخ وحيد (٣٠ ديسمبر ٤:٢٤ ص): «اجعل لمسه لأي مكان في المصحف توقفه ولمسه تحركه، مع ظهور الأيقونة
  // عند اللمسة الأولى التي توقفه واختفاؤها عند اللمسة الثانية التي تحركه... مثل المصحف الثاني تماماً»
  void _tapPage() {
    if (_playing) {
      _pause(); // اللمسة الأولى: يقف، وتظهر الأيقونات
    } else {
      _play(); // اللمسة الثانية: يتحرك، وتختفي الأيقونات
      _hideT?.cancel();
      setState(() => _barShown = false);
    }
  }

  void _play() {
    _last = Duration.zero;
    if (!_ticker.isActive) _ticker.start();
    setState(() => _playing = true);
    _showBar();
  }

  void _pause() {
    if (_ticker.isActive) _ticker.stop();
    _hideT?.cancel();
    if (mounted) setState(() => (_playing = false, _barShown = true));
  }

  void _stop() {
    _pause();
    Navigator.of(context).maybePop();
  }

  void _setSpeed(int v) {
    final x = v.clamp(1, 15);
    _s.prefs.setInt('autoScrollSpeed', x);
    _showBar();
    setState(() {
      _speed = x;
      _flash = 'سرعة القراءة (${digits(x, true)})';
    });
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _flash = null);
    });
  }

  double _h(PageBoxes? b, double w) => w / (b?.shownAspect ?? .66);

  @override
  Widget build(BuildContext context) {
    final s = _s;
    final b = _boxes;
    return Scaffold(
      backgroundColor: const Color(0xFFFFFDF3),
      appBar: AppBar(title: const Text('القراءة بالتمرير التلقائي')),
      body: b == null
          ? const Center(child: CircularProgressIndicator())
          : LayoutBuilder(builder: (context, c) {
              final w = c.maxWidth;
              _w = w;
              _viewH = c.maxHeight;
              if (!_jumped) {
                _jumped = true;
                var y = 0.0;
                for (var p = 1; p < widget.page; p++) {
                  y += _h(b[p], w);
                }
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (_sc.hasClients) _sc.jumpTo(y.clamp(0, _sc.position.maxScrollExtent));
                  _updatePointer();
                });
              }
              return Stack(children: [
                NotificationListener<ScrollNotification>(
                  onNotification: _onScroll,
                  child: ListView.builder(
                  key: const Key('mushafAutoList'),
                  controller: _sc,
                  itemCount: mushafPages,
                  itemBuilder: (context, i) {
                    final p = i + 1, bx = b[p];
                    return SizedBox(
                      width: w,
                      height: _h(bx, w),
                      child: bx == null
                          ? const SizedBox()
                          : MushafImagePage(
                              page: p,
                              boxes: bx,
                              highlight: _pointer && p == _hp ? _hk : null,
                              onTapAyah: (_) => _tapPage(),
                              onTapEmpty: _tapPage,
                              fallback: const SizedBox(),
                              tint: s.mushafTint,
                              bold: s.mushafBold,
                            ),
                    );
                  },
                ),
                ),
                if (_pointer) ...[
                  Positioned(
                    top: _lineY * c.maxHeight - 23,
                    left: 0,
                    right: 0,
                    height: 46,
                    child: GestureDetector(
                      // اسحب الشريط لأعلى أو أسفل ليناسب عين القارئ
                      onVerticalDragUpdate: (d) {
                        setState(() => _lineY = (_lineY + d.delta.dy / c.maxHeight).clamp(.12, .85));
                        _updatePointer();
                      },
                      onVerticalDragEnd: (_) => _s.prefs.setDouble('scrollPointerY', _lineY),
                      child: Stack(clipBehavior: Clip.none, children: [
                        Positioned.fill(
                          child: Semantics(
                            label: 'مؤشر قراءة الآيات',
                            // أمر المالك (٢٦ ديسمبر ١٠:٤٨ ص بصورة): «اريد نفس المؤشر هذا في التمرير»
                            // فلا شريط فوق الكتابة: الآية نفسها تُظلَّل كمؤشر القراءة في المصحف، ويبقى السهم الجانبي لتحريك موضع القراءة.
                            child: const SizedBox.expand(),
                          ),
                        ),
                        const Positioned(right: 0, top: 9, child: Icon(Icons.arrow_left_rounded, size: 34, color: Color(0xFFE0A800))),
                      ]),
                    ),
                  ),
                  if (_cur != null)
                    Positioned(
                      top: 8, // أعلى الشاشة حتى لا يغطي الآية المظلَّلة
                      left: 0,
                      right: 0,
                      child: IgnorePointer(
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0E5A32),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: const Color(0xFFC9A84A), width: 2),
                            ),
                            child: Text(_cur!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
                          ),
                        ),
                      ),
                    ),
                ],
                if (_flash != null)
                  Positioned(
                    bottom: 96,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(16)),
                        child: Text(_flash!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ),
                Positioned(
                  bottom: 24,
                  left: 0,
                  right: 0,
                  child: Transform.translate(
                    offset: _barShift,
                    child: IgnorePointer(
                    ignoring: !_barShown,
                    child: AnimatedOpacity(
                    opacity: _barShown ? 1 : 0,
                    duration: const Duration(milliseconds: 350),
                    child: Center(
                    child: GestureDetector(
                    // اسحب الشريط إلى أي مكان في الشاشة
                    onPanUpdate: (d) {
                      final size = MediaQuery.sizeOf(context);
                      setState(() => _barShift = Offset(
                            (_barShift.dx + d.delta.dx).clamp(-size.width / 2 + 60, size.width / 2 - 60),
                            (_barShift.dy + d.delta.dy).clamp(-size.height + 200, 0),
                          ));
                      _showBar();
                    },
                    // أمر المالك (٣١ ديسمبر ١١:٢٥ ص): «غيّر شكل أيقونة التمرير بشكل أفضل وأسهل» —
                    // صفّ للتحكم (إنهاء، تشغيل كبير، المؤشر) وتحته شريط السرعة بين «أبطأ» و«أسرع» مع رقمها
                    child: Container(
                      key: const Key('scrollBar'),
                      width: 230, // أصغر (أمر المالك ٣١ ديسمبر ١١:٣٠ ص)، ويختفي ويظهر كما كان
                      padding: const EdgeInsets.fromLTRB(6, 4, 6, 2),
                      decoration: BoxDecoration(
                        color: const Color(0xF5F4F9FD), // فاتح (أمر المالك ٣١ ديسمبر ١١:٢٨ ص)
                        border: Border.all(color: const Color(0xFFBFD7EA)),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 12, offset: Offset(0, 4))],
                      ),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                          _btn(Icons.stop_rounded, 'إيقاف', _stop),
                          _btn(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded, _playing ? 'إيقاف مؤقت' : 'تشغيل', () => _playing ? _pause() : _play(), big: true),
                          _btn(_pointer ? Icons.visibility_off_rounded : Icons.visibility_rounded, _pointer ? 'إخفاء المؤشر' : 'إظهار المؤشر', () {
                            setState(() => _pointer = !_pointer);
                            _s.prefs.setBool('scrollPointer', _pointer);
                            if (_pointer) WidgetsBinding.instance.addPostFrameCallback((_) => _updatePointer());
                            _showBar();
                          }),
                        ]),
                        const SizedBox(height: 2),
                        // أمر المالك (١ يناير ٢٠٢٧ ٢:٥٠ م): «أسرع» مع + على اليمين و«أبطأ» مع − على اليسار، والدوائر واضحة مثل «تشغيل»
                        Row(children: [
                          _small(Icons.add_rounded, 'أسرع', () => _setSpeed(_speed + 1)),
                          Expanded(
                            child: Column(mainAxisSize: MainAxisSize.min, children: [
                              ExcludeSemantics(
                                child: Text('السرعة ${digits(_speed, true)}', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 12) // خط التعريف سميك أسود (أمر المالك ١ يناير ٢٠٢٧ ٢:٥٣ م)),
                              ),
                              SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  trackHeight: 4,
                                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                                  activeTrackColor: const Color(0xFFF2C14E),
                                  inactiveTrackColor: const Color(0xFFD5E3EF),
                                  thumbColor: const Color(0xFF2B6C9E),
                                  overlayShape: SliderComponentShape.noOverlay,
                                ),
                                child: Directionality(
                                  // الأبطأ يساراً والأسرع يميناً، مثل الزرّين
                                  textDirection: TextDirection.ltr,
                                  child: Slider(
                                  key: const Key('scrollSpeed'),
                                  min: 1,
                                  max: 15,
                                  divisions: 14,
                                  value: _speed.toDouble(),
                                  semanticFormatterCallback: (v) => 'السرعة ${v.round()}',
                                  onChanged: (v) => _setSpeed(v.round()),
                                ),
                                ),
                              ),
                            ]),
                          ),
                          _small(Icons.remove_rounded, 'أبطأ', () => _setSpeed(_speed - 1)),
                        ]),
                      ]),
                    ),
                    ),
                    ),
                    ),
                    ),
                  ),
                ),
              ]);
            }),
    );
  }

  Widget _small(IconData i, String tip, VoidCallback f) => Column(mainAxisSize: MainAxisSize.min, children: [
        Material(
          color: const Color(0xFF4A86B8),
          shape: const CircleBorder(),
          child: IconButton(tooltip: tip, onPressed: f, visualDensity: VisualDensity.compact, padding: EdgeInsets.zero, constraints: const BoxConstraints.tightFor(width: 30, height: 30), icon: Icon(i, color: Colors.white, size: 20)),
        ),
        ExcludeSemantics(child: Text(tip, style: const TextStyle(color: Colors.black, fontSize: 11, fontWeight: FontWeight.w900))),
      ]);

  // أمر المالك (الصورة المعتمدة ٢٥ ديسمبر): تحت كل زر اسمه
  Widget _btn(IconData i, String tip, VoidCallback f, {bool big = false}) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Material(
            color: big ? const Color(0xFF2B6C9E) : const Color(0xFF4A86B8),
            shape: const CircleBorder(),
            child: IconButton(
              tooltip: tip,
              onPressed: f,
              padding: EdgeInsets.zero,
              constraints: BoxConstraints.tightFor(width: big ? 46 : 34, height: big ? 46 : 34),
              icon: Icon(i, color: Colors.white, size: big ? 28 : 20),
            ),
          ),
          ExcludeSemantics(child: Text(tip, style: const TextStyle(color: Colors.black, fontSize: 11, fontWeight: FontWeight.w900))),
        ]),
      );
}
