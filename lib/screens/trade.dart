import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../config.dart';
import '../logic/zakat.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../nav.dart';
import '../widgets.dart';

class TradeScreen extends StatelessWidget {
  const TradeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return AppPage(title: s.t('trade'), subtitle: s.t('tradeD'), icon: Icons.storefront_rounded, children: [
      ItemRow(badge: '٪', title: s.t('zakat'), subtitle: s.t('zakatD'), onTap: () => go(context, const ZakatScreen())),
      const SizedBox(height: 12),
      Text(s.t('activities'), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
      const SizedBox(height: 10),
      for (final a in s.repo.activities)
        ItemRow(
          badge: '',
          leading: const Icon(Icons.balance_outlined, color: Color(Brand.gold)),
          title: a.name(s.ar),
          subtitle: a.hasContent ? '${s.t('fiqh')} · ${s.t('haram')} · ${s.t('zk')}' : s.t('later'),
          onTap: () => go(context, ActivityScreen(id: a.id)),
        ),
      Text(s.t('full90'), style: TextStyle(color: Theme.of(context).hintColor)),
    ]);
  }
}

/// صفحة النشاط بثلاثة تبويبات: الأحكام، المعاملات المحرمة، الزكاة.
class ActivityScreen extends StatelessWidget {
  final String id;
  const ActivityScreen({super.key, required this.id});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final a = s.repo.activity(id);
    if (a == null) return AppPage(title: s.t('trade'), children: [Padding(padding: const EdgeInsets.all(24), child: Text(s.t('notHere'), textAlign: TextAlign.center))]);
    if (!a.hasContent) {
      return AppPage(title: a.name(s.ar), children: [Padding(padding: const EdgeInsets.all(24), child: Text(s.t('actPending'), textAlign: TextAlign.center))]);
    }
    Widget tab(List<String>? list, {bool haram = false, bool zakat = false}) {
      final items = list ?? const <String>[];
      return ListView(padding: const EdgeInsets.all(16), children: [
          if (items.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Text(s.t('later'), textAlign: TextAlign.center))
          else LabeledCard(label: '', tone: haram ? Tone.plain : Tone.green, child: Bullets(items, marker: haram ? const Color(0xFFB3261E) : null)),
          if (zakat) FilledButton(onPressed: () => go(context, const ZakatScreen()), child: Text(s.t('zakat'))),
          const SampleNote(),
          Align(alignment: AlignmentDirectional.centerStart, child: Wrap(spacing: 8, children: [FavButton('act:${a.id}'), LaterButton('act:${a.id}')])),
        ]);
    }
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          leadingWidth: 116,
          leading: const NavArrows(always: true),
          title: Text(a.name(s.ar), style: const TextStyle(fontWeight: FontWeight.w800)),
          bottom: TabBar(
            indicatorColor: const Color(Brand.gold),
            tabs: [Tab(text: s.t('fiqh')), Tab(text: s.t('haram')), Tab(text: s.t('zk'))],
          ),
        ),
        body: TabBarView(children: [tab(a.fiqh), tab(a.haram, haram: true), tab(a.zakat, zakat: true)]),
      ),
    );
  }
}

class ZakatScreen extends StatefulWidget {
  const ZakatScreen({super.key});
  @override
  State<ZakatScreen> createState() => _ZakatScreenState();
}

class _ZakatScreenState extends State<ZakatScreen> {
  static const fields = ['price', 'cash', 'goods', 'recv', 'debt'];
  final ctrl = {for (final f in fields) f: TextEditingController()};
  bool hawl = true;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final p = AppScope.of(context).prefs;
    for (final f in fields) {
      ctrl[f]!.text = p.getString('z_$f') ?? '';
    }
    hawl = p.getBool('z_hawl') ?? true;
  }

  void _save() {
    final p = AppScope.of(context).prefs;
    for (final f in fields) {
      p.setString('z_$f', ctrl[f]!.text);
    }
    p.setBool('z_hawl', hawl);
    setState(() {});
  }

  @override
  void dispose() {
    for (final c in ctrl.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    double v(String f) => parseNumber(ctrl[f]!.text);
    final r = calculateZakat(ZakatInput(goldPricePerGram: v('price'), cash: v('cash'), goods: v('goods'), receivables: v('recv'), debts: v('debt'), hawlPassed: hawl));
    final fmt = NumberFormat.decimalPattern(s.ar ? 'ar_EG' : 'en_US')..maximumFractionDigits = 2;
    final msg = switch (r.status) {
      ZakatStatus.needPrice => s.t('z_enter'),
      ZakatStatus.belowNisab => s.t('z_below'),
      ZakatStatus.hawlNotPassed => s.t('z_nohawl'),
      ZakatStatus.due => '',
    };
    final result = Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(Brand.green), Color(Brand.greenDeep)]),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(Brand.gold), width: 2),
      ),
      child: Column(children: [
        Text(s.t('z_due'), style: const TextStyle(color: Color(0xFFCFE8D8))),
        Text(r.status == ZakatStatus.needPrice ? '—' : fmt.format(r.due),
            style: const TextStyle(fontSize: 42, fontWeight: FontWeight.w800, color: Color(0xFFFFE7A0))),
        if (msg.isNotEmpty) Text(msg, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFCFE8D8))),
        if (r.status != ZakatStatus.needPrice) ...[
          const Divider(color: Color(0xFF2E6B4F), height: 24),
          _line(s.t('z_net'), fmt.format(r.net)),
          _line(s.t('z_nisab'), fmt.format(r.nisab)),
        ],
      ]),
    );
    final form = Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          for (final f in fields)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(
                controller: ctrl[f],
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: s.t('z_$f'), border: const OutlineInputBorder(), hintText: '0'),
                onChanged: (_) => _save(),
              ),
            ),
          CheckboxListTile(
            value: hawl,
            contentPadding: EdgeInsets.zero,
            title: Text(s.t('z_hawl')),
            onChanged: (x) {
              hawl = x ?? true;
              _save();
            },
          ),
        ]),
      ),
    );
    return AppPage(title: s.t('zakat'), subtitle: s.t('zakatD'), icon: Icons.calculate_rounded, children: [
      LayoutBuilder(
        builder: (c, box) => box.maxWidth > 700
            ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(flex: 6, child: form), const SizedBox(width: 16), Expanded(flex: 5, child: result)])
            : Column(children: [result, const SizedBox(height: 12), form]),
      ),
      const SizedBox(height: 10),
      Text(s.t('z_note'), style: TextStyle(fontSize: 13, color: Theme.of(context).hintColor)),
    ]);
  }

  Widget _line(String a, String b) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          Expanded(child: Text(a, style: const TextStyle(color: Color(0xFFCFE8D8), fontSize: 13))),
          Text(b, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        ]),
      );
}
