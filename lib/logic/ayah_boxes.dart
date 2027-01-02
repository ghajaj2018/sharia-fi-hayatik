import 'dart:convert';
import 'dart:ui';
import 'package:flutter/services.dart';

/// مواضع الآيات على صور صفحات المصحف الحقيقية (من tools/mushaf_pages.py ثم tools/ayah_starts.py).
/// لكل صفحة: الأسطر الخمسة عشر [أعلى، أسفل، يسار، يمين]، ودوائر أرقام الآيات بالترتيب
/// [x، y، سطر الدائرة، سطر بداية نص الآية]. كل القيم نسبية (0..1) فتصلح لأي حجم شاشة.
/// الصورة نفسها لا تُمسّ: المؤشر طبقة شفافة فوقها.
class PageBoxes {
  final List<Rect> rows;
  final List<(double x, double y, int line, int start)> markers;
  final double r; // نصف قطر الدائرة نسبةً إلى العرض
  final double aspect; // العرض ÷ الارتفاع
  final String ext;
  /// إطار الصفحة المزخرف داخل الصورة (أمر الشيخ وحيد: تكبير الصفحة لتملأ المساحة البيضاء).
  /// يُعرض هذا الجزء مكبّراً، والصورة نفسها لا تُمسّ. الافتراضي: الصورة كلها.
  final Rect crop;
  /// حدّا أرضية النص داخل الإطار (نسبة إلى العرض): لا يُثخَّن حبر خارجهما فيبقى الإطار المزخرف بلونه الأزرق الأصلي
  /// (بلاغ المالك ٢ يناير ٢٠٢٧ ٦:٠٢ ص: «صفحات المصحف فيها لون مختلف اثناء القراءة» — كان الإطار الجانبي يسودّ)
  final double? textL, textR;
  /// بتات أسطر عناوين السور (الشريط المزخرف): لا يُثخَّن حبرها فتبقى بلونها الأصلي (بلاغ المالك ٢ يناير ٦:٣٣ ص)
  final int headers;
  PageBoxes(this.rows, this.markers, this.r, this.aspect, [this.ext = 'jpg', this.crop = const Rect.fromLTRB(0, 0, 1, 1), this.textL, this.textR, this.headers = 0]);

  /// نسبة العرض إلى الارتفاع للجزء المعروض بعد التكبير.
  double get shownAspect => aspect * crop.width / crop.height;

  /// نقطة لمس داخل الجزء المعروض (0..1) ← موضعها في الصفحة كلها (0..1).
  Offset toPage(Offset shown) => Offset(crop.left + shown.dx * crop.width, crop.top + shown.dy * crop.height);

  factory PageBoxes.fromJson(Map v) => PageBoxes(
        [
          for (final q in v['rows'] as List)
            Rect.fromLTRB((q[2] as num).toDouble(), (q[0] as num).toDouble(), (q[3] as num).toDouble(), (q[1] as num).toDouble()),
        ],
        [
          for (final m in v['markers'] as List)
            ((m[0] as num).toDouble(), (m[1] as num).toDouble(), (m[2] as num).toInt(), (m[3] as num).toInt()),
        ],
        (v['r'] as num).toDouble(),
        (v['w'] as num) / (v['h'] as num),
        (v['ext'] as String?) ?? 'jpg',
        v['crop'] is List && (v['crop'] as List).length == 4
            ? Rect.fromLTRB(((v['crop'] as List)[0] as num).toDouble(), ((v['crop'] as List)[1] as num).toDouble(), ((v['crop'] as List)[2] as num).toDouble(), ((v['crop'] as List)[3] as num).toDouble())
            : const Rect.fromLTRB(0, 0, 1, 1),
        v['tx'] is List ? ((v['tx'] as List)[0] as num).toDouble() : null,
        v['tx'] is List ? ((v['tx'] as List)[1] as num).toDouble() : null,
        (v['hd'] as num?)?.toInt() ?? 0,
      );

  /// مستطيلات الآية رقم k في الصفحة: من بداية نصها إلى دائرتها (والقراءة من اليمين إلى اليسار).
  List<Rect> rectsFor(int k) {
    if (k < 0 || k >= markers.length) return const [];
    final m = markers[k];
    final sr = m.$4;
    final sx = (k > 0 && markers[k - 1].$3 == sr) ? markers[k - 1].$1 - r : rows[sr].right;
    return [
      for (var l = sr; l <= m.$3; l++)
        if ((l == sr ? sx : rows[l].right) - (l == m.$3 ? m.$1 - r : rows[l].left) > .005)
          Rect.fromLTRB(l == m.$3 ? m.$1 - r : rows[l].left, rows[l].top, l == sr ? sx : rows[l].right, rows[l].bottom),
    ];
  }

  /// أي آية تحت نقطة اللمس (نسبية)؟
  int? hit(Offset p) {
    for (var k = 0; k < markers.length; k++) {
      if (rectsFor(k).any((q) => q.contains(p))) return k;
    }
    return null;
  }
}

class AyahBoxes {
  static Map<int, PageBoxes>? _all;

  static Map<int, PageBoxes> parse(String s) {
    final out = <int, PageBoxes>{};
    (jsonDecode(s) as Map<String, dynamic>).forEach((k, v) => out[int.parse(k)] = PageBoxes.fromJson(v as Map));
    return out;
  }

  static Future<Map<int, PageBoxes>> load() async {
    if (_all != null) return _all!;
    try {
      return _all = parse(await rootBundle.loadString('assets/mushaf/ayah_boxes.json'));
    } catch (_) {
      return _all = {};
    }
  }
}
