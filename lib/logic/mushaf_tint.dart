import 'dart:math' as math;
import 'package:flutter/painting.dart';

/// «لوّن مصحفك» (أمر المالك ٩ ديسمبر ١:٥٠ م: «كلها جميلة وممتازة»): تسعة ألوان تناسب المصحف الشريف.
/// الأزرق الأصلي ثابت حتى يختار المستخدم غيره. في الألوان الأخرى يصير إطار الصفحة باللون العميق والورق كريمياً
/// (لونان: الغامق للزخرفة والفاتح للورق)، والكتابة تبقى سوداء، وصورة مصحف المدينة نفسها لا تتغيّر.
class MushafTint {
  final String ar, en;
  final Color swatch; // لون الدائرة في الإعدادات = لون الإطار
  final Color? dark, light; // null = الأصل
  const MushafTint(this.ar, this.en, this.swatch, [this.dark, this.light]);
}

const mushafTints = <MushafTint>[
  MushafTint('أزرق مصحف المدينة (الأصل)', 'Madinah blue (original)', Color(0xFF2F8FD0)),
  MushafTint('أخضر عثماني', 'Ottoman green', Color(0xFF0A3A2A), Color(0xFF0A3A2A), Color(0xFFFBF6E3)),
  MushafTint('عنابي', 'Burgundy', Color(0xFF4A0C18), Color(0xFF4A0C18), Color(0xFFFDF4E6)),
  MushafTint('كحلي ملكي', 'Royal navy', Color(0xFF0C1D44), Color(0xFF0C1D44), Color(0xFFFDF8E8)),
  MushafTint('بني جلدي', 'Leather brown', Color(0xFF3A2210), Color(0xFF3A2210), Color(0xFFF8EDD3)),
  MushafTint('فيروزي', 'Turquoise', Color(0xFF0A4547), Color(0xFF0A4547), Color(0xFFEFFAF6)),
  MushafTint('ذهبي عتيق', 'Antique gold', Color(0xFF3D2C05), Color(0xFF3D2C05), Color(0xFFFDF6DC)),
  MushafTint('بنفسجي ملكي', 'Royal purple', Color(0xFF2A1244), Color(0xFF2A1244), Color(0xFFF7F1FC)),
  MushafTint('رمادي فحمي', 'Charcoal', Color(0xFF1D1F22), Color(0xFF1D1F22), Color(0xFFF6F6F4)),
];

/// مصفوفة تدوير درجة اللون (للقراءة الليلية).
List<double> hueMatrix(double deg) {
  final c = math.cos(deg * math.pi / 180), s = math.sin(deg * math.pi / 180);
  return <double>[
    0.213 + c * 0.787 - s * 0.213, 0.715 - c * 0.715 - s * 0.715, 0.072 - c * 0.072 + s * 0.928, 0, 0, //
    0.213 - c * 0.213 + s * 0.143, 0.715 + c * 0.285 + s * 0.140, 0.072 - c * 0.072 - s * 0.283, 0, 0, //
    0.213 - c * 0.213 - s * 0.787, 0.715 - c * 0.715 + s * 0.715, 0.072 + c * 0.928 + s * 0.072, 0, 0, //
    0, 0, 0, 1, 0,
  ];
}

/// لونان: الإضاءة (Y) بين [l0] و[l1] تُرسم بين اللون الغامق والفاتح، وما دونها غامق وما فوقها فاتح.
List<double> duotoneMatrix(Color dark, Color light, {double l0 = .45, double l1 = .94}) {
  List<double> row(double d, double l) {
    final k = (l - d) / (255 * (l1 - l0));
    return [k * .299, k * .587, k * .114, 0, d - (l - d) * l0 / (l1 - l0)];
  }

  double ch(Color c, int i) => (i == 0 ? c.r : i == 1 ? c.g : c.b) * 255;
  return [
    for (var i = 0; i < 3; i++) ...row(ch(dark, i), ch(light, i)),
    0, 0, 0, 1, 0,
  ];
}

ColorFilter? tintFilter(int i) {
  if (i <= 0 || i >= mushafTints.length) return null;
  final t = mushafTints[i];
  return ColorFilter.matrix(duotoneMatrix(t.dark!, t.light!));
}
