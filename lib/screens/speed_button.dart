// زر سرعة التلاوة (أمر المالك ٢٣ ديسمبر ٢٠٢٦ ١٠:٤٨–١٠:٥١ ص، كالصورة المقترحة المعتمدة):
// «اريد في ايقونه تحكم في سرعة وبطأ قراءة القراء… لجميع القراء اي منهم يختار المستخدم».
import 'package:flutter/material.dart';
import '../logic/recitation.dart';

class SpeedButton extends StatelessWidget {
  final bool ar;

  /// لون الزر ولون نصه (يختلف بين شريط المصحف الأزرق وشاشة السورة)
  final Color bg, fg;
  const SpeedButton({super.key, required this.ar, this.bg = const Color(0xFFE9C46A), this.fg = const Color(0xFF1D3F72)});

  Future<void> _pick(BuildContext context) async {
    final rec = Recitation.instance;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: ValueListenableBuilder<double>(
            valueListenable: rec.speedNotifier,
            builder: (c, cur, _) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(ar ? 'سرعة التلاوة' : 'Recitation speed', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final v in Recitation.speeds)
                  ChoiceChip(
                    label: Text('${speedLabel(v, ar)}${v == 0.5 ? (ar ? ' أبطأ' : ' slower') : v == 1.0 ? (ar ? ' العادية' : ' normal') : v == 2.0 ? (ar ? ' أسرع' : ' faster') : ''}'),
                    selected: cur == v,
                    onSelected: (_) => rec.setSpeed(v),
                  ),
              ]),
              const SizedBox(height: 8),
              Text(ar ? 'لكل القرّاء، وتتغير فوراً أثناء التلاوة.' : 'For all reciters; changes instantly while playing.', style: const TextStyle(fontSize: 12.5)),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: Recitation.instance.speedNotifier,
      builder: (c, v, _) => Semantics(
        button: true,
        label: ar ? 'سرعة التلاوة ${speedLabel(v, true)}' : 'Speed ${speedLabel(v, false)}',
        excludeSemantics: true,
        child: Material(
          color: bg,
          shape: const StadiumBorder(),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () => _pick(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.speed_rounded, size: 18, color: fg),
                const SizedBox(width: 4),
                Text(speedLabel(v, ar), style: TextStyle(color: fg, fontWeight: FontWeight.w800)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
