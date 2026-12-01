import 'package:flutter/material.dart';

/// سهما «رجوع» و«تقدّم» في كل الشاشات، مثل المتصفح:
/// الرجوع يغلق الشاشة الحالية، والتقدّم يعيد فتح الشاشة التي رجعتَ منها.
/// وإذا فتحت شاشة جديدة بعد الرجوع، يُمسح طريق التقدّم.
class NavHistory {
  static final _forward = <NavigatorState, List<WidgetBuilder>>{};
  static final changes = ValueNotifier<int>(0);
  static bool _replaying = false;

  /// مراقب لكل Navigator في التطبيق (الرئيسي وأقسام الشريط السفلي).
  static NavigatorObserver observer() => _Observer();

  static bool canForward(NavigatorState? nav) => nav != null && (_forward[nav]?.isNotEmpty ?? false);

  static void forward(NavigatorState nav) {
    final list = _forward[nav];
    if (list == null || list.isEmpty) return;
    final b = list.removeLast();
    _replaying = true;
    try {
      nav.push(MaterialPageRoute(builder: b));
    } finally {
      _replaying = false;
    }
    changes.value++;
  }
}

class _Observer extends NavigatorObserver {
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    final nav = navigator;
    if (nav != null && route is MaterialPageRoute && !route.isFirst) {
      (NavHistory._forward[nav] ??= []).add(route.builder);
      NavHistory.changes.value++;
    }
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    final nav = navigator;
    if (nav != null && route is PageRoute && !NavHistory._replaying && previousRoute != null) {
      if (NavHistory._forward.remove(nav) != null) NavHistory.changes.value++;
    } else {
      NavHistory.changes.value++;
    }
  }
}

/// السهمان: → رجوع، ← تقدّم (في العربية). [light] للأشرطة الداكنة.
class NavArrows extends StatelessWidget {
  final bool light;
  final bool always;
  const NavArrows({super.key, this.light = false, this.always = false});
  @override
  Widget build(BuildContext context) {
    final nav = Navigator.maybeOf(context);
    final ar = Directionality.of(context) == TextDirection.rtl;
    return ValueListenableBuilder<int>(
      valueListenable: NavHistory.changes,
      builder: (context, _, __) {
        final back = nav?.canPop() ?? false;
        final fwd = NavHistory.canForward(nav);
        if (!back && !fwd && !always) return const SizedBox.shrink();
        final fg = light ? Colors.white : const Color(0xFF0E5A32);
        final bg = light ? Colors.white24 : const Color(0x1A0E5A32);
        Widget btn(IconData i, String tip, bool on, VoidCallback f) => IconButton(
              tooltip: tip,
              onPressed: on ? f : null,
              style: IconButton.styleFrom(backgroundColor: on ? bg : Colors.transparent, foregroundColor: fg, disabledForegroundColor: fg.withValues(alpha: .28)),
              icon: Icon(i, size: 26),
            );
        return Row(mainAxisSize: MainAxisSize.min, children: [
          btn(Icons.arrow_back_rounded, ar ? 'رجوع' : 'Back', back, () => nav!.maybePop()),
          const SizedBox(width: 4),
          btn(Icons.arrow_forward_rounded, ar ? 'تقدّم' : 'Forward', fwd, () => NavHistory.forward(nav!)),
        ]);
      },
    );
  }
}
