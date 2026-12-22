// البراويز الإسلامية للبطاقات الدعوية (أمر المالك ٢١ ديسمبر ٢٠٢٦ ٢٢:٠٠):
// «اريد ان تعرض عليه عدد من البراويز الاسلاميه وكما نوعت الخط يجب ان تنوع في البراويز والمستخدم يختار».
// كل برواز يُرسم بالكود (بلا صور)، فيبقى واضحاً في أي مقاس، ويُحفظ ويُشارك مع البطاقة.
import 'dart:math';
import 'package:flutter/material.dart';

const _green = Color(0xFF0E5A32), _gold = Color(0xFFC9A84A), _navy = Color(0xFF1B3A6B), _turq = Color(0xFF2A9D9F), _brown = Color(0xFF7A4E1D);

/// المسافة بين حافة البطاقة والنص (نسبةً إلى بطاقة عرضها ٣٦٠).
double frameInset(int style) => style == 0 ? 14 : style >= 6 ? 48 : 34;

/// خلفية البطاقة داخل البرواز.
Color frameBackground(int style) => style == 0 ? Colors.white : const Color(0xFFFFFDF6);

class IslamicFramePainter extends CustomPainter {
  final int style;
  const IslamicFramePainter(this.style);

  @override
  void paint(Canvas c, Size s) {
    final u = s.width / 360;
    final r = Offset.zero & s;
    switch (style) {
      case 1:
        _greenGold(c, r, u);
      case 2:
        _mihrab(c, r, u);
      case 3:
        _starBand(c, r, u);
      case 4:
        _ottoman(c, r, u);
      case 5:
        _arches(c, r, u);
    }
  }

  Paint _stroke(Color col, double w) => Paint()
    ..color = col
    ..style = PaintingStyle.stroke
    ..strokeWidth = w;
  Paint _fill(Color col) => Paint()..color = col;

  /// نجمة ثمانية: مربعان متقاطعان ودائرتان في الوسط.
  void _star(Canvas c, Offset o, double rad, Color fill, Color line, double u) {
    for (final a in [0.0, pi / 4]) {
      final p = Path();
      for (var i = 0; i < 4; i++) {
        final t = a + i * pi / 2 + pi / 4;
        final q = o + Offset(cos(t), sin(t)) * rad;
        i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
      }
      p.close();
      c.drawPath(p, _fill(fill));
      c.drawPath(p, _stroke(line, 1.2 * u));
    }
    c.drawCircle(o, rad * .42, _fill(line));
    c.drawCircle(o, rad * .2, _fill(fill));
  }

  // ١) الأخضر والذهبي: إطار أخضر عريض، وخط ذهبي، وخط متقطع، ونجمة في كل زاوية
  void _greenGold(Canvas c, Rect r, double u) {
    c.drawRect(r.deflate(5 * u), _stroke(_green, 10 * u));
    c.drawRect(r.deflate(14 * u), _stroke(_gold, 2.5 * u));
    final d = r.deflate(19 * u);
    final dash = _stroke(_gold, 1.2 * u);
    for (var x = d.left; x < d.right; x += 8 * u) {
      c.drawLine(Offset(x, d.top), Offset(min(x + 4 * u, d.right), d.top), dash);
      c.drawLine(Offset(x, d.bottom), Offset(min(x + 4 * u, d.right), d.bottom), dash);
    }
    for (var y = d.top; y < d.bottom; y += 8 * u) {
      c.drawLine(Offset(d.left, y), Offset(d.left, min(y + 4 * u, d.bottom)), dash);
      c.drawLine(Offset(d.right, y), Offset(d.right, min(y + 4 * u, d.bottom)), dash);
    }
    for (final o in [r.topLeft, r.topRight, r.bottomLeft, r.bottomRight]) {
      final p = Offset(o.dx == 0 ? 10 * u : r.right - 10 * u, o.dy == 0 ? 10 * u : r.bottom - 10 * u);
      _star(c, p, 13 * u, _gold, _green, u);
    }
  }

  // ٢) المحراب: قوس مدبّب في الأعلى، وما حوله أخضر فاتح، بإطار ذهبي
  void _mihrab(Canvas c, Rect r, double u) {
    final outer = r.deflate(4 * u);
    final inner = r.deflate(16 * u);
    final shoulder = inner.top + 52 * u;
    final arch = Path()
      ..moveTo(inner.left, inner.bottom)
      ..lineTo(inner.left, shoulder)
      ..quadraticBezierTo(inner.left, inner.top + 6 * u, inner.center.dx, inner.top)
      ..quadraticBezierTo(inner.right, inner.top + 6 * u, inner.right, shoulder)
      ..lineTo(inner.right, inner.bottom)
      ..close();
    final ring = Path.combine(PathOperation.difference, Path()..addRect(outer), arch);
    c.drawPath(ring, _fill(const Color(0xFFDCEBD9)));
    c.drawRect(outer, _stroke(_green, 6 * u));
    c.drawPath(arch, _stroke(_gold, 3 * u));
    c.drawPath(arch.shift(Offset.zero), _stroke(_green, 1 * u));
    _star(c, Offset(inner.center.dx, inner.top - 4 * u), 9 * u, _gold, _green, u);
    for (final x in [outer.left + 12 * u, outer.right - 12 * u]) {
      c.drawCircle(Offset(x, outer.bottom - 12 * u), 5 * u, _fill(_gold));
    }
  }

  // ٣) شريط النجوم: شريط أخضر عليه نجوم ذهبية متتابعة
  void _starBand(Canvas c, Rect r, double u) {
    final band = 22 * u;
    final ring = Path.combine(PathOperation.difference, Path()..addRect(r), Path()..addRect(r.deflate(band)));
    c.drawPath(ring, _fill(_green));
    c.drawRect(r.deflate(band + 2 * u), _stroke(_gold, 1.5 * u));
    final n = 9;
    final step = (r.width - band) / (n - 1);
    for (var i = 0; i < n; i++) {
      final t = band / 2 + i * step;
      for (final o in [Offset(t, band / 2), Offset(t, r.bottom - band / 2), Offset(band / 2, t), Offset(r.right - band / 2, t)]) {
        _star(c, o, 7.5 * u, _gold, _green, u);
      }
    }
  }

  // ٤) العثماني الأزرق: إطار كحلي مزدوج بخط فيروزي، ووردة في كل زاوية
  void _ottoman(Canvas c, Rect r, double u) {
    c.drawRect(r.deflate(4 * u), _stroke(_navy, 8 * u));
    c.drawRect(r.deflate(12 * u), _stroke(_turq, 2 * u));
    c.drawRect(r.deflate(17 * u), _stroke(_navy, 1.2 * u));
    for (final o in [Offset(22 * u, 22 * u), Offset(r.right - 22 * u, 22 * u), Offset(22 * u, r.bottom - 22 * u), Offset(r.right - 22 * u, r.bottom - 22 * u)]) {
      c.drawCircle(o, 15 * u, _fill(Colors.white));
      for (var i = 0; i < 8; i++) {
        c.save();
        c.translate(o.dx, o.dy);
        c.rotate(i * pi / 4);
        c.drawOval(Rect.fromCenter(center: Offset(0, -8 * u), width: 7 * u, height: 14 * u), _fill(i.isEven ? _navy : _turq));
        c.restore();
      }
      c.drawCircle(o, 4.5 * u, _fill(_gold));
    }
    // زخرفة صغيرة في منتصف كل ضلع
    for (final o in [Offset(r.center.dx, 12 * u), Offset(r.center.dx, r.bottom - 12 * u), Offset(12 * u, r.center.dy), Offset(r.right - 12 * u, r.center.dy)]) {
      c.save();
      c.translate(o.dx, o.dy);
      c.rotate(pi / 4);
      c.drawRect(Rect.fromCenter(center: Offset.zero, width: 10 * u, height: 10 * u), _fill(_turq));
      c.restore();
      c.drawCircle(o, 2.5 * u, _fill(_gold));
    }
  }

  // ٥) الأقواس: صف من الأقواس الذهبية على الحافة الداخلية، بإطار بني
  void _arches(Canvas c, Rect r, double u) {
    c.drawRect(r.deflate(3 * u), _stroke(_brown, 6 * u));
    final d = r.deflate(10 * u);
    c.drawRect(d, _stroke(_gold, 2 * u));
    const n = 12;
    final w = d.width / n;
    final p = _stroke(_gold, 2 * u);
    final dot = _fill(_brown);
    for (var i = 0; i < n; i++) {
      final x = d.left + i * w;
      final y = d.top + i * w;
      c.drawArc(Rect.fromLTWH(x, d.top - w / 2, w, w), 0, pi, false, p);
      c.drawArc(Rect.fromLTWH(x, d.bottom - w / 2, w, w), pi, pi, false, p);
      c.drawArc(Rect.fromLTWH(d.left - w / 2, y, w, w), -pi / 2, pi, false, p);
      c.drawArc(Rect.fromLTWH(d.right - w / 2, y, w, w), pi / 2, pi, false, p);
      c.drawCircle(Offset(x + w / 2, d.top + w / 2 + 2 * u), 1.6 * u, dot);
      c.drawCircle(Offset(x + w / 2, d.bottom - w / 2 - 2 * u), 1.6 * u, dot);
      c.drawCircle(Offset(d.left + w / 2 + 2 * u, y + w / 2), 1.6 * u, dot);
      c.drawCircle(Offset(d.right - w / 2 - 2 * u, y + w / 2), 1.6 * u, dot);
    }
  }

  @override
  bool shouldRepaint(IslamicFramePainter old) => old.style != style;
}
