// قسم «بطاقات دعوية» (أمر المالك ٢٠ ديسمبر ٢٠٢٦، ونموذجه بطاقاته الأربع):
// خلفية بيضاء، شريط «قال رسول الله ﷺ :»، الحديث بخط عريض كبير بالأسود والأحمر والأخضر، وفي الأسفل الكتاب ورقم الحديث.
// الأحاديث من صحيحي البخاري ومسلم في التطبيق، بنصها كما هو.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/quran_remote.dart';
import '../logic/smart_search.dart' show smartNorm;
import '../state.dart';
import 'dawah_frames.dart';
import '../data/six_books.dart';
import '../logic/dawah_card.dart';
import '../logic/native.dart';
import '../util/arabic.dart';
import '../widgets.dart';

/// تنبيه بطاقتك: لا يُنسب إلى الوحي ما ليس منه
const ownCardHint = 'إن كتبت آية أو حديثاً فانقله كما هو واذكر مصدره.';

/// أمثلة البداية: الأحاديث الأربعة في بطاقات المالك (مسلم ٢٧٣١، مسلم ٢٦٩٨، البخاري ٥٠٠٩، مسلم ١١٥٣).
const dawahExamples = [('muslim', '6926'), ('muslim', '6852'), ('bukhari', '5009'), ('muslim', '2713')];

/// أمثلة الآيات: الحجرات ١٠، والشرح ٦، والرعد ٢٨.
const dawahAyahExamples = [(49, 10), (94, 6), (13, 28)];

/// سطر في قائمة البطاقات: حديث أو آية.
class DawahEntry {
  final SixHadith? h;
  final int surah, ayah;
  final String words, source;
  const DawahEntry.hadith(SixHadith this.h, this.words, this.source)
      : surah = 0,
        ayah = 0;
  const DawahEntry.ayah(this.surah, this.ayah, this.words, this.source) : h = null;
  bool get isAyah => h == null;
}

class DawahCardsScreen extends StatefulWidget {
  const DawahCardsScreen({super.key});
  @override
  State<DawahCardsScreen> createState() => _DawahCardsScreenState();
}

class _DawahCardsScreenState extends State<DawahCardsScreen> {
  final _q = TextEditingController();
  List<DawahEntry> _items = [];
  bool _busy = true;
  String? _err;

  /// ما يُبحث فيه: ٠ الكل، ١ الأحاديث، ٢ الآيات القرآنية
  int _kind = 0;
  static List<String>? _quranNorm;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _examples());
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  String _surahName(int n) {
    try {
      return AppScope.of(context).repo.surah(n).nameAr;
    } catch (_) {
      return '$n';
    }
  }

  DawahEntry _ayahEntry(int su, int a, String text) =>
      DawahEntry.ayah(su, a, ayahCardWords(QuranRemote.stripBasmala(su, a, text)), 'سورة ${_surahName(su)}: ${digits(a, true)}');

  Future<List<DawahEntry>> _hadithExamples() async {
    await MuslimNumbers.load();
    final all = await LocalSixBooks.all();
    if (all == null) return const [];
    final out = <DawahEntry>[];
    for (final (b, n) in dawahExamples) {
      for (final x in all) {
        if (x.$1 == b && x.$2 == n) {
          final h = SixHadith(x.$1, b == 'bukhari' ? 'صحيح البخاري' : 'صحيح مسلم', x.$2, x.$3, x.$4);
          out.add(DawahEntry.hadith(h, prophetWords(h.matn) ?? h.matn, '${h.bookAr} ${digits(displayNumber(h.book, h.number), true)}'));
          break;
        }
      }
    }
    return out;
  }

  Future<void> _examples() async {
    setState(() => _busy = true);
    final out = <DawahEntry>[];
    // الأحاديث تُحمَّل مع الآيات في الوقت نفسه فلا تتأخر
    final hadithF = _kind != 2 ? _hadithExamples() : Future.value(const <DawahEntry>[]);
    if (_kind != 1) {
      final q = await QuranRemote.bundled();
      if (q != null) {
        for (final (su, a) in dawahAyahExamples) {
          for (final r in q) {
            if (r[0] == su && r[1] == a) {
              out.add(_ayahEntry(su, a, '${r[4]}'));
              break;
            }
          }
        }
      }
    }
    // أمر المالك (٢٥ ديسمبر): الصفحة لا تبقى فارغة — الآيات الجاهزة تظهر فوراً ثم تلحقها الأحاديث
    if (!mounted) return;
    if (out.isNotEmpty) setState(() => (_items = List.of(out), _busy = false));
    if (_kind != 2) out.insertAll(0, await hadithF);
    if (!mounted) return;
    setState(() {
      _items = out;
      _busy = false;
      _err = out.isEmpty && _kind == 1 ? 'نزّل «الكتب الستة» من «التحميل دون إنترنت» أولاً.' : null;
    });
  }

  Future<void> _search() async {
    final q = _q.text.trim();
    if (q.isEmpty) return _examples();
    setState(() => _busy = true);
    final out = <DawahEntry>[], ayatOut = <DawahEntry>[];
    var noBooks = false, ayahFirst = false;
    if (_kind != 2) {
      try {
        await MuslimNumbers.load();
        // أمر المالك (٢٢ ديسمبر ٨:٣١ م): البحث في الكتب الستة كلها لا في الصحيحين وحدهما،
        // ويُقبل من غير الصحيحين ما صححه أو حسّنه الألباني فقط (مثل «احفظ الله يحفظك» في الترمذي)
        final seen = <String>{};
        final r = [
          ...await LocalSixBooks.search(q, book: 'bukhari', limit: 25),
          ...await LocalSixBooks.search(q, book: 'muslim', limit: 25),
          ...await LocalSixBooks.search(q, limit: 60),
        ].where((h) => cardHadithOk(h) && prophetWords(h.matn) != null && seen.add(h.key));
        for (final h in r) {
          out.add(DawahEntry.hadith(h, prophetWords(h.matn)!, sourceLine(h, null)));
        }
      } catch (_) {
        noBooks = true;
      }
    }
    if (_kind != 1) {
      final quran = await QuranRemote.bundled();
      if (quran != null) {
        _quranNorm ??= [for (final r in quran) quranCardNorm('${r[4]}')];
        // أمر المالك (٢٢ ديسمبر): طلب سورة باسمها («الفاتحة» أو «سورة الإخلاص») يعطي آياتها، والقصيرة كاملة في بطاقة
        final su = surahFromQuery(q, [for (var n = 1; n <= 114; n++) _surahName(n)]);
        if (su != null) {
          final ayat = [for (final r in quran) if (r[0] == su) (r[1] as int, QuranRemote.stripBasmala(su, r[1] as int, '${r[4]}'))];
          final whole = wholeSurahWords(ayat);
          ayahFirst = true;
          if (whole != null) ayatOut.add(DawahEntry.ayah(su, 0, whole, 'سورة ${_surahName(su)}'));
          for (final (a, t) in ayat.take(40)) {
            ayatOut.add(_ayahEntry(su, a, t));
          }
        }
        // الآية التي فيها كلمات البحث متتابعة أولاً، ثم بقية الآيات
        final found = searchAyatForCards(quran, _quranNorm!, q, limit: 60).where((x) => x.$1 != su).toList();
        bool phrase((int, int, String) x) => ayahHasPhrase(quranCardNorm(x.$3), q);
        if (found.any(phrase)) ayahFirst = true;
        for (final x in [...found.where(phrase), ...found.where((x) => !phrase(x))].take(30)) {
          ayatOut.add(_ayahEntry(x.$1, x.$2, x.$3));
        }
      }
    }
    if (!mounted) return;
    // في «الكل»: إن كان المكتوب آيةً أو اسم سورة فالآيات أولاً، وإلا فالأحاديث أولاً
    final all = ayahFirst ? [...ayatOut, ...out] : [...out, ...ayatOut];
    setState(() {
      _items = all;
      _busy = false;
      _err = all.isNotEmpty
          ? null
          : noBooks && _kind == 1
              ? 'نزّل «الكتب الستة» من «التحميل دون إنترنت» أولاً.'
              : 'لم أجد ${_kind == 1 ? 'حديثاً' : _kind == 2 ? 'آية' : 'حديثاً ولا آية'} بهذه الكلمات.';
    });
  }

  void _pick(int kind, String q) {
    setState(() {
      _kind = kind;
      _q.text = q;
    });
    _search();
  }

  Widget _topic(IconData icon, String t, VoidCallback onTap) => Card(
        margin: EdgeInsets.zero,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, color: const Color(cardGreen)),
            const SizedBox(width: 8),
            Flexible(child: Text(t, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
          ]),
        ),
      );

  Future<void> _writeOwn() async {
    final t = TextEditingController(), src = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('اكتب بطاقتك'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              controller: t,
              autofocus: true,
              minLines: 4,
              maxLines: 8,
              maxLength: 300,
              decoration: InputDecoration(hintText: 'اكتب هنا نص البطاقة', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
            ),
            TextField(
              controller: src,
              maxLength: 60,
              decoration: InputDecoration(hintText: 'اسمك أو المصدر (اختياري)', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
            ),
            const Text(ownCardHint, style: TextStyle(fontSize: 13, color: Color(0xFF8A4B0F))),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('التالي: صمّم البطاقة')),
        ],
      ),
    );
    final words = t.text.trim(), source = src.text.trim();
    t.dispose();
    src.dispose();
    if (ok != true || !mounted) return;
    if (words.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اكتب نص البطاقة أولاً')));
      return;
    }
    go(context, DawahCardScreen(words: words, source: source, own: true));
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(title: 'بطاقات دعوية', subtitle: 'حديث أو آية في بطاقة تشاركها', icon: Icons.style_rounded, children: [
      TextField(
        controller: _q,
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => _search(),
        decoration: InputDecoration(
          hintText: 'اكتب كلمات من حديث أو آية',
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: IconButton(icon: const Icon(Icons.arrow_back_rounded), tooltip: 'بحث', onPressed: _search),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      // أمر المالك (٢٥ ديسمبر ٦:٥٦ م): «اذا المستخدم يريد ان يكتب بنفسه بطاقة دعوية»
      const SizedBox(height: 8),
      Material(
        color: const Color(0xFFC9A84A),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: _writeOwn,
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              Icon(Icons.edit_note_rounded, size: 30, color: Color(0xFF1B2A1B)),
              SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('اكتب بطاقتك بنفسك', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: Color(0xFF1B2A1B))),
                  Text('نصيحة، دعاء، أو كلمة طيبة… ثم اختر الخط والبرواز', style: TextStyle(fontSize: 13, color: Color(0xFF1B2A1B))),
                ]),
              ),
            ]),
          ),
        ),
      ),
      const SizedBox(height: 8),
      Wrap(spacing: 8, children: [
        for (final (i, t) in const [(0, 'الكل'), (1, 'الأحاديث'), (2, 'الآيات القرآنية')])
          ChoiceChip(
            label: Text(t),
            selected: _kind == i,
            onSelected: (_) {
              setState(() => _kind = i);
              _search();
            },
          ),
      ]),
      // أمر المالك (٢٥ ديسمبر ٦:٥٢ ص، والصورة المقترحة المعتمدة): تنظيم صفحة البطاقات — مواضيع جاهزة ثم أمثلة
      const SizedBox(height: 10),
      const SectionTitle('اختر موضوعاً'),
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 2.4,
        children: [
          _topic(Icons.auto_stories_rounded, 'آيات مختارة', () => _pick(2, '')),
          _topic(Icons.format_quote_rounded, 'أحاديث مختارة', () => _pick(1, '')),
          _topic(Icons.volunteer_activism_rounded, 'أدعية وأذكار', () => _pick(0, 'الدعاء')),
          _topic(Icons.favorite_rounded, 'أخلاق وآداب', () => _pick(0, 'حسن الخلق')),
        ],
      ),
      const SizedBox(height: 6),
      SectionTitle(_q.text.trim().isEmpty ? 'أمثلة جاهزة' : 'النتائج'),
      if (_busy) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
      if (!_busy && _err != null) Padding(padding: const EdgeInsets.all(16), child: Text(_err!, textAlign: TextAlign.center)),
      if (!_busy)
        for (final e in _items)
          Card(
            margin: const EdgeInsets.symmetric(vertical: 5),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Color(0xFFC9A227), width: 1.4)),
            child: ListTile(
              leading: Icon(e.isAyah ? Icons.auto_stories_rounded : Icons.format_quote_rounded, color: const Color(cardGreen)),
              title: Text(e.words, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(height: 1.6)),
              subtitle: Text(e.source),
              trailing: const Icon(Icons.style_rounded),
              onTap: () => go(context, e.isAyah ? DawahCardScreen(words: e.words, source: e.source, ayah: true) : DawahCardScreen(h: e.h)),
            ),
          ),
    ]);
  }
}

/// شاشة البطاقة الواحدة: البطاقة، ثم «مشاركة البطاقة» و«حفظ في الهاتف».
class DawahCardScreen extends StatefulWidget {
  /// حديث من الكتب الستة، أو نص جاهز ومصدره (من «مشاركة كصورة» في شاشات الحديث)
  final SixHadith? h;
  final String? words, source;

  /// بطاقة آية: مطلعها «قال الله تعالى:»، ونصها من المصحف كما هو
  final bool ayah;

  /// بطاقة يكتبها المستخدم بنفسه (أمر المالك ٢٥ ديسمبر ٦:٥٦ م): بلا مطلع، ونصها ومصدرها منه
  final bool own;
  const DawahCardScreen({super.key, this.h, this.words, this.source, this.ayah = false, this.own = false});
  @override
  State<DawahCardScreen> createState() => _DawahCardScreenState();
}

class _DawahCardScreenState extends State<DawahCardScreen> {
  final _key = GlobalKey();
  SixHadith? _twin;
  bool _ready = false, _busy = false;

  /// الخط والبرواز اللذان اختارهما المستخدم (يُحفظان لما بعد)
  int _font = 0, _frame = cardDefaultFrame, _palette = 0;

  /// أمر المالك (٢٥ ديسمبر ٧:٠١ م والصورة المعتمدة ٧:٠٤ م): أربع أيقونات تحت البطاقة، وخيارات المفتوحة منها وحدها في سطر واحد
  /// ٠ الخط، ١ الألوان، ٢ البرواز، ٣ النص (لبطاقتك)، و-١ لا شيء مفتوح
  late int _tool = widget.own ? 3 : 0;
  late final _ownText = TextEditingController(text: widget.own ? widget.words ?? '' : '');
  late final _ownSrc = TextEditingController(text: widget.own ? widget.source ?? '' : '');

  @override
  void dispose() {
    _ownText.dispose();
    _ownSrc.dispose();
    super.dispose();
  }

  Widget _toolBtn(int i, IconData ic, String t) {
    final on = _tool == i;
    const g = Color(cardGreen);
    return Semantics(
      button: true,
      selected: on,
      label: t,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => setState(() => _tool = on ? -1 : i),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: on ? g : Colors.white,
                border: Border.all(color: on ? const Color(0xFFC9A84A) : g, width: 2),
              ),
              child: Icon(ic, color: on ? Colors.white : g),
            ),
            const SizedBox(height: 3),
            Text(t, style: const TextStyle(fontWeight: FontWeight.w800, color: g)),
          ]),
        ),
      ),
    );
  }

  Widget _strip(double h, List<Widget> items) => ArrowStrip(key: ValueKey(_tool), height: h, items: items);

  Widget _panel() {
    switch (_tool) {
      case 0:
        return _strip(52, [
          for (var i = 0; i < cardFonts.length; i++)
            ChoiceChip(
              label: Text(cardFonts[i].$2, style: TextStyle(fontFamily: cardFonts[i].$1, fontSize: 17)),
              selected: _font == i,
              onSelected: (_) => _pick(font: i),
            ),
        ]);
      case 1:
        return _strip(52, [
          for (var i = 0; i < cardPalettes.length; i++)
            ChoiceChip(
              avatar: Row(mainAxisSize: MainAxisSize.min, children: [
                for (final c in [cardPalettes[i].$3, cardPalettes[i].$4]) Container(width: 9, height: 18, color: Color(c)),
              ]),
              label: Text(cardPalettes[i].$1),
              selected: _palette == i,
              onSelected: (_) => _pick(palette: i),
            ),
        ]);
      case 2:
        return _strip(108, [
          for (final i in cardFrameOrder)
            Semantics(
              button: true,
              selected: _frame == i,
              label: 'برواز ${cardFrames[i]}',
              child: InkWell(
                onTap: () => _pick(frame: i),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 84,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _frame == i ? const Color(0xFFC9A84A) : Colors.black12, width: _frame == i ? 3 : 1),
                  ),
                  child: Column(children: [
                    SizedBox(
                      width: 64,
                      height: 64,
                      child: cardFrameAsset(i) != null
                          ? Image.asset(cardFrameAsset(i)!, fit: BoxFit.fill)
                          : CustomPaint(foregroundPainter: IslamicFramePainter(i), child: Container(color: frameBackground(i))),
                    ),
                    const SizedBox(height: 3),
                    Text(cardFrames[i], maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
                  ]),
                ),
              ),
            ),
        ]);
      case 3:
        return Column(children: [
          TextField(
            controller: _ownText,
            minLines: 3,
            maxLines: 6,
            maxLength: 300,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(labelText: 'نص بطاقتك', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
          ),
          TextField(
            controller: _ownSrc,
            maxLength: 60,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(labelText: 'اسمك أو المصدر (اختياري)', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
          ),
          Text(ownCardHint, style: const TextStyle(fontSize: 13, color: Color(0xFF8A4B0F))),
        ]);
    }
    return const SizedBox.shrink();
  }

  Future<void> _pick({int? font, int? frame, int? palette}) async {
    setState(() {
      _font = font ?? _font;
      _frame = frame ?? _frame;
      _palette = palette ?? _palette;
    });
    final p = await SharedPreferences.getInstance();
    await p.setInt(cardFontPref, _font);
    await p.setInt(cardFramePref, _frame);
    await p.setInt(cardPalettePref, _palette);
  }

  @override
  void initState() {
    super.initState();
    () async {
      final p = await SharedPreferences.getInstance();
      _font = (p.getInt(cardFontPref) ?? 0).clamp(0, cardFonts.length - 1);
      _frame = (p.getInt(cardFramePref) ?? cardDefaultFrame).clamp(0, cardFrames.length - 1);
      _palette = (p.getInt(cardPalettePref) ?? 0).clamp(0, cardPalettes.length - 1);
      await MuslimNumbers.load();
      final t = widget.h == null ? null : await twinInOtherSahih(widget.h!);
      if (mounted) {
        setState(() {
          _twin = t;
          _ready = true;
        });
      }
    }();
  }

  Future<String?> _savePng() async {
    final b = _key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (b == null) return null;
    final img = await b.toImage(pixelRatio: 1080 / b.size.width);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) return null;
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/dawah_card.png');
    await f.writeAsBytes(data.buffer.asUint8List(), flush: true);
    final h = widget.h;
    final name = h == null ? '${widget.own ? 'بطاقتي' : widget.ayah ? 'بطاقة-آية' : 'بطاقة-حديث'}-${DateTime.now().millisecondsSinceEpoch}.png' : 'بطاقة-${h.book == 'bukhari' ? 'البخاري' : 'مسلم'}-${displayNumber(h.book, h.number)}.png';
    return NativeBridge.imageSave(f.path, name);
  }

  Future<void> _act(bool share) async {
    if (_busy) return;
    setState(() => _busy = true);
    final m = ScaffoldMessenger.of(context);
    try {
      final u = await _savePng();
      if (u == 'perm') {
        m.showSnackBar(const SnackBar(content: Text('اسمح بحفظ الصور ثم اضغط مرة أخرى')));
      } else if (u == null) {
        m.showSnackBar(const SnackBar(content: Text('تعذّر حفظ البطاقة')));
      } else if (share) {
        await NativeBridge.imageShare(u);
      } else {
        m.showSnackBar(const SnackBar(content: Text('حُفظت البطاقة في معرض الصور')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.h;
    final own = widget.own;
    final pw = own ? (_ownText.text.trim().isEmpty ? '…' : _ownText.text.trim()) : widget.words ?? (prophetWords(h!.matn) ?? h.matn);
    final src = own ? _ownSrc.text.trim() : widget.source ?? sourceLine(h!, _twin);
    return AppPage(title: 'بطاقة دعوية', icon: Icons.style_rounded, children: [
      if (!_ready)
        const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
      else
        RepaintBoundary(
          key: _key,
          child: DawahCard(
            words: pw,
            source: src,
            header: own ? '' : widget.ayah ? cardAyahHeader : cardHadithHeader,
            ayah: widget.ayah,
            font: cardFonts[_font].$1,
            frame: _frame,
            palette: _palette,
          ),
        ),
      const SizedBox(height: 10),
      Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        _toolBtn(0, Icons.text_fields_rounded, 'الخط'),
        _toolBtn(1, Icons.palette_rounded, 'الألوان'),
        _toolBtn(2, Icons.crop_square_rounded, 'البرواز'),
        if (own) _toolBtn(3, Icons.edit_rounded, 'النص'),
      ]),
      if (_tool >= 0)
        Card(
          margin: const EdgeInsets.only(top: 6),
          child: Padding(padding: const EdgeInsets.all(8), child: _panel()),
        ),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(
          child: FilledButton.icon(
            onPressed: _ready && !_busy ? () => _act(true) : null,
            icon: const Icon(Icons.share_rounded),
            label: const Text('مشاركة البطاقة'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _ready && !_busy ? () => _act(false) : null,
            icon: const Icon(Icons.download_rounded),
            label: const Text('حفظ في الهاتف'),
          ),
        ),
      ]),
      const SizedBox(height: 8),
      Text(own ? 'بطاقتك بنصّك أنت.' : widget.ayah ? 'النص من المصحف الشريف كما هو.' : 'النص منقول من ${h?.bookAr ?? src} كما هو.', textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).hintColor)),
    ]);
  }
}

/// البطاقة نفسها (مربعة، بيضاء دائماً حتى في الوضع الداكن).
class DawahCard extends StatelessWidget {
  final String words, source, header, font;
  final bool ayah;
  final int frame, palette;
  const DawahCard({
    super.key,
    required this.words,
    required this.source,
    this.header = cardHadithHeader,
    this.ayah = false,
    this.font = cardFontFamily,
    this.frame = 0,
    this.palette = 0,
  });

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth, u = w / 360; // كل المقاسات نسبة إلى بطاقة عرضها ٣٦٠
        final text = TextStyle(fontFamily: font, height: 1.45, color: const Color(cardBlack));
        // الحديث والآية بالألوان التي اختارها المستخدم (أمر المالك ٢٢ ديسمبر: «وتلون الحديث او الاية»)
        final pieces = [for (final p in colorize(words)) (text: p.text, color: paletteColor(p.color, palette))];
        final pad = frameInset(frame) * u;
        final img0 = cardFrameAsset(frame);
        final ins = img0 == null ? null : cardImageInsets(frame);
        final boxW = ins == null ? w - 2 * pad : w - (ins.$1 + ins.$3) * u;
        final boxH = ins == null ? w - 2 * pad - 122 * u : w - (ins.$2 + ins.$4) * u - 112 * u;
        final size = _fit(pieces, text, boxW, boxH, 40 * u, 13 * u);
        final img = cardFrameAsset(frame);
        return CustomPaint(
          foregroundPainter: img == null ? IslamicFramePainter(frame) : null,
          child: Container(
          // براويز المالك صورٌ تملأ البطاقة، والنص داخلها
          decoration: BoxDecoration(
            color: frameBackground(frame),
            image: img == null ? null : DecorationImage(image: AssetImage(img), fit: BoxFit.fill),
          ),
          padding: img == null
              ? EdgeInsets.fromLTRB(pad, pad, pad, frame == 0 ? 8 * u : pad - 6 * u)
              : EdgeInsets.fromLTRB(ins!.$1 * u, ins.$2 * u, ins.$3 * u, ins.$4 * u),
          child: Column(children: [
            if (header.isNotEmpty)
            Container(
              width: boxW * (img == null ? .92 : .8),
              padding: EdgeInsets.symmetric(vertical: 4 * u),
              color: const Color(0xFFD7E4C4),
              alignment: Alignment.center,
              child: Text(header, style: text.copyWith(fontSize: 19 * u, height: 1.3)),
            ),
            Expanded(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(
                    width: boxW,
                    child: RichText(
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  text: TextSpan(style: text.copyWith(fontSize: size), children: [
                    for (final p in pieces) TextSpan(text: p.text, style: TextStyle(color: Color(p.color))),
                  ]),
                ),
                  ),
                ),
              ),
            ),
            if (source.isNotEmpty)
            Container(
              padding: EdgeInsets.only(bottom: 2 * u),
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(width: 1.5))),
              child: Row(mainAxisSize: MainAxisSize.min, textDirection: TextDirection.rtl, children: [
                Icon(header.isEmpty ? Icons.edit_rounded : Icons.menu_book_rounded, size: 18 * u, color: const Color(cardGreen)),
                SizedBox(width: 6 * u),
                Text(source, style: text.copyWith(fontSize: 17 * u, height: 1.2)),
              ]),
            ),
            SizedBox(height: 4 * u),
            Align(
              alignment: Alignment.centerLeft,
              child: Text('تطبيق الشريعة في حياتك', style: TextStyle(fontSize: 8 * u, color: const Color(0xFF888888))),
            ),
          ]),
          ),
        );
      }),
    );
  }

  /// أكبر خط يتّسع به النص داخل المربع.
  static double _fit(List<CardPiece> pieces, TextStyle base, double maxW, double maxH, double hi, double lo) {
    var size = hi;
    while (size > lo) {
      final tp = TextPainter(
        textAlign: TextAlign.center,
        textDirection: TextDirection.rtl,
        text: TextSpan(style: base.copyWith(fontSize: size), children: [for (final p in pieces) TextSpan(text: p.text)]),
      )..layout(maxWidth: maxW);
      if (tp.height <= maxH) return size;
      size -= 1;
    }
    return lo;
  }
}


/// شريط اختيارات أفقي بسهمين يميناً ويساراً (أمر المالك ٢٦ ديسمبر ١١:٠٥ ص بصورة محرر البطاقة:
/// «اريد ان تضع سهم الى اليمين وسهم الى اليسار لكي يعلم المستخدم بأن فيه خطوط او الوان او براويز غير ظاهر فيسحبها لتظهر امامه»).
/// السهم يبهت إذا لم يبقَ شيء في جهته، ولمسه يحرّك الشريط، والسحب بالإصبع يعمل كما هو.
class ArrowStrip extends StatefulWidget {
  final double height;
  final List<Widget> items;
  const ArrowStrip({super.key, required this.height, required this.items});
  @override
  State<ArrowStrip> createState() => _ArrowStripState();
}

class _ArrowStripState extends State<ArrowStrip> {
  final _sc = ScrollController();
  bool _start = false, _end = false; // هل بقي شيء مخفي في البداية / النهاية

  void _check() {
    if (!_sc.hasClients || !mounted) return;
    final p = _sc.position;
    final s = p.pixels > p.minScrollExtent + 2, e = p.pixels < p.maxScrollExtent - 2;
    if (s != _start || e != _end) setState(() {
      _start = s;
      _end = e;
    });
  }

  @override
  void initState() {
    super.initState();
    _sc.addListener(_check);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void dispose() {
    _sc.dispose();
    super.dispose();
  }

  void _go(bool forward) {
    if (!_sc.hasClients) return;
    final p = _sc.position;
    final d = p.viewportDimension * .7;
    _sc.animateTo((p.pixels + (forward ? d : -d)).clamp(p.minScrollExtent, p.maxScrollExtent),
        duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
  }

  Widget _arrow(IconData icon, bool on, bool forward, String label) => Semantics(
        button: true,
        label: label,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: on ? () => _go(forward) : null,
          child: AnimatedOpacity(
            opacity: on ? 1 : .25,
            duration: const Duration(milliseconds: 200),
            child: Container(
              width: 30,
              height: 30,
              decoration: const BoxDecoration(color: Color(0xFF14721C), shape: BoxShape.circle),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    // الواجهة من اليمين لليسار: بداية الشريط في اليمين، فالسهم الأيمن يرجع والأيسر يتقدّم
    return SizedBox(
      height: widget.height,
      child: Row(children: [
        // في الواجهة العربية يقلب فلاتر هذه الأيقونات تلقائياً، فـchevron_left يظهر متجهاً لليمين
        _arrow(Icons.chevron_left_rounded, _start, false, 'السابق'),
        const SizedBox(width: 4),
        Expanded(
          child: NotificationListener<ScrollMetricsNotification>(
            onNotification: (_) {
              _check();
              return false;
            },
            child: ListView.separated(
              controller: _sc,
              scrollDirection: Axis.horizontal,
              itemCount: widget.items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (_, i) => Center(child: widget.items[i]),
            ),
          ),
        ),
        const SizedBox(width: 4),
        _arrow(Icons.chevron_right_rounded, _end, true, 'التالي'),
      ]),
    );
  }
}
