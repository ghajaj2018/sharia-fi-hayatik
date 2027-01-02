import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../config.dart';
import '../logic/ayah_boxes.dart';
import '../logic/downloads.dart';
import '../logic/mushaf_spread.dart';
import '../logic/mushaf_tint.dart';

/// صفحة المصحف الحقيقية: صورة الصفحة من طبعة مصحف المدينة النبوية (المجمع) كما هي بايتاً ببايت،
/// مضمّنة في التطبيق (تعمل بلا إنترنت)،
/// وفوقها مؤشر الآية (طبقة شفافة) ولمس الآية لاختيارها.
class MushafImagePage extends StatelessWidget {
  final int page;
  final PageBoxes boxes;
  final int? highlight; // ترتيب الآية في الصفحة
  final void Function(int index) onTapAyah;
  final Widget fallback; // عند غياب الصورة
  final VoidCallback? onTapEmpty; // لمس خارج الآيات: إظهار الأزرار أو إخفاؤها
  final int tint; // «لوّن مصحفك»
  /// أمر المالك (٢٧ ديسمبر ٨:٥٢ م): «تغميق خط المصحف وتفتيحه غير مفعل» — الخط الغامق في كل طرق العرض
  final bool bold;
  const MushafImagePage({super.key, required this.page, required this.boxes, required this.highlight, required this.onTapAyah, required this.fallback, this.onTapEmpty, this.tint = 0, this.bold = false});

  // حبر الكتابة وحده أسود (الأرضية والزخارف الفاتحة شفافة)، يُرسم مرات بإزاحة يسيرة فيغمق الخط
  static const _ink = ColorFilter.matrix(<double>[
    0, 0, 0, 0, 0, //
    0, 0, 0, 0, 0, //
    0, 0, 0, 0, 0, //
    -1.0465, -2.0545, -0.399, 0, 525,
  ]);

  static String asset(int p, String ext) => 'assets/mushaf/pages/page${p.toString().padLeft(3, '0')}.$ext';

  @override
  Widget build(BuildContext context) {
    final crop = boxes.crop;
    return Center(
      child: AspectRatio(
        aspectRatio: boxes.shownAspect,
        child: LayoutBuilder(builder: (context, c) {
          final size = Size(c.maxWidth, c.maxHeight);
          // الصفحة كاملة بحجم أكبر، ويظهر منها إطارها المزخرف فقط (الهوامش البيضاء خارج الشاشة)
          final fw = size.width / crop.width, fh = size.height / crop.height;
          return GestureDetector(
            onTapUp: (d) {
              final k = boxes.hit(boxes.toPage(Offset(d.localPosition.dx / size.width, d.localPosition.dy / size.height)));
              if (k != null) {
                onTapAyah(k);
              } else {
                onTapEmpty?.call();
              }
            },
            child: ClipRect(
              child: Stack(clipBehavior: Clip.hardEdge, children: [
                Positioned(
                  left: -crop.left * fw,
                  top: -crop.top * fh,
                  width: fw,
                  height: fh,
                  child: Stack(fit: StackFit.expand, children: [
                    if (tintFilter(tint) != null)
                      ColorFiltered(
                        colorFilter: tintFilter(tint)!,
                        child: Flavor.lite
                            ? _LitePage(page: page, ext: boxes.ext, fallback: fallback)
                            : Image.asset(asset(page, boxes.ext), fit: BoxFit.fill, gaplessPlayback: true, errorBuilder: (_, __, ___) => fallback),
                      )
                    else if (Flavor.lite)
                      _LitePage(page: page, ext: boxes.ext, fallback: fallback)
                    else
                      Image.asset(asset(page, boxes.ext), fit: BoxFit.fill, gaplessPlayback: true, errorBuilder: (_, __, ___) => fallback),
                    if (bold && !Flavor.lite && boxes.rows.isNotEmpty)
                      Builder(builder: (_) {
                        // داخل منطقة الأسطر فقط، فلا يغمق إطار الصفحة المزخرف
                        final t = boxes.rows.map((r) => r.top).reduce((a, b) => a < b ? a : b);
                        final b = boxes.rows.map((r) => r.bottom).reduce((a, b) => a > b ? a : b);
                        // داخل أرضية النص وحدها (tx)، فالإطار الجانبي لا يسودّ ويبقى بلونه الأزرق
                        final l0 = boxes.rows.map((r) => r.left).reduce((a, b) => a < b ? a : b);
                        final r0 = boxes.rows.map((r) => r.right).reduce((a, b) => a > b ? a : b);
                        final l = boxes.textL == null ? l0 : boxes.textL! + .008;
                        final r = boxes.textR == null ? r0 : boxes.textR! - .008;
                        final img = Image.asset(asset(page, boxes.ext), fit: BoxFit.fill, gaplessPlayback: true, errorBuilder: (_, __, ___) => const SizedBox());
                        return ClipPath(
                          // بلا شريط عنوان السورة المزخرف، فيبقى بلونه الأصلي
                          clipper: _FracPathClip(Rect.fromLTRB(boxes.textL == null ? l - .004 : l, t - .01, boxes.textR == null ? r + .004 : r, b + .01),
                              [for (var i = 0; i < boxes.rows.length; i++) if (boxes.headers >> i & 1 == 1) boxes.rows[i]],
                              // الفاتحة وأول البقرة: داخل أسطر الكتابة وحدها، فالزخارف حول الدائرة تبقى بألوانها
                              boxes.textL == null ? boxes.rows : const [],
                              // دوائر أرقام الآيات على لونها الأصلي (كما في وضع ملء الشاشة)
                              [
                                for (final m in boxes.markers)
                                  Rect.fromCenter(center: Offset(m.$1, m.$2), width: boxes.r * 2.4, height: boxes.r * 2.4 * boxes.aspect),
                              ]),
                          child: Stack(fit: StackFit.expand, children: [
                            for (final o in const [Offset(.5, 0), Offset(-.5, 0), Offset(0, .5), Offset(0, -.4)])
                              Transform.translate(offset: o, child: ColorFiltered(colorFilter: _ink, child: img)),
                          ]),
                        );
                      }),
                    if (highlight != null) CustomPaint(painter: _Pointer(boxes.rectsFor(highlight!))),
                  ]),
                ),
              ]),
            ),
          );
        }),
      ),
    );
  }
}

/// صفحة المصحف ملء الشاشة (أمر المالك ط): الأسطر تتباعد لتملأ طول الشاشة، والإطار يمتدّ بتكرار زخرفه،
/// وصورة مصحف المدينة نفسها لا تُمسّ. وخيار «سميك» (أمر المالك ي): يُرسم حبر الكتابة أسود وأثخن قليلاً
/// عند العرض فقط، ودوائر أرقام الآيات والإطار والعناوين على أصلها.
class MushafSpreadPage extends StatefulWidget {
  final int page;
  final PageBoxes boxes;
  final PageSpread spread;
  final int? highlight;
  final bool bold;
  final int tint; // «لوّن مصحفك»
  final bool night; // القراءة الليلية
  final bool hide; // إخفاء الآيات وعودتها: الأسطر تظهر سطراً سطراً باللمس
  final void Function(int index) onTapAyah;
  final VoidCallback onTapEmpty; // لمس خارج الكتابة: إظهار الأزرار أو إخفاؤها
  final Widget fallback;
  const MushafSpreadPage({super.key, required this.page, required this.boxes, required this.spread, required this.highlight, required this.bold, required this.onTapAyah, required this.onTapEmpty, required this.fallback, this.tint = 0, this.night = false, this.hide = false});
  @override
  State<MushafSpreadPage> createState() => _MushafSpreadPageState();
}

class _MushafSpreadPageState extends State<MushafSpreadPage> {
  ui.Image? _img;
  bool _failed = false;
  int _shown = 0; // عدد الأسطر الظاهرة حين تكون الآيات مخفية
  ImageStream? _stream;
  ImageStreamListener? _listener;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(MushafSpreadPage old) {
    super.didUpdateWidget(old);
    if (old.page != widget.page) _load();
    if (old.page != widget.page || old.hide != widget.hide) _shown = 0;
  }

  Future<void> _load() async {
    final p = widget.page;
    ImageProvider prov;
    if (Flavor.lite) {
      final b = await _LitePageState.fetch(p, widget.boxes.ext);
      if (!mounted || widget.page != p) return;
      if (b == null) {
        setState(() => _failed = true);
        return;
      }
      prov = MemoryImage(b);
    } else {
      prov = AssetImage(MushafImagePage.asset(p, widget.boxes.ext));
    }
    _unlisten();
    final st = prov.resolve(ImageConfiguration.empty);
    final l = ImageStreamListener((info, _) {
      if (mounted && widget.page == p) setState(() => (_img = info.image, _failed = false));
    }, onError: (_, __) {
      if (mounted) setState(() => _failed = true);
    });
    st.addListener(l);
    _stream = st;
    _listener = l;
  }

  void _unlisten() {
    if (_stream != null && _listener != null) _stream!.removeListener(_listener!);
  }

  @override
  void dispose() {
    _unlisten();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final img = _img;
    if (img == null) return _failed ? widget.fallback : const SizedBox.expand();
    return LayoutBuilder(builder: (context, c) {
      final g = SpreadGeometry(Size(img.width.toDouble(), img.height.toDouble()), widget.boxes.crop, widget.spread, Size(c.maxWidth, c.maxHeight));
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (d) {
          if (widget.hide && _shown < 15) {
            setState(() => _shown++); // يظهر السطر التالي
            return;
          }
          final q = g.toSource(d.localPosition);
          final k = q == null ? null : widget.boxes.hit(Offset(q.dx / img.width, q.dy / img.height));
          k == null ? widget.onTapEmpty() : widget.onTapAyah(k);
        },
        child: CustomPaint(
          size: Size(c.maxWidth, c.maxHeight),
          painter: _SpreadPainter(img, g, widget.boxes, widget.highlight == null ? const [] : widget.boxes.rectsFor(widget.highlight!), widget.bold, widget.tint, widget.night, widget.hide ? _shown : 99),
        ),
      );
    });
  }
}

/// حساب التباعد: عرض الإطار = عرض الشاشة، وما بقي من الطول يوزَّع فراغاً بين الأسطر.
class SpreadGeometry {
  final Size image;
  final Rect crop; // بالبكسل
  final PageSpread sp;
  late final double s, ox, oy, g, pad;
  SpreadGeometry(this.image, Rect cropFrac, this.sp, Size box)
      : crop = Rect.fromLTRB(cropFrac.left * image.width, cropFrac.top * image.height, cropFrac.right * image.width, cropFrac.bottom * image.height) {
    // أمر المالك (٨ ديسمبر، المقترح ١): تباعد طبيعي بين الأسطر، وهامش أبيض ظاهر حول الإطار،
    // والصفحة تملأ المساحة حتى شريط الأيقونات. التباعد لا يزيد على ٣٠٪ من ارتفاع السطر.
    const margin = .04; // الهامش الأبيض يميناً ويساراً
    final inner = box.width * (1 - 2 * margin);
    var sc = inner / crop.width;
    if (crop.height * sc > box.height) {
      // المساحة أقصر من الصفحة: تُعرض بطولها كاملة دون تباعد
      sc = box.height / crop.height;
      s = sc;
      ox = (box.width - crop.width * sc) / 2;
      oy = 0;
      g = 0;
      pad = 0;
    } else {
      s = sc;
      ox = (box.width - crop.width * sc) / 2;
      // يبقى فوق الإطار وتحته هامش أبيض صغير مثل جانبيه، وما بقي يملأ الصفحة:
      // تباعد طبيعي بين الأسطر، ثم يمتد الإطار فوق السطر الأول وتحت الأخير
      final avail = box.height - 2 * box.width * margin * .5;
      final extra = (avail / sc - crop.height).clamp(0.0, double.infinity);
      g = (extra / 14).clamp(0.0, (sp.bottom - sp.top) / 15 * .3);
      pad = (extra - 14 * g) / 2;
      oy = (box.height - (crop.height + add) * sc) / 2;
    }
  }

  /// كل ما أُضيف إلى طول أرضية النص: فراغات الأسطر والامتداد فوق الأول وتحت الأخير.
  double get add => 14 * g + 2 * pad;

  double get midHeight => sp.bottom - sp.top + add;

  /// نقطة على الشاشة ← بكسل الصورة الأصلية، أو null إن وقعت في فراغ بين سطرين أو خارج أرضية النص.
  Offset? toSource(Offset d) {
    final x = (d.dx - ox) / s + crop.left;
    final yd = (d.dy - oy) / s + crop.top;
    if (x < sp.left || x > sp.right || yd < sp.top || yd > sp.top + midHeight) return null;
    final y = sp.unshift(yd, g, pad);
    return y == null ? null : Offset(x, y);
  }
}

class _SpreadPainter extends CustomPainter {
  final ui.Image img;
  final SpreadGeometry geo;
  final PageBoxes boxes;
  final List<Rect> hl;
  final bool bold;
  final int tint;
  final bool night;
  final int shown; // الأسطر من هذا الرقم فما بعده مخفية (عناوين السور تبقى)
  _SpreadPainter(this.img, this.geo, this.boxes, this.hl, this.bold, this.tint, this.night, this.shown);

  // القراءة الليلية: عكس الإضاءة ثم إعادة درجات الألوان، فتصير الورقة داكنة والكتابة فاتحة.
  static const _invert = ColorFilter.matrix(<double>[-1, 0, 0, 0, 255, 0, -1, 0, 0, 255, 0, 0, -1, 0, 255, 0, 0, 0, 1, 0]);

  // حبر الكتابة وحده أسود: الشفافية تزيد كلما كان البكسل أغمق، فالأرضية والزخارف الفاتحة لا تتأثر.
  static const _inkOnly = ColorFilter.matrix(<double>[
    0, 0, 0, 0, 0, //
    0, 0, 0, 0, 0, //
    0, 0, 0, 0, 0, //
    -1.0465, -2.0545, -0.399, 0, 525,
  ]);

  @override
  void paint(Canvas canvas, Size size) {
    final sp = geo.sp, c = geo.crop, g = geo.g, pad = geo.pad, add = geo.add;
    final paint = Paint()..filterQuality = FilterQuality.medium;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    // «لوّن مصحفك»: كل الرسم يمرّ بتدوير اللون (الأبيض والأسود كما هما)
    if (night) {
      canvas.saveLayer(Offset.zero & size, Paint()..colorFilter = ColorFilter.matrix(hueMatrix(180)));
      canvas.saveLayer(Offset.zero & size, Paint()..colorFilter = _invert);
    }
    final tf = tintFilter(tint);
    if (tf != null) canvas.saveLayer(Offset.zero & size, Paint()..colorFilter = tf);
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFFFFFFF)); // ورق الصفحة: الهامش الأبيض
    canvas.translate(geo.ox, geo.oy);
    canvas.scale(geo.s);
    canvas.translate(-c.left, -c.top);
    final yt = sp.top, yb = sp.bottom, mid = yb + add;

    void part(Rect clip, double dy) {
      canvas.save();
      canvas.translate(0, dy);
      canvas.clipRect(clip);
      canvas.drawImage(img, Offset.zero, paint);
      canvas.restore();
    }

    // أعلى الصفحة (اسم السورة والجزء) وأسفلها (رقم الصفحة) كما هما
    part(Rect.fromLTRB(c.left, c.top, c.right, yt), 0);
    part(Rect.fromLTRB(c.left, yb, c.right, c.bottom), add);

    // الهامشان خارج الإطار: ورق أبيض، وعلامة الحزب بجوار سطرها
    final white = Paint()..color = const Color(0xFFFFFFFF);
    for (final (x0, x1, line) in [(c.left, sp.marginL + 1.0, sp.lineL), (sp.marginR.toDouble(), c.right, sp.lineR)]) {
      if (x1 - x0 < .5) continue;
      canvas.drawRect(Rect.fromLTRB(x0, yt, x1, mid), white);
      if (line >= 0) part(Rect.fromLTRB(x0, yt, x1, yb), pad + line * g);
    }

    // الإطار الجانبي: يُمدّ بتكرار زخرفه (أو مطّ يسير إن كان الامتداد قليلاً)
    void strip(double x0, double x1) {
      if (x1 - x0 < .5) return;
      final ls = yb - yt;
      if (add < .5) {
        part(Rect.fromLTRB(x0, yt, x1, yb), 0);
        return;
      }
      if (sp.period <= 0 || (ls + add) / ls < 1.2) {
        canvas.drawImageRect(img, Rect.fromLTRB(x0, yt, x1, yb), Rect.fromLTRB(x0, yt, x1, mid), paint);
        return;
      }
      final m = (yt + ls / 2).roundToDouble(), p = sp.period.toDouble();
      canvas.drawImageRect(img, Rect.fromLTRB(x0, yt, x1, m), Rect.fromLTRB(x0, yt, x1, m + .5), paint);
      final n = (add / p).round().clamp(1, 1000);
      final h = add / n;
      for (var j = 0; j < n; j++) {
        canvas.drawImageRect(img, Rect.fromLTRB(x0, m, x1, m + p), Rect.fromLTRB(x0, m + j * h, x1, m + (j + 1) * h + .5), paint);
      }
      canvas.drawImageRect(img, Rect.fromLTRB(x0, m, x1, yb), Rect.fromLTRB(x0, m + add, x1, mid), paint);
    }

    strip(sp.marginL + 1.0, sp.left);
    strip(sp.right, sp.marginR.toDouble());

    // أرضية النص ثم الأسطر الخمسة عشر، كل سطر في موضعه الجديد
    canvas.drawRect(Rect.fromLTRB(sp.left, yt, sp.right, mid), Paint()..color = sp.bg);
    Path? disks;
    if (bold) {
      disks = Path();
      final r = boxes.r * img.width * 1.2;
      for (final m in boxes.markers) {
        disks.addOval(Rect.fromCircle(center: Offset(m.$1 * img.width, m.$2 * img.height), radius: r));
      }
    }
    final ink = Paint()
      ..filterQuality = FilterQuality.medium
      ..colorFilter = _inkOnly;
    for (var i = 0; i < 15; i++) {
      if (i >= shown && !sp.isHeader(i)) continue; // آية مخفية: تبقى أرضية الصفحة وحدها
      final path = sp.linePath(i);
      canvas.save();
      canvas.translate(0, pad + i * g);
      canvas.clipPath(path);
      canvas.drawImage(img, Offset.zero, paint);
      canvas.restore();
    }

    // مؤشر الآية
    final fill = Paint()..color = const Color(0x402E7CD6);
    for (final r in hl) {
      final px = Rect.fromLTRB(r.left * img.width, r.top * img.height, r.right * img.width, r.bottom * img.height);
      final dy = sp.shift(px.center.dy, g, pad);
      canvas.drawRRect(RRect.fromRectAndRadius(px.shift(Offset(0, dy)), const Radius.circular(6)), fill);
    }
    if (tf != null) canvas.restore();
    // الخط الأسود الأسمك فوق اللون المختار، فتبقى الكتابة سوداء في كل الألوان
    if (bold) {
      canvas.save();
      // إن كانت طبقة اللون قد أُغلقت فقد زال معها التكبير والإزاحة فيُعادان؛
      // وفي اللون الأزرق الأصلي (بلا طبقة) ما زالا قائمين فلا يُعادان (كان إعادتهما يرسم صورة مصغّرة فوق الصفحة)
      if (tf != null) {
        canvas.translate(geo.ox, geo.oy);
        canvas.scale(geo.s);
        canvas.translate(-c.left, -c.top);
      }
      for (var i = 0; i < 15; i++) {
        if (i >= shown || sp.isHeader(i)) continue;
        final path = sp.linePath(i);
        canvas.save();
        canvas.translate(0, pad + i * g);
        // داخل أرضية النص فقط بعيداً عن خط الإطار الداخلي، وبلا دوائر أرقام الآيات
        canvas.clipRect(Rect.fromLTRB(sp.left + 4, sp.top - 40, sp.right - 4, sp.bottom + 40));
        canvas.clipPath(Path.combine(PathOperation.difference, path, disks!));
        for (final o in const [Offset(.45, 0), Offset(-.45, 0), Offset(0, .45), Offset(0, -.3), Offset.zero]) {
          canvas.drawImage(img, o, ink);
        }
        canvas.restore();
      }
      canvas.restore();
    }
    if (night) {
      canvas.restore();
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SpreadPainter o) => o.img != img || o.hl != hl || o.bold != bold || o.tint != tint || o.night != night || o.shown != shown || o.geo.s != geo.s || o.geo.g != geo.g || o.geo.pad != geo.pad || o.geo.oy != geo.oy;
}

class _Pointer extends CustomPainter {
  final List<Rect> rects;
  _Pointer(this.rects);
  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = const Color(0x402E7CD6);
    for (final r in rects) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTRB(r.left * size.width, r.top * size.height, r.right * size.width, r.bottom * size.height), const Radius.circular(6)),
        fill,
      );
    }
  }

  @override
  bool shouldRepaint(_Pointer old) => old.rects != rects;
}

/// النسخة الخفيفة: صورة الصفحة من الجهاز إن حُمّلت، وإلا من الإنترنت ثم تُحفظ فتعمل بعدها دون اتصال.
class _LitePage extends StatefulWidget {
  final int page;
  final String ext;
  final Widget fallback;
  const _LitePage({required this.page, required this.ext, required this.fallback});
  @override
  State<_LitePage> createState() => _LitePageState();
}

/// صورة صفحة المصحف في النسخة الخفيفة: من الجهاز، وإلا من الإنترنت ثم تُحفظ (لـ«تحميل المصحف PDF»).
Future<Uint8List?> litePageBytes(int p) => _LitePageState.fetch(p, 'jpg');

class _LitePageState extends State<_LitePage> {
  static final _mem = <int, Uint8List>{}; // آخر الصفحات المفتوحة في الذاكرة
  static final _client = http.Client();
  static final _inflight = <int, Future<Uint8List?>>{};
  Uint8List? _b;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(_LitePage old) {
    super.didUpdateWidget(old);
    if (old.page != widget.page) {
      _b = null;
      _failed = false;
      _load();
    }
  }

  /// صفحة من الجهاز، وإلا من الإنترنت بثلاث محاولات ثم تُحفظ على الجهاز.
  static Future<Uint8List?> fetch(int p, String ext) {
    if (p < 1 || p > 604) return Future.value(null);
    final m = _mem[p];
    if (m != null) return Future.value(m);
    return _inflight[p] ??= () async {
      try {
        final rel = Downloads.mushafRel(p, ext);
        final local = await Downloads.readLocal(rel);
        Uint8List? b = local == null ? null : Uint8List.fromList(local);
        final urls = Flavor.mirrors(Downloads.mushafUrl(p, ext));
        for (var i = 0; b == null && i < 3 * urls.length; i++) {
          try {
            final r = await _client.get(Uri.parse(urls[i % urls.length])).timeout(Duration(seconds: 20 + (i ~/ urls.length) * 20));
            if (r.statusCode == 200 && r.bodyBytes.length > 1000) {
              b = r.bodyBytes;
              await Downloads.saveLocal(rel, b);
            }
          } catch (_) {}
          if (b == null) await Future.delayed(Duration(seconds: 1 + i * 2));
        }
        if (b != null) {
          _mem[p] = b;
          if (_mem.length > 14) _mem.remove(_mem.keys.first);
        }
        return b;
      } finally {
        _inflight.remove(p);
      }
    }();
  }

  Future<void> _load() async {
    final p = widget.page;
    final b = await fetch(p, widget.ext);
    if (!mounted || widget.page != p) return;
    setState(() => (_b = b, _failed = b == null));
    // تجهيز الصفحات المجاورة حتى يكون التقليب فورياً
    if (b != null) {
      for (final n in [p + 1, p - 1, p + 2]) {
        fetch(n, widget.ext);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_b != null) return Image.memory(_b!, fit: BoxFit.fill, gaplessPlayback: true);
    if (_failed) {
      // لا نعرض نصاً بديلاً بصمت: الصفحة الأصلية لم تصل، فنقول ذلك ونتيح إعادة المحاولة
      return Container(
        color: const Color(0xFFFFFDF6),
        padding: const EdgeInsets.all(24),
        alignment: Alignment.center,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.wifi_off_rounded, size: 46, color: Color(0xFF0E5A32)),
          const SizedBox(height: 12),
          Text('لم تصل صورة الصفحة ${widget.page} من مصحف المدينة',
              textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: Color(0xFF0E5A32))),
          const SizedBox(height: 8),
          const Text('هذه نسخة الهواتف القديمة: تُحمَّل الصفحة من الإنترنت أول مرة ثم تبقى على الهاتف. تأكد من الاتصال ثم أعد المحاولة، أو حمّل صفحات المصحف كلها مرة واحدة من «التحميل دون إنترنت».',
              textAlign: TextAlign.center, style: TextStyle(height: 1.7)),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () {
              setState(() => _failed = false);
              _load();
            },
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('إعادة المحاولة'),
          ),
        ]),
      );
    }
    return const Center(child: CircularProgressIndicator());
  }
}


/// قصّ بنسبة من حجم العنصر (٠..١)
class _FracPathClip extends CustomClipper<Path> {
  final Rect f;
  final List<Rect> holes;
  final List<Rect> only; // إن وُجدت: القصّ على هذه المستطيلات وحدها
  final List<Rect> disks; // دوائر تُستثنى
  const _FracPathClip(this.f, this.holes, [this.only = const [], this.disks = const []]);
  Rect _px(Rect r, Size s) => Rect.fromLTRB(r.left * s.width, r.top * s.height, r.right * s.width, r.bottom * s.height);
  @override
  Path getClip(Size s) {
    var p = Path()..addRect(_px(f, s));
    if (only.isNotEmpty) {
      final u = Path();
      for (final r in only) {
        u.addRect(_px(r, s));
      }
      p = Path.combine(PathOperation.intersect, p, u);
    }
    if (disks.isNotEmpty) {
      final dk = Path();
      for (final d in disks) {
        dk.addOval(_px(d, s));
      }
      p = Path.combine(PathOperation.difference, p, dk);
    }
    for (final h in holes) {
      p = Path.combine(PathOperation.difference, p, Path()..addRect(_px(Rect.fromLTRB(0, h.top, 1, h.bottom), s)));
    }
    return p;
  }

  @override
  bool shouldReclip(_FracPathClip o) => o.f != f || o.holes.length != holes.length;
}

