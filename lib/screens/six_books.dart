import 'dart:async';
import 'package:flutter/material.dart';
import '../logic/dawah_card.dart' show prophetWords, displayNumber, MuslimNumbers;
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config.dart';
import '../data/six_books.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../widgets.dart';
import '../data/bukhari_sharh.dart';
import 'bukhari_sharh.dart';

/// البحث في الكتب الستة (34,153 حديثاً على الخادم).
class SixBooksScreen extends StatefulWidget {
  final String initial;
  const SixBooksScreen({super.key, this.initial = ''});
  @override
  State<SixBooksScreen> createState() => _SixBooksScreenState();
}

class _SixBooksScreenState extends State<SixBooksScreen> {
  late final _q = TextEditingController(text: widget.initial);
  String? book;
  List<SixHadith>? rows;
  bool loading = false, failed = false;
  String err = '';
  Timer? _t;
  int _seq = 0;

  @override
  void initState() {
    super.initState();
    if (widget.initial.trim().isNotEmpty) _run();
  }

  void _run() {
    _t?.cancel();
    _t = Timer(const Duration(milliseconds: 400), () async {
      await MuslimNumbers.load(); // ترقيم مسلم المعروف في بطاقات المعاينة
      final q = _q.text.trim();
      if (q.length < 2) {
        setState(() => rows = null);
        return;
      }
      final my = ++_seq;
      setState(() {
        loading = true;
        failed = false;
      });
      try {
        final r = await SixBooksApi.search(q, book: book);
        if (my == _seq && mounted) setState(() => rows = r);
      } catch (e) {
        debugPrint('SIX_BOOKS_ERROR: $e');
        if (my == _seq && mounted) setState(() { failed = true; err = '$e'; });
      } finally {
        if (my == _seq && mounted) setState(() => loading = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return AppPage(
      title: s.ar ? 'الكتب الستة' : 'The Six Books',
      icon: Icons.library_books_rounded,
      subtitle: s.ar ? 'البخاري ومسلم وأبو داود والترمذي والنسائي وابن ماجه' : 'Bukhari, Muslim, Abu Dawud, Tirmidhi, Nasai, Ibn Majah',
      children: [
        TextField(
          controller: _q,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: s.ar ? 'ابحث في متون الأحاديث… مثل: إنما الأعمال' : 'Search the hadith texts…',
            border: const OutlineInputBorder(),
          ),
          onChanged: (_) => _run(),
          onSubmitted: (_) => _run(),
        ),
        const SizedBox(height: 10),
        Wrap(spacing: 6, runSpacing: 4, children: [
          ChoiceChip(label: Text(s.ar ? 'الكل' : 'All'), selected: book == null, onSelected: (_) => setState(() { book = null; _run(); })),
          for (final (id, ar, en) in sixBooks)
            ChoiceChip(label: Text(s.ar ? ar : en), selected: book == id, onSelected: (_) => setState(() { book = id; _run(); })),
        ]),
        const SizedBox(height: 12),
        if (rows == null && !loading) ...[
          Text(s.ar ? 'أمثلة للبحث:' : 'Try:', style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final ex in const ['إنما الأعمال بالنيات', 'الدين النصيحة', 'من حسن إسلام المرء', 'لا يؤمن أحدكم حتى يحب'])
              ActionChip(label: Text(ex), onPressed: () {
                _q.text = ex;
                _run();
              }),
          ]),
        ],
        if (loading) const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator())),
        if (failed)
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              Text(
                  err.contains('Socket') || err.contains('Failed host')
                      ? (s.ar ? 'البحث في الكتب الستة يحتاج اتصالاً بالإنترنت.' : 'Searching the Six Books needs an internet connection.')
                      : (s.ar ? 'تعذّر البحث الآن، حاول مرة أخرى.' : 'Search failed, please try again.'),
                  textAlign: TextAlign.center),
              const SizedBox(height: 6),
              Text(err.length > 160 ? err.substring(0, 160) : err,
                  textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: Colors.grey)),
            ]),
          ),
        if (!loading && !failed && rows != null) ...[
          Text(
              s.ar
                  ? 'النتائج: ${digits(rows!.length, true)}${rows!.length >= 40 ? '+' : ''}'
                  : 'Results: ${rows!.length}${rows!.length >= 40 ? '+' : ''}',
              style: const TextStyle(fontWeight: FontWeight.w800, color: Color(Brand.goldText))),
          const SizedBox(height: 6),
          if (rows!.isEmpty) Padding(padding: const EdgeInsets.all(20), child: Text(s.t('none'), textAlign: TextAlign.center)),
          for (final h in rows!)
            Card(
              child: InkWell(
                onTap: () => go(context, SixHadithScreen(h: h)),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  // تقرير المتابعة (٢١ ديسمبر): معاينة مطلع المتن ودرجته ومصدره، لا السند ولا الرقم المجرد
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(prophetWords(h.matn) ?? h.matn, maxLines: 3, overflow: TextOverflow.ellipsis, textDirection: TextDirection.rtl, style: quranStyle(18, context)),
                    const SizedBox(height: 6),
                    Row(children: [
                      if (listGrade(h) case (final g, final ok))
                        Container(
                          margin: const EdgeInsetsDirectional.only(end: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                          decoration: BoxDecoration(color: ok ? const Color(0x1F2E7D5B) : const Color(0x1FC00000), borderRadius: BorderRadius.circular(10)),
                          child: Text(g, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: ok ? const Color(Brand.green) : const Color(0xFFC00000))),
                        ),
                      Expanded(
                        child: Text('${s.ar ? 'رواه' : ''} ${h.bookAr.replaceFirst(RegExp('^(صحيح|سنن|جامع) '), '')} ${digits(displayNumber(h.book, h.number), s.ar)}',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(Brand.goldText))),
                      ),
                    ]),
                  ]),
                ),
              ),
            ),
        ],
      ],
    );
  }
}

/// صفحة الحديث: المتن ثم شرح الشيخ وحيد بالي (مقروء، صوتي، مرئي — ما توفّر منها).
class SixHadithScreen extends StatefulWidget {
  final SixHadith h;
  const SixHadithScreen({super.key, required this.h});
  @override
  State<SixHadithScreen> createState() => _SixHadithScreenState();
}

class _SixHadithScreenState extends State<SixHadithScreen> {
  Sharh? sharh;
  bool loaded = false;
  final _player = AudioPlayer();
  bool _audioOpen = false;

  @override
  void initState() {
    super.initState();
    SharhStore.of(widget.h.key).then((v) {
      if (mounted) setState(() {
        sharh = v;
        loaded = true;
      });
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggleAudio() async {
    if (_player.playing) {
      await _player.pause();
      return;
    }
    if (!_audioOpen) {
      await _player.setUrl(sharh!.audio!);
      _audioOpen = true;
    }
    await _player.play();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final h = widget.h;
    final first = h.matn.split(RegExp(r'\s+')).where((w) => w.length > 1).take(8).join(' ');
    return AppPage(title: '${h.bookAr} – ${digits(h.number, s.ar)}', children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(s.ar ? 'الحديث' : 'Hadith', style: const TextStyle(fontWeight: FontWeight.w800, color: Color(Brand.goldText))),
            const SizedBox(height: 6),
            SelectableText(h.matn, textDirection: TextDirection.rtl, style: quranStyle(21, context)),
            if (h.grades.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text([for (final (sc, g) in h.grades) '$sc: $g'].join(' · '), style: const TextStyle(fontSize: 13)),
            ],
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 6, children: [
              OutlinedButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: '${h.matn}\n\n[${h.bookAr} – ${h.number}]'));
                  toast(context, s.ar ? 'نُسخ الحديث' : 'Copied');
                },
                icon: const Icon(Icons.copy, size: 18),
                label: Text(s.ar ? 'نسخ' : 'Copy'),
              ),
              OutlinedButton.icon(
                onPressed: () => launchUrl(Uri.parse('https://dorar.net/hadith/search?q=${Uri.encodeComponent(first)}'),
                    mode: LaunchMode.externalApplication),
                icon: const Icon(Icons.verified_outlined, size: 18),
                label: Text(s.ar ? 'تحقق في الدرر السنية' : 'Verify on Dorar'),
              ),
            ]),
            const SizedBox(height: 6),
            Text(s.ar ? 'النص من مصدر رقمي مفتوح، ويُراجَع على الطبعات المحققة.' : 'Text from an open digital source, checked against verified editions.',
                style: const TextStyle(fontSize: 12, color: Colors.black54)),
          ]),
        ),
      ),
      // زر «الشرح الإيماني» تحت أحاديث البخاري: يفتح شرح الشيخ وحيد للحديث نفسه برقمه
      if (h.key.startsWith('bukhari:') && int.tryParse(h.number) != null)
        FutureBuilder<(int, int)?>(
          future: BukhariSharh.locate(int.parse(h.number)),
          builder: (context, snap) => snap.data == null
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF7A1C24), padding: const EdgeInsets.all(14)),
                    onPressed: () => openBukhariUnit(context, snap.data!.$1, snap.data!.$2),
                    icon: const Icon(Icons.menu_book_rounded),
                    label: const Text('الشرح الإيماني للشيخ وحيد بالي'),
                  ),
                ),
        ),
      if (!loaded) const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator())),
      if (sharh != null)
        LabeledCard(
          label: s.ar ? 'شرح الشيخ وحيد بالي' : 'Explanation by Sheikh Waheed Bali',
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if ((sharh!.video ?? '').isNotEmpty)
              FilledButton.icon(
                onPressed: () => launchUrl(Uri.parse(sharh!.video!), mode: LaunchMode.externalApplication),
                icon: const Icon(Icons.ondemand_video),
                label: Text(s.ar ? 'شاهد الشرح' : 'Watch the explanation'),
              ),
            if ((sharh!.audio ?? '').isNotEmpty) ...[
              const SizedBox(height: 8),
              StreamBuilder<bool>(
                stream: _player.playingStream,
                builder: (_, snap) => OutlinedButton.icon(
                  onPressed: _toggleAudio,
                  icon: Icon((snap.data ?? false) ? Icons.pause : Icons.headphones),
                  label: Text((snap.data ?? false) ? (s.ar ? 'إيقاف مؤقت' : 'Pause') : (s.ar ? 'استمع للشرح' : 'Listen to the explanation')),
                ),
              ),
            ],
            if ((sharh!.text ?? '').isNotEmpty) ...[
              const SizedBox(height: 10),
              SelectableText(sharh!.text!, textDirection: TextDirection.rtl, style: const TextStyle(fontSize: 17, height: 1.8)),
            ],
          ]),
        ),
      if (sharh != null && sharh!.apply.isNotEmpty)
        LabeledCard(
          label: 'التطبيق العملي: كيف نعمل بهذا الحديث؟',
          icon: Icons.directions_run_rounded,
          accent: SectionColors.apply,
          titleColor: SectionColors.heading,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final x in sharh!.apply) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('• $x', style: const TextStyle(fontSize: 16.5, height: 1.8))),
          ]),
        ),
    ]);
  }
}


/// درجة الحديث المختصرة لبطاقة المعاينة: الصحيحان «صحيح»، وغيرهما حكم الألباني إن وُجد.
(String, bool)? listGrade(SixHadith h) {
  if (h.book == 'bukhari' || h.book == 'muslim') return ('صحيح', true);
  final al = h.grades.where((g) => g.$1.startsWith('Al-Albani')).map((g) => g.$2.toLowerCase()).toList();
  if (al.isEmpty) return null;
  final a = al.first;
  if (RegExp('mawdu|fabricat').hasMatch(a)) return ('موضوع', false);
  if (RegExp('munkar').hasMatch(a)) return ('منكر', false);
  if (RegExp('shadh').hasMatch(a)) return ('شاذ', false);
  if (RegExp('daif|da.if|weak').hasMatch(a)) return ('ضعيف', false);
  if (a.contains('hasan') && a.contains('sahih')) return ('حسن صحيح', true);
  if (a.contains('sahih')) return ('صحيح', true);
  if (a.contains('hasan')) return ('حسن', true);
  return null;
}
