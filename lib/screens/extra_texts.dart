import 'package:flutter/material.dart';
import '../logic/extra_texts.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../widgets.dart';

/// «التفاسير» (أمر المالك ٩ ديسمبر، النموذج ٢): التفسير الإيماني العملي أولاً ومضمّن،
/// ثم تفاسير تُختار وتُنزَّل للعمل دون إنترنت.
class TafsirsScreen extends StatelessWidget {
  const TafsirsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final ar = s.ar;
    return _ExtraList(
      title: ar ? 'التفاسير' : 'Tafsirs',
      subtitle: ar ? 'يظهر التفسير المختار تحت «خلاصة التفسير» عند الضغط على الآية' : 'The chosen tafsir appears under the main one',
      icon: Icons.menu_book_rounded,
      head: Card(
        color: const Color(0xFFEEF6EF),
        child: ListTile(
          leading: const Icon(Icons.verified_rounded, color: Color(0xFF0E5A32)),
          title: Text(ar ? 'التفسير الإيماني العملي' : 'Practical Faith Tafsir', style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(ar ? 'تحت إشراف الشيخ وحيد بالي — مضمّن، ويظهر دائماً' : 'Supervised by Sheikh Waheed Bali — built in'),
          trailing: const Icon(Icons.check_circle_rounded, color: Color(0xFFC9A227)),
        ),
      ),
      items: extraTafsirs,
      selected: s.extraTafsir,
      onSelect: (id) => s.setExtra('xTafsir', id),
    );
  }
}

/// «المعاني» (أمر المالك: «الاثنان معاً»): معاني الكلمات الغريبة، وترجمات معاني القرآن.
class MeaningsScreen extends StatelessWidget {
  const MeaningsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final ar = s.ar;
    return _ExtraList(
      title: ar ? 'المعاني' : 'Meanings',
      subtitle: ar ? 'معاني الكلمات، وترجمات معاني القرآن تحت الآية في صفحة التفسير' : 'Word meanings and translations under the ayah',
      icon: Icons.translate_rounded,
      head: Card(
        child: SwitchListTile(
          value: s.extraGharibOn,
          onChanged: s.setGharib,
          secondary: const Icon(Icons.spellcheck_rounded, color: Color(0xFF00838F)),
          title: Text(ar ? 'معاني الكلمات الغريبة' : 'Word meanings', style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(ar ? 'من «الميسر في غريب القرآن»' : 'From al-Muyassar fi al-Gharib'),
        ),
      ),
      label: ar ? 'ترجمات معاني القرآن' : 'Translations of the meanings',
      items: extraTranslations,
      selected: s.extraTrans,
      onSelect: (id) => s.setExtra('xTrans', id),
    );
  }
}

class _ExtraList extends StatefulWidget {
  final String title, subtitle;
  final IconData icon;
  final Widget head;
  final String? label;
  final List<ExtraSource> items;
  final String? selected;
  final void Function(String? id) onSelect;
  const _ExtraList({required this.title, required this.subtitle, required this.icon, required this.head, required this.items, required this.selected, required this.onSelect, this.label});
  @override
  State<_ExtraList> createState() => _ExtraListState();
}

class _ExtraListState extends State<_ExtraList> {
  final _saved = <String, int>{};
  String? _busy;
  int _done = 0;
  bool _cancel = false;

  @override
  void initState() {
    super.initState();
    for (final x in widget.items) {
      ExtraTexts.savedCount(x).then((n) => mounted ? setState(() => _saved[x.id] = n) : null);
    }
  }

  @override
  void dispose() {
    _cancel = true;
    super.dispose();
  }

  Future<void> _download(ExtraSource x) async {
    setState(() => (_busy = x.id, _done = 0, _cancel = false));
    final n = await ExtraTexts.downloadAll(x, (d) => mounted ? setState(() => _done = d) : null, () => _cancel);
    if (!mounted) return;
    setState(() => (_busy = null, _saved[x.id] = n));
    final ar = AppScope.of(context).ar;
    toast(context, n == 114 ? (ar ? 'حُمِّل كاملاً ويعمل دون إنترنت' : 'Downloaded') : (ar ? 'تعذّر تحميل بعض السور، أعد المحاولة مع الإنترنت' : 'Some surahs failed'));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final ar = s.ar;
    return Scaffold(
      body: Directionality(
        textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
        child: Column(children: [
          PageHeader(title: widget.title, subtitle: widget.subtitle, icon: widget.icon, topInset: MediaQuery.paddingOf(context).top),
          Expanded(
            child: ListView(padding: const EdgeInsets.all(12), children: [
              widget.head,
              if (widget.label != null) Padding(padding: const EdgeInsets.fromLTRB(6, 12, 6, 4), child: Text(widget.label!, style: const TextStyle(fontWeight: FontWeight.w800))),
              for (final x in widget.items)
                Card(
                  color: widget.selected == x.id ? const Color(0xFFEEF6EF) : null,
                  child: ListTile(
                    onTap: () => widget.onSelect(widget.selected == x.id ? null : x.id),
                    leading: Icon(widget.selected == x.id ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                        color: widget.selected == x.id ? const Color(0xFFC9A227) : Theme.of(context).hintColor),
                    title: Text(x.ar, style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text(_busy == x.id
                        ? (ar ? 'جارٍ التحميل… ${digits(_done, true)} من ١١٤ سورة' : 'Downloading… $_done/114')
                        : (_saved[x.id] ?? 0) == 114
                            ? (ar ? 'محمّل — يعمل دون إنترنت' : 'Saved offline')
                            : (ar ? 'يُنزَّل عند فتح الآية، أو حمّله كاملاً' : 'Loads when needed')),
                    trailing: _busy == x.id
                        ? IconButton(tooltip: ar ? 'إيقاف' : 'Stop', icon: const Icon(Icons.stop_circle_outlined), onPressed: () => _cancel = true)
                        : (_saved[x.id] ?? 0) == 114
                            ? const Icon(Icons.offline_pin_rounded, color: Color(0xFF2E7D32))
                            : IconButton(tooltip: ar ? 'تحميل' : 'Download', icon: const Icon(Icons.download_for_offline_outlined), onPressed: _busy == null ? () => _download(x) : null),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(ar ? 'المصادر: Al-Quran Cloud، ومشروع tafsir_api عن quran.com.' : 'Sources: Al-Quran Cloud and tafsir_api (quran.com).', style: TextStyle(color: Theme.of(context).hintColor, fontSize: 12.5)),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// تحت تفسير الآية: التفسير الإضافي المختار، ومعاني الكلمات، وترجمة المعاني.
class ExtraTextsCards extends StatelessWidget {
  final int surah, ayah;
  const ExtraTextsCards({super.key, required this.surah, required this.ayah});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final picks = [
      if (extraById(s.extraTafsir) != null) extraById(s.extraTafsir)!,
      if (s.extraGharibOn) extraGharib,
      if (extraById(s.extraTrans) != null) extraById(s.extraTrans)!,
    ];
    if (picks.isEmpty) return const SizedBox.shrink();
    return Column(children: [
      for (final x in picks)
        LabeledCard(
          icon: x.kind == ExtraKind.translation ? Icons.translate_rounded : Icons.menu_book_outlined,
          label: x.kind == ExtraKind.translation ? '${s.ar ? 'ترجمة المعاني' : 'Translation'} – ${x.en}' : x.ar,
          child: FutureBuilder<Map<int, String>?>(
            future: ExtraTexts.surah(x, surah),
            builder: (c, snap) {
              if (snap.connectionState != ConnectionState.done) return const Padding(padding: EdgeInsets.all(8), child: LinearProgressIndicator());
              final t = snap.data?[ayah];
              if (t == null) {
                return Text(snap.data == null
                    ? (s.ar ? 'يحتاج اتصالاً بالإنترنت أول مرة، أو حمّله من «القائمة».' : 'Needs internet the first time.')
                    : (s.ar ? 'لا نص لهذه الآية في هذا المصدر (قد يكون مع الآية التي قبلها).' : 'No text for this ayah in this source.'));
              }
              return SelectableText(t,
                  textDirection: x.rtl ? TextDirection.rtl : TextDirection.ltr, style: TextStyle(fontSize: x.rtl ? 16.5 : 15.5, height: 1.9));
            },
          ),
        ),
    ]);
  }
}
