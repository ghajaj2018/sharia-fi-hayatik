import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../config.dart';
import '../logic/ayah_boxes.dart';
import '../logic/downloads.dart';

/// صفحة المصحف الحقيقية: صورة الصفحة من طبعة مصحف المدينة النبوية (المجمع) كما هي بايتاً ببايت،
/// مضمّنة في التطبيق (تعمل بلا إنترنت)،
/// وفوقها مؤشر الآية (طبقة شفافة) ولمس الآية لاختيارها.
class MushafImagePage extends StatelessWidget {
  final int page;
  final PageBoxes boxes;
  final int? highlight; // ترتيب الآية في الصفحة
  final void Function(int index) onTapAyah;
  final Widget fallback; // عند غياب الصورة
  const MushafImagePage({super.key, required this.page, required this.boxes, required this.highlight, required this.onTapAyah, required this.fallback});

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
              if (k != null) onTapAyah(k);
            },
            child: ClipRect(
              child: Stack(clipBehavior: Clip.hardEdge, children: [
                Positioned(
                  left: -crop.left * fw,
                  top: -crop.top * fh,
                  width: fw,
                  height: fh,
                  child: Stack(fit: StackFit.expand, children: [
                    if (Flavor.lite)
                      _LitePage(page: page, ext: boxes.ext, fallback: fallback)
                    else
                      Image.asset(asset(page, boxes.ext), fit: BoxFit.fill, gaplessPlayback: true, errorBuilder: (_, __, ___) => fallback),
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
