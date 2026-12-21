// «البحث عن حديث» — أوامر الشيخ وحيد عبد السلام بالي (أرسلها للمالك على الواتساب، ٢٠ ديسمبر ٢٠٢٦)، تُنفَّذ بنصها:
// ١- البحث بالترتيب: البخاري، مسلم، أبو داود، النسائي، ابن ماجه، مسند أحمد، الدارمي.
// ٢- في البخاري أو مسلم: «رواه البخاري» أو «رواه مسلم»، وفيهما: «رواه البخاري ومسلم».
// ٣- في غيرهما: «رواه أبو داود» مثلاً، ثم التصحيح أو التضعيف من الدرر السنية.
// ٤- على الشاشة أثناء البحث: «جاري البحث في …».
// ٥- في آخر الحديث بخط كبير أسود: «هل تريد شرح الحديث علميا ام شرحا إيمانيا»: علمياً من الدرر، وإيمانياً من موسوعة البخاري.
// ٦- إن لم يكن في البخاري: شرح على طريقة الشرح الإيماني مع رسائل «جاري الشرح… تم وضع…».
import 'package:flutter/material.dart';
import '../data/bukhari_sharh.dart';
import '../data/six_books.dart';
import '../logic/dawah_card.dart';
import '../logic/dorar.dart';
import '../logic/smart_server.dart';
import '../util/arabic.dart';
import '../widgets.dart';
import 'smart_search.dart' show SmartSearchScreen;
import 'bukhari_sharh.dart' show openBukhariUnit;

enum _St { wait, now, found, none, skip, err }

/// الحديث الذي وُجد: من كتب التطبيق أو من الدرر (أحمد والدارمي).
class FoundHadith {
  final String bookKey, rawahu, text, number;
  const FoundHadith(this.bookKey, this.rawahu, this.text, this.number);
}

/// نص «رواه …» (الأمر ٢ و٣).
String rawahuLine(List<FoundHadith> f) {
  String n(FoundHadith x) => x.number.isEmpty ? '' : ' (${digits(displayNumber(x.bookKey, x.number), true)})';
  if (f.length >= 2) return 'رواه البخاري${n(f[0])} ومسلم${n(f[1])}';
  return 'رواه ${f.first.rawahu}${n(f.first)}';
}

/// أقسام الشرح الإيماني الستة ورسائلها (الأمر ٦ بنصه).
const imaniSteps = [
  ('heart', 'تم وضع رسالة الحديث إلى القلب'),
  ('words', 'تم وضع معاني الكلمات ودلالاتها الإيمانية'),
  ('meaning', 'تم وضع المعنى الإجمالي بأسلوب أدبي'),
  ('rulings', 'تم وضع الأحكام المستنبطة من الحديث'),
  ('apply', 'تم وضع كيفية تطبيق الحديث في حياتك العملية'),
  ('sermon', 'تم وضع الموعظة التي تعينك على العمل بالحديث بحب'),
];

class HadithFinderScreen extends StatefulWidget {
  final String initial;
  /// جاء من «البحث الذكي» الموحّد (اقتراح الشيخ وحيد ٢١ ديسمبر)
  final bool fromSmart;
  const HadithFinderScreen({super.key, this.initial = '', this.fromSmart = false});
  @override
  State<HadithFinderScreen> createState() => _HadithFinderScreenState();
}

class _HadithFinderScreenState extends State<HadithFinderScreen> {
  late final _q = TextEditingController(text: widget.initial);
  final _st = <String, _St>{};
  List<FoundHadith> _found = [];
  List<DorarHit>? _dorar;
  List<DorarHit> _grades = [];
  bool _busy = false, _done = false, _grading = false, _gradeErr = false;
  String? _msg;
  // الشرح
  String? _sharhKind, _sharhText, _sharhNote, _sharhLink;
  bool _sharhBusy = false;
  final _imaniDone = <String>{};
  Map<String, dynamic>? _imani;

  @override
  void initState() {
    super.initState();
    // إذا جاء من البحث العام بنص الحديث: يبدأ البحث وحده
    if (widget.initial.trim().isNotEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => _search());
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  void _set(String k, _St s) {
    if (mounted) setState(() => _st[k] = s);
  }

  Future<List<DorarHit>> _dorarHits() async => _dorar ??= await Dorar.search(_q.text.trim());

  Future<void> _search() async {
    final q = _q.text.trim();
    if (q.isEmpty || _busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _done = false;
      _found = [];
      _grades = [];
      _dorar = null;
      _msg = null;
      _grading = false;
      _gradeErr = false;
      _sharhKind = _sharhText = _sharhNote = _sharhLink = null;
      _imani = null;
      _imaniDone.clear();
      for (final b in finderOrder) {
        _st[b.$1] = _St.wait;
      }
    });
    await MuslimNumbers.load();
    final local = await LocalSixBooks.all();
    final found = <FoundHadith>[];
    try {
      for (final b in finderOrder) {
        final key = b.$1;
        // الأمر ١: يُترك ما بعد الكتاب الذي وُجد فيه (والبخاري ومسلم يُبحث فيهما معاً للأمر ٢)
        if (found.isNotEmpty && !(key == 'muslim' && found.first.bookKey == 'bukhari')) {
          _set(key, _St.skip);
          continue;
        }
        _set(key, _St.now);
        await Future<void>.delayed(const Duration(milliseconds: 350)); // ليُقرأ السطر على الشاشة
        FoundHadith? f;
        if (key == 'ahmad' || key == 'darimi') {
          try {
            final hits = await _dorarHits();
            final h = hits.where((h) => b.$4.any((k) => h.source.contains(k) || h.takhrij.contains(k))).firstOrNull;
            if (h != null) {
              final m = RegExp('${key == 'ahmad' ? 'أحمد' : 'الدارمي'}[^(]{0,30}\\((\\d+)\\)').firstMatch(h.takhrij);
              f = FoundHadith(key, b.$3, h.text, m?.group(1) ?? '');
            }
          } catch (_) {
            _set(key, _St.err);
            continue;
          }
        } else if (local != null) {
          final r = await LocalSixBooks.search(q, book: key, limit: 1);
          if (r.isNotEmpty) f = FoundHadith(key, b.$3, r.first.matn, r.first.number);
        } else {
          _set(key, _St.err);
          continue;
        }
        if (f != null) found.add(f);
        _set(key, f != null ? _St.found : _St.none);
      }
      // في مسلم وحده بلفظ آخر في البخاري: «رواه البخاري ومسلم» (الأمر ٢)
      if (found.length == 1 && found.first.bookKey == 'muslim') {
        final t = await twinInOtherSahih(SixHadith('muslim', 'صحيح مسلم', found.first.number, found.first.text, const []));
        if (t != null) {
          found.insert(0, FoundHadith('bukhari', 'البخاري', t.matn, t.number));
          _set('bukhari', _St.found);
        }
      } else if (found.length == 1 && found.first.bookKey == 'bukhari') {
        final t = await twinInOtherSahih(SixHadith('bukhari', 'صحيح البخاري', found.first.number, found.first.text, const []));
        if (t != null) {
          found.add(FoundHadith('muslim', 'مسلم', t.matn, t.number));
          _set('muslim', _St.found);
        }
      }
      // الأمر ٣: التصحيح أو التضعيف من الدرر لغير الصحيحين
      var grades = <DorarHit>[];
      if (found.isNotEmpty && found.first.bookKey != 'bukhari' && found.first.bookKey != 'muslim') {
        if (mounted) setState(() => _grading = true);
        try {
          final keys = finderOrder.firstWhere((b) => b.$1 == found.first.bookKey).$4;
          grades = gradesFor(await _dorarHits(), keys);
        } catch (_) {
          _gradeErr = true;
        }
      }
      if (!mounted) return;
      setState(() {
        _found = found;
        _grades = grades;
        _grading = false;
        _done = true;
        _msg = found.isEmpty
            ? (local == null ? 'نزّل «الكتب الستة» من «التحميل دون إنترنت» ثم ابحث مرة أخرى.' : 'لم أجد هذا الحديث في الكتب السبعة. جرّب كلمات أخرى من الحديث.')
            : null;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// «علمياً»: شرح الحديث من الدرر السنية كما هو.
  Future<void> _scientific() async {
    setState(() {
      _sharhKind = 'sci';
      _sharhBusy = true;
      _sharhText = _sharhNote = _sharhLink = null;
    });
    try {
      final hits = await _dorarHits();
      final f = _found.first;
      final keys = finderOrder.firstWhere((b) => b.$1 == f.bookKey).$4;
      final same = hits.where((h) => h.sharhId != null && keys.any(h.source.contains) && !h.similarSharh).firstOrNull;
      final any = same ?? hits.where((h) => h.sharhId != null).firstOrNull;
      if (any == null) {
        _sharhNote = 'لم أجد شرحاً لهذا الحديث في الدرر السنية.';
      } else {
        _sharhText = await Dorar.sharh(any.sharhId!);
        _sharhLink = Dorar.sharhUrl(any.sharhId!);
        _sharhNote = (same == null || any.similarSharh)
            ? 'شرح حديث مشابه من الدرر السنية (الموسوعة الحديثية): ${any.source}'
            : 'الشرح من الدرر السنية (الموسوعة الحديثية)';
        if (_sharhText == null) _sharhNote = 'تعذّر قراءة الشرح من الدرر السنية الآن.';
      }
    } catch (_) {
      _sharhNote = 'تعذّر الاتصال بالدرر السنية. تأكد من الإنترنت ثم حاول مرة أخرى.';
    }
    if (mounted) setState(() => _sharhBusy = false);
  }

  /// «إيمانياً»: من موسوعة الشيخ وحيد إن كان في البخاري، وإلا شرح على طريقتها (الأمر ٦).
  Future<void> _imaniSharh() async {
    final b = _found.where((f) => f.bookKey == 'bukhari').firstOrNull;
    if (b != null) {
      final at = await BukhariSharh.locate(int.tryParse(b.number) ?? -1);
      if (at != null && mounted) {
        await openBukhariUnit(context, at.$1, at.$2);
        return;
      }
    }
    setState(() {
      _sharhKind = 'imani';
      _sharhBusy = true;
      _imani = null;
      _imaniDone.clear();
      _sharhNote = null;
    });
    final f = _found.first;
    final r = await SmartServer.sharhImani(f.text, rawahuLine(_found));
    if (!mounted) return;
    if (r == null) {
      setState(() {
        _sharhBusy = false;
        _sharhNote = 'الشرح الإيماني لحديث ليس في صحيح البخاري يُكتب على خادم اللابتوب، وهو غير متاح الآن.';
      });
      return;
    }
    // تُعلَّم الرسائل الستة بترتيبها لما وصل من الأقسام فعلاً
    for (final (k, _) in imaniSteps) {
      if ('${r[k] ?? ''}'.trim().isEmpty) continue;
      await Future<void>.delayed(const Duration(milliseconds: 450));
      if (!mounted) return;
      setState(() => _imaniDone.add(k));
    }
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    setState(() {
      _imani = r;
      _sharhBusy = false;
      _sharhNote = 'شرح مكتوب على طريقة موسوعة الشرح الإيماني — يحتاج مراجعة الشيخ وحيد قبل اعتماده.';
    });
  }

  Widget _stepLine(BuildContext context, (String, String, String, List<String>) b) {
    final st = _st[b.$1] ?? _St.wait;
    final name = b.$2;
    final (text, color, icon) = switch (st) {
      _St.now => ('جارٍ البحث في $name...', const Color(0xFF8A6D1D), Icons.hourglass_top_rounded),
      _St.found => ('انتهى البحث في $name: وُجد', const Color(0xFF1B5E20), Icons.check_circle_rounded),
      _St.none => ('انتهى البحث في $name: لم يوجد', Theme.of(context).hintColor, Icons.remove_circle_outline_rounded),
      _St.skip => ('$name — لا حاجة للبحث', Theme.of(context).hintColor, Icons.more_horiz_rounded),
      _St.err => ('تعذّر البحث في $name', Colors.red.shade700, Icons.error_outline_rounded),
      _St.wait => (name, Theme.of(context).hintColor, Icons.circle_outlined),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: TextStyle(color: color, fontWeight: st == _St.now || st == _St.found ? FontWeight.w800 : FontWeight.w500))),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = dark ? Colors.white : Colors.black;
    return AppPage(title: 'البحث عن حديث', subtitle: 'بترتيب الشيخ وحيد: البخاري ثم مسلم ثم السنن', icon: Icons.manage_search_rounded, children: [
      TextField(
        controller: _q,
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => _search(),
        minLines: 1,
        maxLines: 3,
        decoration: InputDecoration(
          hintText: 'اكتب الحديث أو جزءاً منه',
          prefixIcon: const Icon(Icons.search_rounded),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      const SizedBox(height: 8),
      FilledButton.icon(onPressed: _busy ? null : _search, icon: const Icon(Icons.search_rounded), label: const Text('ابحث عن الحديث')),
      if (widget.fromSmart) ...[
        const SizedBox(height: 6),
        Wrap(children: [Chip(avatar: const Icon(Icons.format_quote_rounded, size: 16, color: Color(0xFF1B5E20)), label: const Text('فهمتُ أنك تطلب حديثاً'))]),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => go(context, SmartSearchScreen(initial: _q.text.trim(), asQuestion: true)),
            icon: const Icon(Icons.psychology_alt_rounded, size: 18),
            label: const Text('لم أقصد حديثاً؟ اسأل عنه سؤالاً'),
          ),
        ),
      ],
      if (_st.isNotEmpty) ...[
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              for (final b in finderOrder) _stepLine(context, b),
              if (_grading)
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text('جارٍ التحقق من درجة الحديث...', style: TextStyle(color: Color(0xFF8A6D1D), fontWeight: FontWeight.w800)),
                ),
            ]),
          ),
        ),
      ],
      if (_msg != null) Padding(padding: const EdgeInsets.all(16), child: Text(_msg!, textAlign: TextAlign.center)),
      if (_done && _found.isNotEmpty) ...[
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SelectableText(_found.first.text.replaceAll('\u200f', ''), style: const TextStyle(fontSize: 19, height: 1.9)),
              const SizedBox(height: 10),
              Semantics(
                container: true,
                child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: const Color(0x221B5E20), borderRadius: BorderRadius.circular(10)),
                child: Text(rawahuLine(_found), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF1B5E20))),
              ),
              ),
              if (_found.first.bookKey != 'bukhari' && _found.first.bookKey != 'muslim') ...[
                const SizedBox(height: 8),
                Text('الحكم على الحديث (من الدرر السنية):', style: TextStyle(fontWeight: FontWeight.w800, color: ink)),
                if (_grades.isEmpty) Text(_gradeErr ? 'تعذّر الوصول إلى الدرر السنية للتحقق من درجته الآن.' : 'لم أجد حكماً عليه في الدرر السنية.', style: TextStyle(color: Theme.of(context).hintColor)),
                for (final g in _grades) Padding(padding: const EdgeInsets.only(top: 4), child: Text('• ${g.gradeLine}')),
              ],
            ]),
          ),
        ),
        const SizedBox(height: 14),
        // الأمر ٥: بخط كبير أسود
        Text('كيف تريد شرح الحديث؟',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: ink, height: 1.5)),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1565C0), padding: const EdgeInsets.symmetric(vertical: 14)),
              onPressed: _sharhBusy ? null : _scientific,
              child: const Text('١. شرح علمي', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1B5E20), padding: const EdgeInsets.symmetric(vertical: 14)),
              onPressed: _sharhBusy ? null : _imaniSharh,
              child: const Text('٢. شرح إيماني', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        if (_sharhKind == 'imani' && (_sharhBusy || _imani != null)) ...[
          const Text('جارٍ إعداد الشرح...', style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF8A6D1D))),
          for (final (k, line) in imaniSteps)
            if (_imaniDone.contains(k)) Text('✓ ${line.replaceFirst('تم وضع ', 'تم الانتهاء من ')}', style: const TextStyle(color: Color(0xFF1B5E20))),
          if (_imani != null) const Text('انتهى الشرح، وهو في الطريق إليك...', style: TextStyle(fontWeight: FontWeight.w800)),
        ],
        if (_sharhBusy && _sharhKind == 'sci') const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
        if (_sharhNote != null) Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(_sharhNote!, style: TextStyle(color: Theme.of(context).hintColor))),
        if (_sharhText != null) Card(child: Padding(padding: const EdgeInsets.all(14), child: SelectableText(_sharhText!, style: const TextStyle(fontSize: 17, height: 1.9)))),
        if (_sharhLink != null) Text(_sharhLink!, textDirection: TextDirection.ltr, style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
        if (_imani != null)
          for (final (k, line) in imaniSteps)
            if ('${_imani![k] ?? ''}'.trim().isNotEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(line.replaceFirst('تم وضع ', ''), style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF1B5E20))),
                    const SizedBox(height: 6),
                    SelectableText('${_imani![k]}', style: const TextStyle(fontSize: 17, height: 1.9)),
                  ]),
                ),
              ),
      ],
    ]);
  }
}
