// قسم «بطاقات دعوية» (أمر المالك ٢٠ ديسمبر ٢٠٢٦، ونموذجه بطاقاته الأربع):
// خلفية بيضاء، شريط «قال رسول الله ﷺ :»، الحديث بخط عريض كبير بالأسود والأحمر والأخضر، وفي الأسفل الكتاب ورقم الحديث.
// الأحاديث من صحيحي البخاري ومسلم في التطبيق، بنصها كما هو.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import '../data/six_books.dart';
import '../logic/dawah_card.dart';
import '../logic/native.dart';
import '../util/arabic.dart';
import '../widgets.dart';

/// أمثلة البداية: الأحاديث الأربعة في بطاقات المالك (مسلم ٢٧٣١، مسلم ٢٦٩٨، البخاري ٥٠٠٩، مسلم ١١٥٣).
const dawahExamples = [('muslim', '6926'), ('muslim', '6852'), ('bukhari', '5009'), ('muslim', '2713')];

class DawahCardsScreen extends StatefulWidget {
  const DawahCardsScreen({super.key});
  @override
  State<DawahCardsScreen> createState() => _DawahCardsScreenState();
}

class _DawahCardsScreenState extends State<DawahCardsScreen> {
  final _q = TextEditingController();
  List<SixHadith> _items = [];
  bool _busy = true;
  String? _err;

  @override
  void initState() {
    super.initState();
    _examples();
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  Future<void> _examples() async {
    await MuslimNumbers.load();
    final all = await LocalSixBooks.all();
    if (!mounted) return;
    if (all == null) {
      setState(() {
        _busy = false;
        _err = 'نزّل «الكتب الستة» من «التحميل دون إنترنت» أولاً.';
      });
      return;
    }
    final out = <SixHadith>[];
    for (final (b, n) in dawahExamples) {
      for (final x in all) {
        if (x.$1 == b && x.$2 == n) {
          out.add(SixHadith(x.$1, b == 'bukhari' ? 'صحيح البخاري' : 'صحيح مسلم', x.$2, x.$3, x.$4));
          break;
        }
      }
    }
    setState(() {
      _items = out;
      _busy = false;
    });
  }

  Future<void> _search() async {
    final q = _q.text.trim();
    if (q.isEmpty) return _examples();
    setState(() => _busy = true);
    try {
      final r = [
        ...await LocalSixBooks.search(q, book: 'bukhari', limit: 25),
        ...await LocalSixBooks.search(q, book: 'muslim', limit: 25),
      ].where((h) => prophetWords(h.matn) != null).toList();
      if (!mounted) return;
      setState(() {
        _items = r;
        _busy = false;
        _err = r.isEmpty ? 'لم أجد حديثاً بهذه الكلمات في صحيحي البخاري ومسلم.' : null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _err = 'نزّل «الكتب الستة» من «التحميل دون إنترنت» أولاً.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(title: 'بطاقات دعوية', subtitle: 'حديث في بطاقة تشاركها', icon: Icons.style_rounded, children: [
      TextField(
        controller: _q,
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => _search(),
        decoration: InputDecoration(
          hintText: 'اكتب كلمات من الحديث (البخاري ومسلم)',
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: IconButton(icon: const Icon(Icons.arrow_back_rounded), tooltip: 'بحث', onPressed: _search),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      const SizedBox(height: 10),
      if (_busy) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
      if (!_busy && _err != null) Padding(padding: const EdgeInsets.all(16), child: Text(_err!, textAlign: TextAlign.center)),
      if (!_busy)
        for (final h in _items)
          Card(
            margin: const EdgeInsets.symmetric(vertical: 5),
            child: ListTile(
              title: Text(prophetWords(h.matn) ?? h.matn, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(height: 1.6)),
              subtitle: Text('${h.bookAr} ${digits(displayNumber(h.book, h.number), true)}'),
              trailing: const Icon(Icons.style_rounded),
              onTap: () => go(context, DawahCardScreen(h: h)),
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
  const DawahCardScreen({super.key, this.h, this.words, this.source});
  @override
  State<DawahCardScreen> createState() => _DawahCardScreenState();
}

class _DawahCardScreenState extends State<DawahCardScreen> {
  final _key = GlobalKey();
  SixHadith? _twin;
  bool _ready = false, _busy = false;

  @override
  void initState() {
    super.initState();
    () async {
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
    final name = h == null ? 'بطاقة-حديث-${DateTime.now().millisecondsSinceEpoch}.png' : 'بطاقة-${h.book == 'bukhari' ? 'البخاري' : 'مسلم'}-${displayNumber(h.book, h.number)}.png';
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
    final pw = widget.words ?? (prophetWords(h!.matn) ?? h.matn);
    final src = widget.source ?? sourceLine(h!, _twin);
    return AppPage(title: 'بطاقة دعوية', icon: Icons.style_rounded, children: [
      if (!_ready)
        const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
      else
        RepaintBoundary(key: _key, child: DawahCard(words: pw, source: src)),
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
      Text('النص منقول من ${h?.bookAr ?? src} كما هو.', textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).hintColor)),
    ]);
  }
}

/// البطاقة نفسها (مربعة، بيضاء دائماً حتى في الوضع الداكن).
class DawahCard extends StatelessWidget {
  final String words, source;
  const DawahCard({super.key, required this.words, required this.source});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth, u = w / 360; // كل المقاسات نسبة إلى بطاقة عرضها ٣٦٠
        final text = TextStyle(fontFamily: cardFontFamily, height: 1.45, color: const Color(cardBlack));
        final pieces = colorize(words);
        final boxW = w - 28 * u, boxH = w - 150 * u;
        final size = _fit(pieces, text, boxW, boxH, 40 * u, 13 * u);
        return Container(
          color: Colors.white,
          padding: EdgeInsets.fromLTRB(14 * u, 14 * u, 14 * u, 8 * u),
          child: Column(children: [
            Container(
              width: w * .84,
              padding: EdgeInsets.symmetric(vertical: 4 * u),
              color: const Color(0xFFD7E4C4),
              alignment: Alignment.center,
              child: Text('قال رسول الله ﷺ :', style: text.copyWith(fontSize: 19 * u, height: 1.3)),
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
            Container(
              padding: EdgeInsets.only(bottom: 2 * u),
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(width: 1.5))),
              child: Row(mainAxisSize: MainAxisSize.min, textDirection: TextDirection.rtl, children: [
                Icon(Icons.menu_book_rounded, size: 18 * u, color: const Color(cardGreen)),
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
