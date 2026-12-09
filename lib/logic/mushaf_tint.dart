import 'dart:math' as math;
import 'package:flutter/painting.dart';

/// «لوّن مصحفك» (أمر المالك ٩ ديسمبر، كالصورة المرسلة): ستة ألوان لإطار صفحة المصحف وأرضيتها.
/// يُدار لون الصفحة عند العرض فقط (تدوير درجة اللون)، فالكتابة السوداء وصورة مصحف المدينة نفسها لا تتغيّر.
class MushafTint {
  final String ar, en;
  final Color swatch; // لون الدائرة في الإعدادات
  final double hue; // درجات تدوير اللون من أزرق المصحف الأصلي
  const MushafTint(this.ar, this.en, this.swatch, this.hue);
}

const mushafTints = <MushafTint>[
  MushafTint('أزرق (الأصل)', 'Blue (original)', Color(0xFF0F6FAE), 0),
  MushafTint('زيتوني', 'Olive', Color(0xFF6F8F2E), -122),
  MushafTint('بني فاتح', 'Tan', Color(0xFFA57A50), -172),
  MushafTint('أحمر داكن', 'Dark red', Color(0xFF7B1A1A), -202),
  MushafTint('فيروزي', 'Teal', Color(0xFF46928E), -25),
  MushafTint('ذهبي داكن', 'Ochre', Color(0xFF9C6F1A), -163),
];

/// مصفوفة تدوير درجة اللون (كما في SVG feColorMatrix hueRotate): الأبيض والأسود والرمادي كما هي.
List<double> hueMatrix(double deg) {
  final c = math.cos(deg * math.pi / 180), s = math.sin(deg * math.pi / 180);
  return <double>[
    0.213 + c * 0.787 - s * 0.213, 0.715 - c * 0.715 - s * 0.715, 0.072 - c * 0.072 + s * 0.928, 0, 0, //
    0.213 - c * 0.213 + s * 0.143, 0.715 + c * 0.285 + s * 0.140, 0.072 - c * 0.072 - s * 0.283, 0, 0, //
    0.213 - c * 0.213 - s * 0.787, 0.715 - c * 0.715 + s * 0.715, 0.072 + c * 0.928 + s * 0.072, 0, 0, //
    0, 0, 0, 1, 0,
  ];
}

ColorFilter? tintFilter(int i) {
  if (i <= 0 || i >= mushafTints.length) return null;
  return ColorFilter.matrix(hueMatrix(mushafTints[i].hue));
}
