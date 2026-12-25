// القراءة بالتمرير التلقائي (طلب الشيخ وحيد بمقطع أرسله المالك ٢٤ ديسمبر ٢٠٢٦ ١١:٣٧ ص: «الشيخ وحيد يريد مثل هذا في القرآن»):
// صفحات المصحف متتابعة من أعلى إلى أسفل، وتتحرك وحدها بسرعة يختارها القارئ (+ / −)، مع تشغيل وإيقاف مؤقت وإيقاف.
// الصفحات هي صور مصحف المدينة نفسها دون أي تغيير.
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../logic/ayah_boxes.dart';
import '../logic/native.dart';
import '../state.dart';
import '../logic/mushaf.dart' show mushafPages;
import '../util/arabic.dart' show digits;
import 'mushaf_image.dart';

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
    }
  }

  @override
  void initState() {
    super.initState();
    AyahBoxes.load().then((b) {
      if (mounted) setState(() => _boxes = b);
    });
    NativeBridge.keepScreenOn(true);
  }

  @override
  void dispose() {
    _hideT?.cancel();
    _ticker.dispose();
    _sc.dispose();
    NativeBridge.keepScreenOn(_st?.keepScreenOn ?? true);
    super.dispose();
  }

  void _tick(Duration t) {
    final dt = (t - _last).inMicroseconds / 1e6;
    _last = t;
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

  void _tapPage() {
    if (_barShown && _playing) {
      _hideT?.cancel();
      setState(() => _barShown = false);
    } else {
      _showBar();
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
              if (!_jumped) {
                _jumped = true;
                var y = 0.0;
                for (var p = 1; p < widget.page; p++) {
                  y += _h(b[p], w);
                }
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (_sc.hasClients) _sc.jumpTo(y.clamp(0, _sc.position.maxScrollExtent));
                });
              }
              return Stack(children: [
                ListView.builder(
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
                              highlight: null,
                              onTapAyah: (_) => _tapPage(),
                              onTapEmpty: _tapPage,
                              fallback: const SizedBox(),
                              tint: s.mushafTint,
                            ),
                    );
                  },
                ),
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
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      decoration: BoxDecoration(color: const Color(0xEE2B6C9E), borderRadius: BorderRadius.circular(32)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        _btn(Icons.add_rounded, 'أسرع', () => _setSpeed(_speed + 1)),
                        _btn(Icons.stop_rounded, 'إيقاف', _stop),
                        _btn(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded, _playing ? 'إيقاف مؤقت' : 'تشغيل', () => _playing ? _pause() : _play(), big: true),
                        _btn(Icons.remove_rounded, 'أبطأ', () => _setSpeed(_speed - 1)),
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

  // أمر المالك (الصورة المعتمدة ٢٥ ديسمبر): تحت كل زر اسمه
  Widget _btn(IconData i, String tip, VoidCallback f, {bool big = false}) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Material(
            color: big ? Colors.white : const Color(0x33FFFFFF),
            shape: const CircleBorder(),
            child: IconButton(
              tooltip: tip,
              onPressed: f,
              icon: Icon(i, color: big ? const Color(0xFF2B6C9E) : Colors.white, size: big ? 30 : 24),
            ),
          ),
          ExcludeSemantics(child: Text(tip, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700))),
        ]),
      );
}
