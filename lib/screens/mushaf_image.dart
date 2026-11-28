import 'package:flutter/material.dart';
import '../logic/ayah_boxes.dart';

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
    return Center(
      child: AspectRatio(
        aspectRatio: boxes.aspect,
        child: LayoutBuilder(builder: (context, c) {
          final size = Size(c.maxWidth, c.maxHeight);
          return GestureDetector(
            onTapUp: (d) {
              final k = boxes.hit(Offset(d.localPosition.dx / size.width, d.localPosition.dy / size.height));
              if (k != null) onTapAyah(k);
            },
            child: Stack(fit: StackFit.expand, children: [
              Image.asset(asset(page, boxes.ext), fit: BoxFit.fill, gaplessPlayback: true, errorBuilder: (_, __, ___) => fallback),
              if (highlight != null) CustomPaint(painter: _Pointer(boxes.rectsFor(highlight!))),
            ]),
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
