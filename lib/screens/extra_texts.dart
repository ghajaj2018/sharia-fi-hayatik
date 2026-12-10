import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../logic/extra_texts.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../widgets.dart';
import 'tafsir_search.dart';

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
      subtitle: ar
          ? 'اضغط اسم التفسير لتقرأه. والدائرة ✓ تختار التفسير الذي يظهر تحت «خلاصة التفسير» عند الضغط على الآية'
          : 'Tap a tafsir to read it; the circle picks the one shown under the main tafsir',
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
      subtitle: ar
          ? 'اضغط الترجمة لتقرأها. والدائرة ✓ تختار الترجمة التي تظهر تحت الآية في صفحة التفسير'
          : 'Tap a translation to read it; the circle picks the one shown under the ayah',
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
              // أمر المالك (١٠ ديسمبر ١٠:٤٠ ص): البحث في كل التفاسير بكل اللغات، وتفسير الشيخ وحيد أولاً
              const TafsirSearchBox(),
              widget.head,
              if (widget.label != null) Padding(padding: const EdgeInsets.fromLTRB(6, 12, 6, 4), child: Text(widget.label!, style: const TextStyle(fontWeight: FontWeight.w800))),
              for (final x in widget.items)
                Card(
                  color: widget.selected == x.id ? const Color(0xFFEEF6EF) : null,
                  child: ListTile(
                    // أمر المالك (١٠ ديسمبر ٦:٣٨ ص): «اجعل التفاسير تفتح يقرأ منها» — الضغط يفتح التفسير للقراءة
                    onTap: () => go(context, ExtraReaderScreen(source: x)),
                    // والدائرة وحدها تختار ما يظهر تحت «خلاصة التفسير»
                    leading: IconButton(
                      tooltip: ar ? 'اختر ليظهر تحت خلاصة التفسير' : 'Show under the main tafsir',
                      onPressed: () => widget.onSelect(widget.selected == x.id ? null : x.id),
                      icon: Icon(widget.selected == x.id ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                          color: widget.selected == x.id ? const Color(0xFFC9A227) : Theme.of(context).hintColor),
                    ),
                    title: Text(x.ar, style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text(_busy == x.id
                        ? (ar ? 'جارٍ التحميل… ${digits(_done, true)} من ١١٤ سورة' : 'Downloading… $_done/114')
                        : (_saved[x.id] ?? 0) == 114
                            ? (ar ? 'محمّل — اضغط لتقرأه دون إنترنت' : 'Saved offline — tap to read')
                            : (ar ? 'اضغط لتقرأه (يحتاج الإنترنت)، أو حمّله كاملاً' : 'Tap to read, or download')),
                    trailing: _busy == x.id
                        ? IconButton(tooltip: ar ? 'إيقاف' : 'Stop', icon: const Icon(Icons.stop_circle_outlined), onPressed: () => _cancel = true)
                        : (_saved[x.id] ?? 0) == 114
                            ? Icon(Icons.chrome_reader_mode_rounded, color: const Color(0xFF2E7D32), semanticLabel: ar ? 'اقرأ' : 'Read')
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

/// قراءة تفسير أو ترجمة (أمر المالك ١٠ ديسمبر ٦:٣٨ ص): فهرس السور، ثم آيات السورة وتحت كل آية نصّ المصدر.
class ExtraReaderScreen extends StatelessWidget {
  final ExtraSource source;
  const ExtraReaderScreen({super.key, required this.source});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final ar = s.ar;
    final surahs = s.repo.surahs;
    return Scaffold(
      body: Directionality(
        textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
        child: Column(children: [
          PageHeader(
              title: source.ar,
              subtitle: ar ? 'اختر السورة لتقرأ ${source.kind == ExtraKind.translation ? 'ترجمة معانيها' : 'تفسيرها'}' : 'Choose a surah',
              icon: source.kind == ExtraKind.translation ? Icons.translate_rounded : Icons.menu_book_rounded,
              topInset: MediaQuery.paddingOf(context).top),
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.fromLTRB(8, 8, 8, MediaQuery.paddingOf(context).bottom + 8),
              itemCount: surahs.length,
              itemBuilder: (c, i) {
                final su = surahs[i];
                return ListTile(
                  leading: CircleAvatar(radius: 17, backgroundColor: const Color(0xFFEEF6EF), child: Text(digits(su.number, ar), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFF0E5A32)))),
                  title: Text(ar ? 'سورة ${su.nameAr}' : su.nameEn, style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text(ar ? '${digits(su.ayahCount, true)} آية' : '${su.ayahCount} ayahs'),
                  trailing: const Icon(Icons.chevron_left_rounded),
                  onTap: () => go(context, ExtraSurahScreen(source: source, surah: su.number)),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}

class ExtraSurahScreen extends StatefulWidget {
  final ExtraSource source;
  final int surah;
  final int? ayah; // من نتائج البحث: تُعرض هذه الآية وحدها مع زر «اقرأ السورة كاملة»
  const ExtraSurahScreen({super.key, required this.source, required this.surah, this.ayah});
  @override
  State<ExtraSurahScreen> createState() => _ExtraSurahScreenState();
}

class _ExtraSurahScreenState extends State<ExtraSurahScreen> {
  late Future<Map<int, String>?> _f;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _load();
    }
  }

  void _load() {
    final repo = AppScope.of(context).repo;
    // نص المصدر (من الجهاز إن حُمِّل، وإلا من الإنترنت)، ونص الآيات من المصحف إن لم يكن على الجهاز
    _f = Future.wait([ExtraTexts.surah(widget.source, widget.surah), repo.ensureSurah(widget.surah)]).then((r) => r[0] as Map<int, String>?);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final ar = s.ar;
    final x = widget.source;
    final su = s.repo.surah(widget.surah);
    final hint = Theme.of(context).hintColor;
    return Scaffold(
      body: Directionality(
        textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
        child: Column(children: [
          PageHeader(title: ar ? 'سورة ${su.nameAr}' : su.nameEn, subtitle: x.ar, icon: Icons.menu_book_rounded, topInset: MediaQuery.paddingOf(context).top),
          Expanded(
            child: FutureBuilder<Map<int, String>?>(
              future: _f,
              builder: (c, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 12),
                    Text(ar ? 'جارٍ فتح ${x.ar}…' : 'Opening…'),
                  ]));
                }
                final m = snap.data;
                if (m == null || m.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.wifi_off_rounded, size: 40, color: hint),
                        const SizedBox(height: 10),
                        Text(ar ? 'هذه السورة غير محمّلة على الجهاز، وتحتاج اتصالاً بالإنترنت أول مرة.' : 'Not saved yet; needs internet the first time.', textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton.icon(onPressed: () => setState(_load), icon: const Icon(Icons.refresh_rounded), label: Text(ar ? 'أعد المحاولة' : 'Retry')),
                      ]),
                    ),
                  );
                }
                final n = su.ayahCount;
                final only = widget.ayah;
                return ListView.builder(
                  padding: EdgeInsets.fromLTRB(10, 10, 10, MediaQuery.paddingOf(context).bottom + 10),
                  itemCount: only != null ? 2 : n + 1,
                  itemBuilder: (c, i) {
                    if (only != null && i == 1) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: FilledButton.icon(
                          onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => ExtraSurahScreen(source: x, surah: widget.surah))),
                          icon: const Icon(Icons.chrome_reader_mode_rounded),
                          label: Text(ar ? 'اقرأ السورة كاملة' : 'Read the whole surah'),
                        ),
                      );
                    }
                    if (only == null && i == n) {
                      // التنقل بين السور
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(children: [
                          if (widget.surah > 1)
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => ExtraSurahScreen(source: x, surah: widget.surah - 1))),
                                child: Text(ar ? 'السورة السابقة' : 'Previous surah'),
                              ),
                            ),
                          if (widget.surah > 1 && widget.surah < 114) const SizedBox(width: 10),
                          if (widget.surah < 114)
                            Expanded(
                              child: FilledButton(
                                onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => ExtraSurahScreen(source: x, surah: widget.surah + 1))),
                                child: Text(ar ? 'السورة التالية' : 'Next surah'),
                              ),
                            ),
                        ]),
                      );
                    }
                    final a = only ?? i + 1;
                    final ayah = s.repo.ayahText(widget.surah, a);
                    final text = m[a];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Text(
                            ayah == null ? (ar ? 'الآية ${digits(a, true)}' : 'Ayah $a') : '﴿$ayah﴾ (${digits(a, true)})',
                            textDirection: TextDirection.rtl,
                            style: GoogleFonts.amiri(fontSize: 20, height: 1.9, fontWeight: FontWeight.w700, color: const Color(0xFF0E5A32)),
                          ),
                          const Divider(height: 18),
                          if (text != null)
                            SelectableText(text, textDirection: x.rtl ? TextDirection.rtl : TextDirection.ltr, style: TextStyle(fontSize: x.rtl ? 16.5 : 15.5, height: 1.9))
                          else
                            Text(ar ? 'تفسيرها مع الآية التي قبلها.' : 'Explained with the previous ayah.', style: TextStyle(color: hint)),
                        ]),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}
