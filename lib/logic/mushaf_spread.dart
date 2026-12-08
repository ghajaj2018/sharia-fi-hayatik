import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/services.dart';

/// أمر المالك (٨ ديسمبر، ط): صفحة مصحف المدينة تملأ الشاشة كاملة، وصورة الصفحة كما هي.
/// لكل صفحة من tools/mushaf_spread.py: حدود أرضية النص، ولونها، ومسارات قصّ بين الأسطر الخمسة عشر
/// تمرّ في الفراغ بين السطرين فلا تقطع حرفاً. عند العرض تُباعَد الأسطر لتملأ طول الشاشة،
/// ويُكرَّر زخرف الإطار الجانبي (دورته P) فلا يُمطّ. لا يتغيّر بكسل واحد من الكتابة.
class PageSpread {
  final double left, right, top, bottom; // أرضية النص بالبكسل في الصورة الأصلية
  final Color bg;
  final int step; // عرض درجة مسار القصّ
  final int period; // دورة زخرف الإطار الجانبي
  final int marginL, lineL, marginR, lineR; // حدّ الإطار الخارجي، وسطر علامة الحزب في الهامش (-1 لا شيء)
  final int headers; // بتات أسطر عناوين السور (إطار مزخرف): لا يُثخَّن حبرها
  final List<Uint16List> cuts; // ١٤ مساراً: لكل عمود ارتفاع القصّ
  PageSpread(this.left, this.right, this.top, this.bottom, this.bg, this.step, this.period, this.marginL, this.lineL, this.marginR, this.lineR, this.headers, this.cuts);

  bool isHeader(int line) => headers >> line & 1 == 1;

  /// حدود الأسطر المستقيمة التقريبية (لتحويل اللمس والمؤشر): B0 = أعلى النص، B15 = أسفله.
  late final List<double> bounds = [
    top,
    for (final c in cuts) c.fold<int>(0, (a, b) => a + b) / c.length,
    bottom,
  ];

  /// السطر الذي فيه الارتفاع y (بكسل الصورة الأصلية): -1 فوق النص، 15 تحته.
  int lineOf(double y) {
    if (y < top) return -1;
    if (y >= bottom) return 15;
    for (var i = 1; i < 15; i++) {
      if (y < bounds[i]) return i - 1;
    }
    return 14;
  }

  /// إزاحة الجزء الذي فيه y إلى أسفل: فراغ g بين كل سطرين، وpad فوق السطر الأول ومثله تحت الأخير
  /// (أمر المالك ٨ ديسمبر ١١:٠٨ م: «تباعد طبيعي بين الأسطر»، فما زاد عنه يكون فوق النص وتحته).
  double shift(double y, double g, [double pad = 0]) {
    final l = lineOf(y);
    return l < 0 ? 0 : l > 14 ? 14 * g + 2 * pad : pad + g * l;
  }

  /// موضع على الشاشة (بعد التباعد) ← موضعه في الصورة الأصلية. الفراغ بين سطرين يُرجع null.
  double? unshift(double yd, double g, [double pad = 0]) {
    if (yd < top) return yd;
    for (var i = 0; i < 15; i++) {
      final a = bounds[i] + pad + i * g, b = bounds[i + 1] + pad + i * g;
      if (yd < a) return null; // في الفراغ قبل السطر i
      if (yd < b) return yd - pad - i * g;
    }
    if (yd < bottom + 14 * g + 2 * pad) return null; // الفراغ تحت السطر الأخير
    return yd - 14 * g - 2 * pad;
  }

  /// مسار قصّ السطر i (من مسار أعلاه إلى مسار أسفله، بين حدّي أرضية النص).
  Path linePath(int i) {
    final p = Path();
    final n = cuts.isEmpty ? 0 : cuts[0].length;
    double xAt(int j) => (left + j * step).clamp(left, right).toDouble();
    double topY(int j) => i == 0 ? top - 1 : cuts[i - 1][j].toDouble();
    double botY(int j) => i == 14 ? bottom + 1 : cuts[i][j].toDouble();
    p.moveTo(left, topY(0));
    for (var j = 0; j < n; j++) {
      p.lineTo(xAt(j), topY(j));
      p.lineTo(xAt(j + 1), topY(j));
    }
    p.lineTo(right, topY(n - 1));
    p.lineTo(right, botY(n - 1));
    for (var j = n - 1; j >= 0; j--) {
      p.lineTo(xAt(j + 1), botY(j));
      p.lineTo(xAt(j), botY(j));
    }
    p.close();
    return p;
  }
}

class MushafSpread {
  static Map<int, PageSpread>? _all;

  static Map<int, PageSpread> parse(ByteData d) {
    final out = <int, PageSpread>{};
    if (d.lengthInBytes < 6 || String.fromCharCodes(d.buffer.asUint8List(d.offsetInBytes, 4)) != 'SPR1') return out;
    final count = d.getUint16(4, Endian.little);
    for (var k = 0; k < count; k++) {
      final page = d.getUint16(6 + k * 6, Endian.little);
      var o = d.getUint32(8 + k * 6, Endian.little);
      int u16() {
        final v = d.getUint16(o, Endian.little);
        o += 2;
        return v;
      }

      int i16() {
        final v = d.getInt16(o, Endian.little);
        o += 2;
        return v;
      }

      int u8() => d.getUint8(o++);
      int i8() => d.getInt8(o++);
      final l = u16(), r = u16(), t = u16(), b = u16();
      final bg = Color.fromARGB(255, u8(), u8(), u8());
      final step = u8(), period = u16();
      final mL = i16(), lL = i8(), mR = i16(), lR = i8();
      final hd = u16(), n = u16();
      final cuts = <Uint16List>[];
      for (var c = 0; c < 14; c++) {
        final lo = u16();
        final a = Uint16List(n);
        for (var j = 0; j < n; j++) {
          a[j] = lo + u8();
        }
        cuts.add(a);
      }
      out[page] = PageSpread(l.toDouble(), r.toDouble(), t.toDouble(), b.toDouble(), bg, step, period, mL, lL, mR, lR, hd, cuts);
    }
    return out;
  }

  static Future<Map<int, PageSpread>> load() async {
    if (_all != null) return _all!;
    try {
      return _all = parse(await rootBundle.load('assets/mushaf/spread.bin'));
    } catch (_) {
      return _all = {};
    }
  }
}
