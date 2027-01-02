import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../widgets.dart';
import 'package:just_audio/just_audio.dart';
import '../logic/recitation.dart';
import 'speed_button.dart';
import '../logic/mushaf.dart';
import 'mushaf.dart';
import 'recite_check.dart';
import '../data/tafsir_videos.dart';
import 'tajweed_boards.dart';
import 'downloads.dart';
import '../data/manar.dart';
import 'quran_search.dart';
import 'tafsir_search.dart';
import 'bookmarks.dart';
import 'memorize.dart';
import 'extra_texts.dart';

class SurahIndexScreen extends StatefulWidget {
  const SurahIndexScreen({super.key});
  @override
  State<SurahIndexScreen> createState() => _SurahIndexScreenState();
}

class _SurahIndexScreenState extends State<SurahIndexScreen> {
  String q = '';
  final _c = TextEditingController();
  static const _ideas = ['واستعينوا بالصبر والصلاة', 'يا أيها الذين آمنوا', 'إن الله مع الصابرين', 'وقل رب زدني علما', 'ادعوني أستجب لكم'];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _fill(String v) {
    _c.text = v;
    _c.selection = TextSelection.collapsed(offset: v.length);
    setState(() => q = v);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final nq = normalizeArabic(q);
    final list = s.repo.surahs.where((x) => nq.isEmpty || normalizeArabic('${x.nameAr} ${x.nameEn}').contains(nq));
    // أمر الشيخ وحيد: «القرآن الكريم – تفسير – تطبيق» وتحته خانة بحث بجزء من آية
    final ayahSearch = quranKey(q).length >= 3;
    return AppPage(title: s.ar ? 'القرآن الكريم' : s.t('quran'), subtitle: s.ar ? 'تفسير – تطبيق' : s.t('quranD'), icon: Icons.menu_book_rounded, children: [
      TextField(
        controller: _c,
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          hintText: s.ar ? 'اكتب جزءاً من آية أو اسم سورة… مثل: واستعينوا بالصبر' : 'Type part of an ayah or a surah name…',
          border: const OutlineInputBorder(),
          suffixIcon: q.isEmpty ? null : IconButton(tooltip: s.ar ? 'مسح' : 'Clear', icon: const Icon(Icons.close), onPressed: () => _fill('')),
        ),
        onChanged: (v) => setState(() => q = v),
      ),
      const SizedBox(height: 8),
      if (q.isEmpty && s.ar)
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final w in _ideas) ActionChip(avatar: const Icon(Icons.search, size: 16), label: Text(w, style: const TextStyle(fontSize: 13)), onPressed: () => _fill(w)),
        ]),
      const SizedBox(height: 8),
      // أمر المالك (١٠ ديسمبر ١٠:٤٠ ص): البحث في جميع التفاسير بجميع اللغات، والأهم تفسير الشيخ وحيد
      if (q.trim().length >= 2)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: FilledButton.tonalIcon(
            onPressed: () => go(context, TafsirSearchScreen(query: q.trim())),
            icon: const Icon(Icons.manage_search_rounded),
            label: Text(s.ar ? 'ابحث عن «${q.trim()}» في كل التفاسير والترجمات' : 'Search “${q.trim()}” in all tafsirs'),
          ),
        ),
      if (ayahSearch) AyahSearchResults(query: q),
      // أمر المالك (٢٥ ديسمبر ٦:٥٢ ص، والصورة المقترحة المعتمدة ٦:٥٨ ص): «تضع كل الايقونات الرئيسية وتحت منها الفرعية في قائمة القرٱن»
      _QGroup(Icons.auto_stories_rounded, 0xFF123E73, s.ar ? 'القراءة' : 'Reading', [
        _QSub(s.t('openMushaf'), () => Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(builder: (_) => MushafScreen(page: s.lastPage)))),
        _QSub(s.ar ? 'سور القرآن الكريم' : 'Surahs', () => go(context, const SurahListScreen())),
        // أمر المالك (٩ ديسمبر): العلامات المرجعية ثم التحفيظ
        _QSub(s.ar ? 'العلامات المرجعية' : 'Bookmarks', () => go(context, const BookmarksScreen())),
      ]),
      _QGroup(Icons.headphones_rounded, 0xFF2E7D32, s.ar ? 'الاستماع' : 'Listening', [
        _QSub(s.ar ? 'استمع في المصحف' : 'Listen in the Mushaf', () => Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(builder: (_) => MushafScreen(page: s.lastPage)))),
        _QSub(s.ar ? 'تحميل التلاوات' : 'Download recitations', () => go(context, const DownloadsScreen())),
      ]),
      // خصائص ترتيل (أمر المالك ٢٤ ديسمبر ٢٠٢٦): التسميع والتصحيح، والبحث بالصوت
      _QGroup(Icons.record_voice_over_rounded, 0xFFC62828, s.ar ? 'الحفظ والتسميع' : 'Memorize & recite', [
        _QSub(s.ar ? 'التحفيظ' : 'Memorize', () => go(context, const MemorizeScreen())),
        _QSub(s.ar ? 'سمّعني وصحّح لي' : 'Recite & correct', () => go(context, const ReciteCheckScreen())),
        _QSub(s.ar ? 'سجل أخطائي' : 'My mistakes', () => go(context, const ReciteMistakesScreen())),
        _QSub(s.ar ? 'ابحث بصوتك' : 'Voice search', () => go(context, const VoiceSearchScreen())),
      ]),
      _QGroup(Icons.menu_book_rounded, 0xFF0E5A32, s.ar ? 'التفسير' : 'Tafsir', [
        _QSub(s.ar ? 'مقدمة «التفسير الإيماني العملي»' : 'Tafsir introduction', () => go(context, const ManarDocScreen(n: 0))),
        _QSub(s.ar ? 'خاتمة التفسير' : 'Tafsir conclusion', () => go(context, const ManarDocScreen(n: 114))),
      ]),
      // أمر المالك (٢٥ ديسمبر ٨:٤٦ م ثم ٩:٥٢ م): قسم «التجويد» — كتاب «البداية في علم التجويد» من كتب الشيخ وحيد في التطبيق،
      // «ضعه بدلا من التجويد المصور»
      _QGroup(Icons.graphic_eq_rounded, 0xFF8A4B0F, s.ar ? 'التجويد' : 'Tajweed', [
        // أمر المالك (٢٦ ديسمبر ٧:٠٨ ص): الكتاب مصوَّراً بلوحات ملوّنة، ومعه الكتاب كما هو
        _QSub(s.ar ? 'البداية في علم التجويد (مصوَّر)' : 'Beginning in Tajweed (illustrated)', () => go(context, const TajweedBoardsScreen())),
      ]),
      // أمر المالك (٩ ديسمبر ١١:٣٠ ص): السور خلف أيقونة؛ وتظهر هنا فقط نتائج البحث باسم السورة
      if (nq.isNotEmpty) SectionTitle(s.ar ? 'سور القرآن الكريم' : 'Surahs'),
      if (nq.isNotEmpty)
      for (final x in list)
        ItemRow(
          badge: digits(x.number, s.ar),
          title: x.name(s.ar),
          subtitle: '${digits(x.ayahCount, s.ar)} ${s.t('ayahs')} – ${s.t('page')} ${digits(startPageOf(x.number), s.ar)}',
          onTap: () => Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(builder: (_) => MushafScreen(page: startPageOf(x.number)))),
        ),
    ]);
  }
}

class SurahScreen extends StatefulWidget {
  final int number;
  const SurahScreen({super.key, required this.number});
  @override
  State<SurahScreen> createState() => _SurahScreenState();
}

class _SurahScreenState extends State<SurahScreen> {
  bool _loading = false, _failed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loading && !_failed && !AppScope.of(context).repo.hasFullSurah(widget.number)) {
      _loading = true; // بلا setState: نحن داخل أول بناء للشاشة
      Future.microtask(_load);
    }
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    final ok = await AppScope.of(context).repo.ensureSurah(widget.number);
    if (mounted) {
      setState(() {
        _loading = false;
        _failed = !ok;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final number = widget.number;
    final su = s.repo.surah(number);
    final ayahs = s.repo.quran[number];
    return AppPage(title: '${s.ar ? 'سورة ' : ''}${su.name(s.ar)}', icon: Icons.menu_book_rounded, subtitle: '${digits(su.ayahCount, s.ar)} ${s.t('ayahs')}', children: [
      FutureBuilder<Map<int, String>>(
        future: TafsirVideos.load(),
        builder: (_, snap) {
          final v = snap.data?[number];
          return v == null ? const SizedBox.shrink() : Padding(padding: const EdgeInsets.only(bottom: 10), child: TafsirVideoButton(video: v, ar: s.ar));
        },
      ),
      Row(children: [
        Text(s.ar ? 'حجم الخط' : 'Font size', style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(width: 8),
        OutlinedButton(onPressed: () => s.changeFont(-2), child: const Text('A−')),
        const SizedBox(width: 6),
        OutlinedButton(onPressed: () => s.changeFont(2), child: const Text('A+')),
      ]),
      const SizedBox(height: 10),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: OutlinedButton.icon(
          onPressed: () => go(context, MushafScreen(page: startPageOf(number), focus: (number, 1))),
          icon: const Icon(Icons.auto_stories),
          label: Text(s.t('inMushaf')),
        ),
      ),
      const SizedBox(height: 8),
      if (ayahs != null) ListenBar(surah: number, from: 1, to: ayahs.length),
      const SizedBox(height: 10),
      if (_loading) Padding(padding: const EdgeInsets.all(24), child: Column(children: [const CircularProgressIndicator(), const SizedBox(height: 10), Text(s.t('loadingSurah'))])),
      if (_failed && (ayahs == null || ayahs.length < su.ayahCount))
        LabeledCard(
          label: s.t('quran'),
          tone: Tone.gold,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.t('surahOffline')),
            const SizedBox(height: 8),
            OutlinedButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: Text(s.t('retry'))),
          ]),
        ),
      if (ayahs != null)
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: Color(Brand.gold), width: 1.5)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: StreamBuilder<int?>(
              stream: Recitation.instance.currentAyah,
              builder: (context, snap) {
                final playing = Recitation.instance.surah == number ? snap.data : null;
                return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (number != 1 && number != 9)
                    Text('بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ', textAlign: TextAlign.center, style: quranStyle(s.quranFont, context)),
                  for (var i = 0; i < ayahs.length; i++)
                    InkWell(
                      onTap: () => go(context, AyahScreen(surah: number, ayah: i + 1)),
                      child: Container(
                        color: playing == i + 1 ? const Color(0x33C9A04A) : null,
                        child: Text('${ayahs[i]} ﴿${digits(i + 1, true)}﴾', textDirection: TextDirection.rtl, style: quranStyle(s.quranFont, context)),
                      ),
                    ),
                ]);
              },
            ),
          ),
        ),
      Text(s.t('quranSrc'), style: TextStyle(fontSize: 11.5, color: Theme.of(context).hintColor)),
    ]);
  }
}

/// شريط التلاوة: اختيار القارئ، وتشغيل/إيقاف، والآية التي تُتلى الآن.
class ListenBar extends StatelessWidget {
  final int surah, from, to;
  const ListenBar({super.key, required this.surah, required this.from, required this.to});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final rec = reciterById(s.reciter);
    final player = Recitation.instance.player;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(Brand.goldLight)),
        color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF16231B) : const Color(0xFFFFFBF1),
      ),
      child: Row(children: [
        StreamBuilder<PlayerState>(
          stream: player.playerStateStream,
          builder: (context, snap) {
            final on = (snap.data?.playing ?? false) && Recitation.instance.surah == surah && snap.data?.processingState != ProcessingState.completed;
            final busy = snap.data?.processingState == ProcessingState.loading || snap.data?.processingState == ProcessingState.buffering;
            return IconButton.filled(
              tooltip: s.t(on ? 'stop' : 'listen'),
              style: IconButton.styleFrom(backgroundColor: const Color(Brand.green)),
              onPressed: () async {
                if (on) {
                  await Recitation.instance.stop();
                } else {
                  try {
                    await Recitation.instance.play(rec, surah, from, to);
                  } catch (_) {
                    if (context.mounted) toast(context, s.t('audioFail'));
                  }
                }
              },
              icon: busy && on ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Icon(on ? Icons.stop : Icons.play_arrow, color: Colors.white),
            );
          },
        ),
        const SizedBox(width: 8),
        Text(s.t(from == to ? 'listenAyah' : 'listen'), style: const TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(width: 8),
        Expanded(
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: rec.id,
              items: [for (final (id, name, header) in reciterMenu(s.ar)) DropdownMenuItem(value: id ?? 'h:$name', enabled: !header, child: Text(name, overflow: TextOverflow.ellipsis, style: header ? const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF8A6D1F)) : null))],
              onChanged: (v) {
                if (v != null) s.setReciter(v);
              },
            ),
          ),
        ),
        const SizedBox(width: 6),
        SpeedButton(ar: s.ar, bg: const Color(0xFFE8F2EA), fg: const Color(Brand.green)),
      ]),
    );
  }
}

/// صفحة الآية بالترتيب المعتمد: النص، خلاصة التفسير، رسالة الآية، التطبيق العملي، ثم أزرار التنقل.
class AyahScreen extends StatelessWidget {
  final int surah, ayah;
  const AyahScreen({super.key, required this.surah, required this.ayah});
  @override
  Widget build(BuildContext context) {
    final r = AppScope.of(context).repo;
    if (Manar.loaded(surah) && r.ayahText(surah, ayah) != null) return _body(context);
    // تفسير «منار العاملين» يُقرأ من ملف السورة أول مرة، ونص السورة يُنزَّل إن لم يكن على الجهاز
    return FutureBuilder<void>(
      future: Future.wait([Manar.load(surah), if (r.ayahText(surah, ayah) == null) r.ensureSurah(surah).catchError((_) => false)]),
      builder: (c, snap) => snap.connectionState == ConnectionState.done
          ? _body(c)
          : AppPage(title: AppScope.of(c).t('quran'), children: const [Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))]),
    );
  }

  Widget _body(BuildContext context) {
    final s = AppScope.of(context);
    final r = s.repo;
    final text = r.ayahText(surah, ayah);
    if (text == null) return AppPage(title: s.t('quran'), children: [Padding(padding: const EdgeInsets.all(24), child: Text(s.t('notHere'), textAlign: TextAlign.center))]);
    s.markRead(surah, ayah);
    final t = r.tafsirFor(surah, ayah);
    final last = r.quran[surah]!.length;
    final name = r.surah(surah);
    String n(int i) => digits(i, s.ar);
    void open(int a) => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => AyahScreen(surah: surah, ayah: a)));
    return AppPage(title: '${name.name(s.ar)} – ${n(ayah)}', icon: Icons.auto_stories_rounded, children: [
      LabeledCard(
        label: '${n(1)} – ${s.t('text')}',
        child: Text('$text ﴿${digits(ayah, true)}﴾', textDirection: TextDirection.rtl, style: quranStyle(s.quranFont, context)),
      ),
      ListenBar(surah: surah, from: ayah, to: ayah),
      const SizedBox(height: 8),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: OutlinedButton.icon(
          onPressed: () => go(context, MushafScreen(page: startPageOf(surah), focus: (surah, ayah))),
          icon: const Icon(Icons.auto_stories),
          label: Text(s.t('inMushaf')),
        ),
      ),
      const SizedBox(height: 12),
      FutureBuilder<Map<int, String>>(
        future: TafsirVideos.load(),
        builder: (c, snap) {
          final v = snap.data?[surah];
          return v == null ? const SizedBox.shrink() : Padding(padding: const EdgeInsets.only(bottom: 10), child: TafsirVideoButton(video: v, ar: s.ar));
        },
      ),
      // أمر المالك (٢ يناير ٢٠٢٧ ٦:٥٠ ص): «احذف كل الملاحظات» — لا «لم يُعتمد شرح هذه الآية بعد…»
      if (t == null)
        const SizedBox.shrink()
      else ...[
        LabeledCard(
          icon: Icons.menu_book_rounded,
          accent: SectionColors.tafsir,
          titleColor: SectionColors.heading,
          label: '${t.source == Manar.source && s.ar ? 'خلاصة التفسير' : s.t('tafsir')}${t.from != t.to ? ' (${n(t.from)}–${n(t.to)})' : ''}',
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t.tafsir, textDirection: TextDirection.rtl, style: TextStyle(fontSize: 17, height: 1.95, color: SectionColors.text(context, const Color(0xFF14301F)))),
            const SizedBox(height: 6),
            Text('${s.t('src')}: ${t.source == Manar.source && !s.ar ? Manar.sourceEn : t.source}', style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
          ]),
        ),
        LabeledCard(
          icon: Icons.favorite_rounded,
          accent: SectionColors.message,
          titleColor: SectionColors.heading,
          tone: Tone.gold,
          label: t.source == Manar.source && s.ar ? 'رسالة الآية إليك' : s.t('msg'),
          child: Text(t.message, textDirection: TextDirection.rtl, style: TextStyle(fontSize: 17, height: 1.95, fontWeight: FontWeight.w700, color: SectionColors.text(context, SectionColors.message))),
        ),
        LabeledCard(
          icon: Icons.task_alt_rounded,
          accent: SectionColors.apply,
          titleColor: SectionColors.heading,
          label: t.source == Manar.source && s.ar ? 'كيف نطبّق هذه الآية في حياتنا العملية؟' : s.t('app'),
          child: Bullets(t.applications, numbered: true, marker: SectionColors.text(context, SectionColors.apply),
              style: TextStyle(fontSize: 16.5, height: 1.9, color: SectionColors.text(context, SectionColors.apply))),
        ),
        if (t.source != Manar.source) const SampleNote(),
        ExtraTextsCards(surah: surah, ayah: ayah), // التفسير الإضافي والمعاني (أمر المالك ٩ ديسمبر)
        if (surah == 114 && ayah == last && Manar.doc(114).isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: FilledButton.icon(
              onPressed: () => go(context, const ManarDocScreen(n: 114)),
              icon: const Icon(Icons.flag_outlined),
              label: Text(s.ar ? 'خاتمة التفسير' : 'Conclusion of the tafsir'),
            ),
          ),
      ],
      Wrap(spacing: 8, runSpacing: 8, children: [
        if (ayah > 1) OutlinedButton(onPressed: () => open(ayah - 1), child: Text(s.t('prev'))),
        if (ayah < last) OutlinedButton(onPressed: () => open(ayah + 1), child: Text(s.t('next'))),
        FavButton('ayah:$surah:$ayah'),
        LaterButton('ayah:$surah:$ayah'),
        // أمر الشيخ وحيد (٣١ ديسمبر ٦:٤٤ ص): «كلمة نسخ تنسخ الآية ولا تنسخ التفسير… اريدها تنسخ تفسيرها أيضاً»
        OutlinedButton.icon(
          key: const Key('ayahCopy'),
          icon: const Icon(Icons.copy),
          label: Text(s.t('share')),
          onPressed: () {
            final ref = '[${name.nameAr}: $ayah]';
            final tf = t == null
                ? ''
                : [
                    '\n\n${t.source == Manar.source ? 'خلاصة التفسير' : s.t('tafsir')}:\n${t.tafsir}',
                    if (t.message.isNotEmpty) '\n\n${t.source == Manar.source ? 'رسالة الآية إليك' : s.t('msg')}:\n${t.message}',
                    if (t.applications.isNotEmpty) '\n\n${t.source == Manar.source ? 'كيف نطبّق هذه الآية في حياتنا العملية؟' : s.t('app')}\n${[for (var i = 0; i < t.applications.length; i++) '${i + 1}. ${t.applications[i]}'].join('\n')}',
                    '\n\n${s.t('src')}: ${t.source}',
                  ].join();
            void cp(String x, String what) {
              Clipboard.setData(ClipboardData(text: '$x\n— تطبيق الشريعة في حياتك'));
              toast(context, 'نُسخ $what');
            }
            if (tf.isEmpty) return cp('$text $ref', 'الآية');
            showModalBottomSheet<void>(
              context: context,
              showDragHandle: true,
              builder: (c) => SafeArea(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  ListTile(key: const Key('ayahCopyWithTafsir'), leading: const Icon(Icons.menu_book_rounded), title: const Text('نسخ الآية وتفسيرها'), onTap: () {
                    Navigator.pop(c);
                    cp('$text $ref$tf', 'الآية وتفسيرها');
                  }),
                  ListTile(leading: const Icon(Icons.format_quote_rounded), title: const Text('نسخ الآية فقط'), onTap: () {
                    Navigator.pop(c);
                    cp('$text $ref', 'الآية');
                  }),
                ]),
              ),
            );
          },
        ),
        OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: Text(s.t('back'))),
      ]),
    ]);
  }
}

/// مقدمة تفسير «منار العاملين» (0) أو خاتمته (114).
class ManarDocScreen extends StatelessWidget {
  final int n;
  const ManarDocScreen({super.key, required this.n});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return FutureBuilder<void>(
      future: Manar.load(n),
      builder: (context, snap) {
        final blocks = Manar.doc(n);
        final title = n == 0 ? 'مقدمة الكتاب' : 'خاتمة التفسير';
        var item = 0;
        return AppPage(
          title: title,
          icon: Icons.auto_stories_rounded,
          subtitle: 'التفسير الإيماني العملي للقرآن – الشيخ وحيد بالي ود. إبراهيم متولي',
          children: [
            if (snap.connectionState != ConnectionState.done)
              const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))
            else
              for (final (type, text) in blocks)
                if (type == 'heading' && text != title)
                  Padding(
                    padding: const EdgeInsets.only(top: 14, bottom: 6),
                    child: Text(text, textDirection: TextDirection.rtl, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: Color(Brand.green))),
                  )
                else if (type == 'heading')
                  const SizedBox.shrink()
                else if (type == 'item')
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text('(${digits(++item, true)}) $text', textDirection: TextDirection.rtl, style: const TextStyle(height: 1.8)),
                  )
                else if (type == 'box')
                  LabeledCard(label: '❖', tone: Tone.gold, child: Text(text, textDirection: TextDirection.rtl, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, height: 1.8)))
                else if (type == 'sign')
                  Text(text, textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: Theme.of(context).hintColor))
                else
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(text, textDirection: TextDirection.rtl, style: const TextStyle(height: 1.9, fontSize: 16)),
                  ),
          ],
        );
      },
    );
  }
}


/// «سور القرآن الكريم» (أمر المالك ٩ ديسمبر): أيقونة تفتح قائمة السور.
class SurahListScreen extends StatelessWidget {
  const SurahListScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return AppPage(title: s.ar ? 'سور القرآن الكريم' : 'Surahs', subtitle: s.ar ? 'اضغط السورة لتفتحها في المصحف' : 'Tap to open in the mushaf', icon: Icons.format_list_numbered_rtl_rounded, children: [
      for (final x in s.repo.surahs)
        ItemRow(
          badge: digits(x.number, s.ar),
          title: x.name(s.ar),
          subtitle: '${digits(x.ayahCount, s.ar)} ${s.t('ayahs')} – ${s.t('page')} ${digits(startPageOf(x.number), s.ar)}',
          onTap: () => Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(builder: (_) => MushafScreen(page: startPageOf(x.number)))),
        ),
    ]);
  }
}


/// أيقونة رئيسية وتحتها فروعها ظاهرة (أمر المالك ٢٥ ديسمبر).
class _QGroup extends StatelessWidget {
  final IconData icon;
  final int color;
  final String title;
  final List<_QSub> subs;
  const _QGroup(this.icon, this.color, this.title, this.subs);
  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 10),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              CircleAvatar(radius: 20, backgroundColor: Color(color), child: Icon(icon, color: Colors.white, size: 22)),
              const SizedBox(width: 10),
              Expanded(child: Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(color)))),
            ]),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 50),
              child: Wrap(spacing: 8, runSpacing: 8, children: [
                for (final x in subs) ActionChip(label: Text(x.label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)), onPressed: x.onTap),
              ]),
            ),
          ]),
        ),
      );
}

class _QSub {
  final String label;
  final VoidCallback onTap;
  const _QSub(this.label, this.onTap);
}

/// كتاب «البداية في علم التجويد» في assets/books/waheed.json (سلسلة البدايات، بتقديم الشيخ وحيد بالي)
const tajweedBookId = '15';
