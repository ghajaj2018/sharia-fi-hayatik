import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// أمر المالك (١٨ ديسمبر ٥:٤٥ م): «Hide default Android footer» — إخفاء شريط أزرار أندرويد السفلي.
/// يُخفى في التطبيق كله، ويبقى شريط الساعة والبطارية في الأعلى.
/// يظهر شريط الأزرار مؤقتاً بالسحب من أسفل الشاشة ثم يختفي وحده.
class SystemBars {
  static bool get _android => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// الوضع العادي: شريط الساعة ظاهر، وشريط الأزرار مخفي.
  static Future<void> normal() async {
    if (!_android) return;
    try {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: const [SystemUiOverlay.top]);
    } catch (_) {}
  }

  /// ملء الشاشة (زر ملء الشاشة في المصحف): يختفي الشريطان معاً.
  static Future<void> full() async {
    if (!_android) return;
    try {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } catch (_) {}
  }
}
