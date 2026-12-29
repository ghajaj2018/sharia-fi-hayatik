import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config.dart';
import '../data/manar.dart';
import '../data/models.dart';
import '../logic/smart_search.dart';
import '../logic/smart_server.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../widgets.dart';
import 'books.dart';
import 'bukhari_sharh.dart';
import 'turath_search.dart';
import 'hadith_finder.dart';
import '../data/six_books.dart' show LocalSixBooks;
import 'extra_texts.dart' show ExtraSurahScreen;
import '../logic/tafsir_search.dart' show TafsirSearch, TafsirHit;
import '../logic/extra_texts.dart' show ExtraSource;
import '../logic/turath.dart';
import '../data/bukhari_sharh.dart';
import 'learn.dart';
import 'quran.dart';
import 'sunnah.dart';

/// «البحث الذكي»: اكتب مشكلتك أو سؤالك، وابحث عن هدايات القرآن والسنة.
class SmartSearchScreen extends StatefulWidget {
  final String? initial;
  /// من رابط «لم أقصد حديثاً؟ اسأل عنه سؤالاً»: لا يُحوَّل إلى البحث عن حديث
  final bool asQuestion;
  const SmartSearchScreen({super.key, this.initial, this.asQuestion = false});
  @override
  State<SmartSearchScreen> createState() => _SmartSearchScreenState();
}

class _SmartSearchScreenState extends State<SmartSearchScreen> {
  static const _examples = ['أشعر بضعف إيماني، وأريد أن أقوي إيماني', 'أنا مهموم، وأشعر بضيق شديد، فما علاج الهم؟', 'أريد طريقة صحيحة لتربية أولادي تربية إسلامية', 'أنا سريع الغضب ولا أستطيع التحكم في نفسي', 'ما هي مفطرات الصيام؟', 'ما معنى لا إله إلا الله؟', 'ما حكم الوشم؟', 'إنما الأعمال بالنيات'];
  final _c = TextEditingController();
  bool _busy = false;
  String _asked = '';
  SmartResult? _r;
  List<Hadith> _curated = const [];
  List<(String, int)> _adab = const [];
  List<Lesson> _lessons = const [];
  WaheedBook? _adabBook;
  // الجواب المُصاغ من الخادم (المرحلة الثالثة)
  bool _ansBusy = false;
  Map<String, dynamic>? _ans;
  int _seq = 0;

  /// اقتراح الشيخ وحيد (٢٢ ديسمبر): بعد كتابة السؤال يختار مجال البحث.
  /// null: لم يختر بعد، ٠: الكل، ١: القرآن وتفسيره، ٢: الحديث وشرحه، ٣: الأخلاق والآداب
  int? _scope;
  String? _pending;

  @override
  void initState() {
    super.initState();
    if ((widget.initial ?? '').isNotEmpty) {
      _c.text = widget.initial!;
      WidgetsBinding.instance.addPostFrameCallback((_) => _go());
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _go([String? text, int? scope]) async {
    if (text != null) _c.text = text;
    final q = _c.text.trim();
    if (q.length < 3 || _busy) return;
    FocusScope.of(context).unfocus();
    // اقتراح الشيخ وحيد (٢١ ديسمبر): بحث ذكي واحد — إن كان المكتوب نص حديث أو جزءاً منه، يُبحث عنه بأوامر الشيخ
    if (scope == null && !widget.asQuestion && await looksLikeHadith(q)) {
      if (!mounted) return;
      go(context, HadithFinderScreen(initial: q, fromSmart: true));
      return;
    }
    if (!mounted) return;
    // أمر الشيخ وحيد (٢٩ ديسمبر ٥:٣٣ ص): بحث ذكي واحد بلا خيارات (القرآن/السنة)، فيُبحث في الكل مباشرة
    // (كانت قبلُ ثلاثة حقول لاختيار المجال، باقتراحه ٢٢ ديسمبر)
    scope ??= 0;
    _scope = scope;
    _pending = null;
    final s = AppScope.of(context);
    setState(() => (_busy = true, _asked = q));
    final r = await SmartSearch.search(q);
    for (final su in {for (final u in r.units) u.$1}) {
      await Manar.load(su);
    }
    // أحاديث التطبيق المشروحة التي تخص السؤال
    final keys = [...r.words, for (final t in r.topics) ...t.terms];
    final curated = s.repo.hadiths.where((h) {
      final txt = smartNorm('${h.text} ${jsonEncode(h.commentary)}');
      // كلمةً لا حروفاً: «جار» لا تطابق «الجارية» (أمر الشيخ وحيد ٢١ ديسمبر)
      return keys.any((k) => k.length >= 3 && countWord(' $txt ', smartNorm(k)) > 0);
    }).toList();
    // أبواب «صحيح الآداب الإسلامية»: أبواب الموضوع، وما في عنوانه كلمة من السؤال
    final adab = <(String, int)>[];
    try {
      final idx = jsonDecode(await rootBundle.loadString('assets/books/index/27.json')) as Map<String, dynamic>;
      final chapters = [for (final x in idx['items'] as List) if (x['n'] != null) (x['n'] as int, '${x['t']}', x['p'] as int)];
      final want = {for (final t in r.topics) ...t.adab};
      for (final ch in chapters) {
        final title = smartNorm(ch.$2);
        if (want.contains(ch.$1) || r.words.any((w) => w.length >= 3 && countWord(' $title ', w) > 0)) adab.add((ch.$2, ch.$3));
      }
      final all = await WaheedBook.all();
      _adabBook = all.where((b) => b.id == '27').isEmpty ? null : all.firstWhere((b) => b.id == '27');
    } catch (_) {}
    var lessons = <Lesson>[];
    try {
      final want = {for (final t in r.topics) ...t.lessons};
      lessons = (await Lesson.all()).where((l) => want.contains(l.id)).toList();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _r = r;
      _curated = curated;
      _adab = adab;
      _lessons = lessons;
      _busy = false;
      _ans = null;
    });
    _askServer(q);
  }

  /// يطلب من الخادم جواباً مُصاغاً من نصوص المكتبة؛ وإن لم يكن متاحاً لا يظهر شيء.
  Future<void> _askServer(String q) async {
    final my = ++_seq;
    if (await SmartServer.url() == null || !mounted) return;
    setState(() => _ansBusy = true);
    final found = await SmartServer.search(q);
    Map<String, dynamic>? a;
    if (found != null) {
      final ids = [
        for (final x in (found['ayat'] as List? ?? const []).take(4)) '${(x as Map)['id']}',
        for (final x in (found['hadith'] as List? ?? const []).take(4)) '${(x as Map)['id']}',
      ];
      if (ids.isNotEmpty) a = await SmartServer.answer(q, ids);
      if (a != null) a['_found'] = found;
    }
    if (!mounted || my != _seq) return;
    setState(() => (_ansBusy = false, _ans = a));
  }

  Widget _answerCard(BuildContext context) {
    final hint = Theme.of(context).hintColor;
    if (_ansBusy) {
      return Card(
        color: const Color(0x140E5A32),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
            const SizedBox(width: 10),
            Expanded(child: Text('أصوغ لك جواباً من نصوص المكتبة…', style: TextStyle(color: hint))),
          ]),
        ),
      );
    }
    final a = _ans;
    if (a == null || '${a['answer'] ?? ''}'.isEmpty) return const SizedBox.shrink();
    final found = a['_found'] as Map<String, dynamic>? ?? const {};
    final byId = <String, Map>{for (final k in const ['ayat', 'hadith']) for (final x in (found[k] as List? ?? const [])) '${(x as Map)['id']}': x};
    final cited = [for (final c in (a['cited'] as List? ?? const [])) c as Map];
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: Color(Brand.goldLight), width: 1.5)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Row(children: [
            Icon(Icons.auto_awesome_rounded, color: SectionColors.heading, size: 20),
            SizedBox(width: 6),
            Expanded(child: Text('الجواب من مكتبة التطبيق', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: SectionColors.heading))),
          ]),
          const SizedBox(height: 6),
          SelectableText('${a['answer']}', style: const TextStyle(fontSize: 16, height: 1.9)),
          if (cited.isNotEmpty) ...[
            const Divider(height: 18),
            Text('المراجع:', style: TextStyle(color: hint, fontWeight: FontWeight.w700)),
            for (final c in cited)
              Builder(builder: (context) {
                final d = byId['${c['id']}'];
                final isAyah = '${c['id']}'.startsWith('ayah:');
                return InkWell(
                  onTap: isAyah && d != null ? () => go(context, AyahScreen(surah: d['surah'] as int, ayah: d['fromAyah'] as int)) : null,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Text('[${c['n']}] ${c['ref']}${d != null && d['grade'] != null ? ' — الدرجة: ${d['grade']}' : ''}',
                        style: TextStyle(fontSize: 13.5, color: isAyah ? const Color(Brand.green) : null, fontWeight: FontWeight.w600)),
                  ),
                );
              }),
          ],
          const SizedBox(height: 6),
          Text('صاغه الذكاء الاصطناعي من النصوص المذكورة وحدها؛ والنصوص بمراجعها تحته. وما يخصّ حالك يُسأل فيه أهل العلم.', style: TextStyle(color: hint, fontSize: 12)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final hint = Theme.of(context).hintColor;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final txt = TextStyle(fontSize: 16, height: 1.85, color: dark ? null : const Color(0xFF1D2A24));
    final r = _r;
    Widget head(String t, IconData i, {Color color = SectionColors.heading}) => Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 2),
          child: Row(children: [
            Icon(i, size: 18, color: color),
            const SizedBox(width: 6),
            Expanded(child: Text(t, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: color))),
          ]),
        );
    Widget points(List<String> l) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final x in l)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Padding(padding: EdgeInsets.only(top: 9), child: Icon(Icons.check_circle_rounded, size: 16, color: Color(Brand.green))),
                const SizedBox(width: 6),
                Expanded(child: Text(x, style: txt)),
              ]),
            ),
        ]);
    Widget section(String title, IconData icon) => Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 6),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(color: Color(0xFF0E5A32), shape: BoxShape.circle),
              child: Icon(icon, color: const Color(Brand.goldLight), size: 18),
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF0E5A32)))),
          ]),
        );

    // خطوات عملية: أول تطبيق من كل مقطع معروض، بمرجعه
    final steps = <(String, String)>[];
    if (r != null) {
      for (final u in r.units) {
        final t = Manar.forAyah(u.$1, u.$2);
        if (t != null && t.applications.isNotEmpty) {
          steps.add((t.applications.first, 'سورة ${s.repo.surah(u.$1).nameAr}: ${digits(u.$2, true)}${u.$3 > u.$2 ? '–${digits(u.$3, true)}' : ''}'));
        }
      }
    }
    // أحاديث الموضوع أولاً، ثم أقرب أحاديث الكتب الستة إلى السؤال، بلا تكرار
    final seenH = <String>{};
    final hadiths = <SmartHadith>[
      for (final h in [for (final t in r?.topics ?? const <SmartTopic>[]) ...t.hadith, ...?r?.hadith])
        if (seenH.add('${h.book}:${h.n}')) h
    ];
    final sc = _scope ?? 0;
    final showQ = sc == 0 || sc == 1, showH = sc == 0 || sc == 2, showA = sc == 0 || sc == 3, showSteps = sc != 2;
    final nothing = r != null &&
        !(showQ && r.units.isNotEmpty) &&
        !(showH && (hadiths.isNotEmpty || _curated.isNotEmpty)) &&
        !(showA && (_adab.isNotEmpty || _lessons.isNotEmpty)) &&
        !(showSteps && steps.isNotEmpty);
    Widget scopeBtn(int i, String t, IconData ic) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: Theme.of(context).cardColor,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Color(0xFFC9A84A), width: 2)),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _go(_pending, i),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  CircleAvatar(radius: 20, backgroundColor: const Color(0xFF0E5A32), child: Text(digits(i, true), style: const TextStyle(color: Colors.white, fontSize: 18))),
                  const SizedBox(width: 12),
                  Expanded(child: Text(t, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
                  Icon(ic, color: const Color(0xFF0E5A32)),
                ]),
              ),
            ),
          ),
        );

    return AppPage(title: 'البحث الذكي', subtitle: 'اكتب ما تريد: حديثاً أو جزءاً منه، أو سؤالاً، أو مشكلة', icon: Icons.psychology_alt_rounded, children: [
      TextField(
        controller: _c,
        minLines: 2,
        maxLines: 4,
        textInputAction: TextInputAction.search,
        decoration: const InputDecoration(
          hintText: 'اطلب ما تريد: حديثاً أو جزءاً منه، أو سؤالاً، أو مشكلة',
          helperText: 'لا تكتب اسمك أو معلومات شخصية',
          border: OutlineInputBorder(),
        ),
        onSubmitted: (_) => _go(),
      ),
      const SizedBox(height: 8),
      FilledButton.icon(
        onPressed: _busy ? null : () => _go(),
        icon: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.search_rounded),
        label: Text(_busy ? 'أبحث في مكتبة التطبيق…' : 'ابحث'),
      ),
      if (_pending != null && !_busy) ...[
        const SizedBox(height: 14),
        const Text('أين تريد البحث؟', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF0E5A32))),
        const SizedBox(height: 8),
        scopeBtn(1, smartScopes[1], Icons.menu_book_rounded),
        scopeBtn(2, smartScopes[2], Icons.auto_stories_rounded),
        scopeBtn(3, smartScopes[3], Icons.local_florist_rounded),
        Center(child: TextButton(onPressed: () => _go(_pending, 0), child: const Text('ابحث في الكل', style: TextStyle(fontSize: 16, decoration: TextDecoration.underline)))),
      ],
      if (r == null && _pending == null && !_busy) ...[
        const SizedBox(height: 12),
        Text('أمثلة:', style: TextStyle(color: hint, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        for (final e in _examples)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(alignment: AlignmentDirectional.centerStart, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
              onPressed: () => _go(e),
              icon: const Icon(Icons.lightbulb_outline_rounded, size: 18),
              label: Text(e, style: const TextStyle(fontSize: 14.5)),
            ),
          ),
        const SizedBox(height: 8),
        Text(
            'يفهم البحث الذكي موضوع سؤالك، ثم يجمع لك من مكتبة التطبيق وحدها: الآيات بتفسيرها والتطبيق العملي، والأحاديث بتخريجها ودرجتها، وأبواب «صحيح الآداب الإسلامية». ولا يختلق جواباً: إن لم يجد مادة موثوقة صرّح بذلك.',
            style: TextStyle(color: hint, fontSize: 13, height: 1.7)),
      ],
      if (r != null && _pending == null) ...[
        const SizedBox(height: 12),
        Wrap(spacing: 6, children: [
          Chip(avatar: const Icon(Icons.help_outline_rounded, size: 16, color: Color(Brand.green)), label: const Text('فهمتُ أنك تسأل')),
          ActionChip(
            avatar: const Icon(Icons.edit_rounded, size: 16, color: Color(Brand.green)),
            label: Text('المجال: ${smartScopes[sc]}'),
            onPressed: () => setState(() => _pending = _asked),
          ),
        ]),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => go(context, HadithFinderScreen(initial: _asked, fromSmart: true)),
            icon: const Icon(Icons.manage_search_rounded, size: 18),
            label: const Text('تبحث عن حديث بعينه؟ ابحث عنه حديثاً'),
          ),
        ),
        _answerCard(context),
        if (r.topics.isNotEmpty)
          Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Text('فهمتُ أن سؤالك عن:', style: TextStyle(color: hint, fontWeight: FontWeight.w700)),
            for (final t in r.topics) Chip(avatar: const Icon(Icons.label_important_rounded, size: 16, color: Color(Brand.green)), label: Text(t.title)),
          ])
        else if (!nothing)
          Text('لم أجد موضوعاً محدداً لسؤالك، فهذه أقرب النصوص إلى كلماته في مكتبة التطبيق:', style: TextStyle(color: hint, fontWeight: FontWeight.w700)),
        if (nothing)
          Card(
            color: const Color(0x14B3261E),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text('لم أجد في مكتبة التطبيق مادة موثوقة تجيب عن «$_asked»، ولا أختلق جواباً. جرّب أن تكتب سؤالك بكلمات أخرى، أو اسأل أهل العلم.',
                  style: const TextStyle(fontSize: 16, height: 1.8)),
            ),
          ),
        if (showQ && r.units.isNotEmpty) section('هدايات من القرآن الكريم', Icons.menu_book_rounded),
        for (final u in showQ ? r.units : const <(int, int, int)>[])
          Builder(builder: (context) {
            final t = Manar.forAyah(u.$1, u.$2);
            final ayat = [for (var a = u.$2; a <= u.$3; a++) s.repo.ayahText(u.$1, a) ?? ''].join(' ');
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text('سورة ${s.repo.surah(u.$1).nameAr} – ${u.$3 > u.$2 ? 'الآيات ${digits(u.$2, true)}–${digits(u.$3, true)}' : 'الآية ${digits(u.$2, true)}'}',
                      style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: Color(Brand.goldText))),
                  const SizedBox(height: 6),
                  Text(ayat, textDirection: TextDirection.rtl, textAlign: TextAlign.center, style: quranStyle(21, context)),
                  const Divider(height: 20),
                  if (t != null) ...[
                    head('خلاصة التفسير', Icons.menu_book_rounded),
                    Text(t.tafsir, style: txt),
                    if (t.message.isNotEmpty) ...[head('رسالة الآية إليك', Icons.favorite_rounded), Text(t.message, style: txt)],
                    if (t.applications.isNotEmpty) ...[head('التطبيق العملي', Icons.directions_run_rounded), points(t.applications)],
                    const SizedBox(height: 4),
                    Text('المصدر: ${Manar.source}', style: TextStyle(color: hint, fontSize: 12)),
                  ],
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton.icon(
                      onPressed: () => go(context, AyahScreen(surah: u.$1, ayah: u.$2)),
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                      label: const Text('افتح الآية'),
                    ),
                  ),
                ]),
              ),
            );
          }),
        if (showH && (hadiths.isNotEmpty || _curated.isNotEmpty)) section('هدايات من السنة النبوية', Icons.auto_stories_rounded),
        for (final h in showH ? _curated : const <Hadith>[])
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(h.text, style: const TextStyle(fontSize: 18, height: 1.9, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text('التخريج: ${s.repo.book(h.book).name(true)} (${digits(h.number, true)}) · الراوي: ${h.narrator} · الدرجة: ${h.grade}', style: TextStyle(color: hint, fontSize: 13)),
                if (h.commentary['meaning'] != null) ...[head('شرح الحديث', Icons.menu_book_rounded), Text('${h.commentary['meaning']}', style: txt)],
                if (h.commentary['apply'] is List) ...[head('التطبيق العملي', Icons.directions_run_rounded), points([for (final x in h.commentary['apply'] as List) '$x'])],
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(onPressed: () => go(context, HadithScreen(id: h.id)), icon: const Icon(Icons.open_in_new_rounded, size: 18), label: const Text('افتح الحديث')),
                ),
              ]),
            ),
          ),
        for (final h in showH ? hadiths : const <SmartHadith>[])
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(h.text, textDirection: TextDirection.rtl, style: const TextStyle(fontSize: 17, height: 1.9)),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: const Color(0x140E5A32), borderRadius: BorderRadius.circular(10)),
                  child: Text('التخريج: ${h.bookAr}، رقم ${digits(h.n, true)}\nالدرجة: ${h.grade}', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, height: 1.6)),
                ),
                const SizedBox(height: 4),
                // أحاديث البخاري: زر إلى شرح الشيخ وحيد في «موسوعة الشرح الإيماني» (الإصدار ٤٣)
                if (h.book == 'bukhari' && int.tryParse(h.n) != null)
                  FutureBuilder<(int, int)?>(
                    future: BukhariSharh.locate(int.parse(h.n)),
                    builder: (context, snap) => snap.data == null
                        ? const SizedBox.shrink()
                        : Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: TextButton.icon(
                              onPressed: () => openBukhariUnit(context, snap.data!.$1, snap.data!.$2),
                              icon: const Icon(Icons.menu_book_rounded, size: 18, color: Color(0xFF0B5560)),
                              label: const Text('الشرح الإيماني للشيخ وحيد بالي', style: TextStyle(color: Color(0xFF0B5560), fontWeight: FontWeight.w700)),
                            ),
                          ),
                  ),
              ]),
            ),
          ),
        if (showSteps && steps.isNotEmpty) ...[
          section('خطوات عملية', Icons.format_list_numbered_rounded),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (var i = 0; i < steps.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      CircleAvatar(radius: 13, backgroundColor: const Color(0xFF0E5A32), child: Text(digits(i + 1, true), style: const TextStyle(color: Colors.white, fontSize: 12.5))),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(steps[i].$1, style: txt),
                          Text('من التطبيق العملي لـ${steps[i].$2}', style: TextStyle(color: hint, fontSize: 12)),
                        ]),
                      ),
                    ]),
                  ),
              ]),
            ),
          ),
        ],
        if (showA && _adab.isNotEmpty) ...[
          section('من «صحيح الآداب الإسلامية»', Icons.local_florist_rounded),
          for (final a in _adab)
            ItemRow(
              badge: '',
              leading: const Icon(Icons.bookmark_rounded, color: Color(0xFF6A3FA0)),
              title: a.$1,
              subtitle: 'افتح الباب في الكتاب (صفحة ${digits(a.$2, true)})',
              onTap: () {
                if (_adabBook != null) Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(builder: (_) => BookReaderScreen(book: _adabBook!, page: a.$2)));
              },
            ),
        ],
        if (showA && _lessons.isNotEmpty) ...[
          section('دروس تعينك على العمل', Icons.school_rounded),
          for (final l in _lessons) ItemRow(badge: '', leading: Icon(l.iconData, color: Color(l.color)), title: l.title, subtitle: l.sub, onTap: () => go(context, LessonScreen(lesson: l))),
        ],
        // فلترة الصلة (أوامر الشيخ وحيد ٢٠ ديسمبر): لا نملأ النتائج بما لا صلة له، ونصرّح بذلك
        if (r != null && !nothing && r.topics.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text('عُرض ما يتعلق بموضوع «${r.topics.first.title}» مباشرة فقط، ولم يُعرض ما يشبهه في اللفظ دون المعنى.',
                style: TextStyle(color: hint, fontSize: 12.5, height: 1.7)),
          ),
        if (!nothing)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
                'كل ما سبق نصوص من مكتبة التطبيق بمصادرها: المصحف، و«التفسير الإيماني العملي» للشيخ وحيد بالي ود. إبراهيم متولي، والكتب الستة، و«صحيح الآداب الإسلامية». والمسائل التي تتوقف على تفاصيل حالك يُسأل فيها أهل العلم.',
                style: TextStyle(color: hint, fontSize: 12.5, height: 1.7)),
          ),
        // أمر المالك (١٦ ديسمبر ١١:٣٢ ص): البحث الذكي في التفاسير المحمَّلة وفي «الشرح الإيماني لصحيح البخاري»
        if (!nothing && sc != 3)
          LibrarySection(words: r.words, topic: topicGate(r.topics), tafsir: showQ, sharh: showH, key: ValueKey('lib:$_asked:$sc')),
        // قسم مستقل أسفل الجواب: «من كتب التراث – مكتبة قاف» (ضوابط الشيخ وحيد ١٥ ديسمبر ٢٠٢٦)
        if (sc == 0) TurathSection(q: _asked, key: ValueKey('turath:$_asked')),
      ],
    ]);
  }
}

/// القسم المستقل لنصوص قاف تحت جواب البحث الذكي: لا يُخلط بالجواب (الضابط الأول)، ٣–٤ نصوص بمصادرها (الثاني)،
/// تحت عنوانه التنبيه الثابت (الخامس)، ولا يظهر إلا بعد فتح الخدمة للعامة (السادس).
class TurathSection extends StatefulWidget {
  final String q;
  const TurathSection({super.key, required this.q});
  @override
  State<TurathSection> createState() => _TurathSectionState();
}

class _TurathSectionState extends State<TurathSection> {
  List<TurathHit> _hits = const [];

  /// أمر الشيخ وحيد (٢٩ ديسمبر): نتائج كثيرة من مكتبة قاف كلها، كما يعرضها موقع قاف، مع «المزيد من النتائج».
  /// كانت قبلُ ٣–٤ نصوص (الضابط الثاني، ١٥ ديسمبر).
  static const first = 10, most = 20;
  int _limit = first;
  bool _more = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.q.trim().length < 3 || !await TurathSearch.isOpen()) return;
    final r = await TurathSearch.search(widget.q, limit: _limit);
    if (mounted && r.error == null) setState(() => (_hits = r.hits.take(_limit).toList(), _more = false));
  }

  Future<void> _loadMore() async {
    setState(() => (_more = true, _limit = most));
    await _load();
    if (mounted) setState(() => _more = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_hits.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Row(children: [
          Icon(Icons.local_library_rounded, color: Color(Brand.green2)),
          SizedBox(width: 8),
          Expanded(child: Text(TurathSearch.sectionTitle, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17))),
        ]),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(10),
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(color: const Color(Brand.softGold), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(Brand.goldLight))),
          child: const Text('«${TurathSearch.notice}».', style: TextStyle(fontSize: 12.5, height: 1.7, color: Color(Brand.goldText))),
        ),
        for (final h in _hits) TurathHitCard(h),
        if (_hits.length >= first && _limit < most)
          Center(
            child: OutlinedButton.icon(
              key: const Key('turathMore'),
              onPressed: _more ? null : _loadMore,
              icon: _more ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.expand_more_rounded),
              label: const Text('المزيد من النتائج'),
            ),
          ),
      ]),
    );
  }
}


/// نصوص من التفاسير المحمَّلة ومن «الشرح الإيماني لصحيح البخاري» للشيخ وحيد بالي، بكلمات السؤال (دون إنترنت).
/// تُجرَّب عبارة السؤال كاملة، ثم أطول كلماته، فيظهر أول ما يوجد.
class LibrarySection extends StatefulWidget {
  final List<String> words;

  /// كلمات الموضوع المفهوم: إن وُجدت فالبحث بها وحدها (فلترة الصلة، أمر الشيخ وحيد)
  final Set<String> topic;

  /// مجال البحث (اقتراح الشيخ وحيد): كتب التفسير مع «القرآن وتفسيره»، وشرح البخاري مع «الحديث وشرحه»
  final bool tafsir, sharh;
  const LibrarySection({super.key, required this.words, this.topic = const {}, this.tafsir = true, this.sharh = true});
  @override
  State<LibrarySection> createState() => _LibrarySectionState();
}

class _LibrarySectionState extends State<LibrarySection> {
  List<(String, ExtraSource?, TafsirHit)> _taf = const [];
  List<BkHit> _bk = const [];
  List<BkBook> _books = const [];

  List<String> get _phrases {
    if (widget.topic.isNotEmpty) return widget.topic.toList();
    final w = widget.words.where((x) => x.length >= 3).toList();
    final byLen = [...w]..sort((a, b) => b.length - a.length);
    return {if (w.length > 1) w.join(' '), ...byLen.take(2)}.toList();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// المقتطف فيه كلمات البحث كلماتٍ لا حروفاً: «جار» لا تقبل «الجارية» (أمر الشيخ وحيد)
  static bool _onWord(String snippet, String p) {
    final t = ' ${smartNorm(snippet)} ';
    return p.split(' ').every((w) => w.isEmpty || countWord(t, w) > 0);
  }

  Future<void> _load() async {
    for (final p in widget.tafsir ? _phrases : const <String>[]) {
      final t = (await TafsirSearch.quick(p, max: 12)).where((x) => _onWord(x.$3.snippet, p)).take(4).toList();
      if (t.isNotEmpty) {
        if (mounted) setState(() => _taf = t);
        break;
      }
    }
    try {
      for (final p in widget.sharh ? _phrases : const <String>[]) {
        final f = await BukhariSharh.find(p);
        final hits = [...f.sharh, ...f.heads].where((x) => _onWord(x.snippet, p)).take(3).toList();
        if (hits.isNotEmpty) {
          final books = await BukhariSharh.index();
          if (mounted) setState(() => (_bk = hits, _books = books));
          break;
        }
      }
    } catch (_) {}
  }

  Widget _title(String t, IconData i) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 6),
        child: Row(children: [
          Icon(i, color: const Color(Brand.green2)),
          const SizedBox(width: 8),
          Expanded(child: Text(t, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_taf.isNotEmpty) ...[
        _title('من كتب التفسير', Icons.menu_book_rounded),
        for (final (name, src, h) in _taf)
          Card(
            margin: const EdgeInsets.only(bottom: 7),
            child: InkWell(
              onTap: () => src == null ? go(context, AyahScreen(surah: h.surah, ayah: h.from)) : go(context, ExtraSurahScreen(source: src, surah: h.surah, ayah: h.from)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text('$name — ${s.repo.surah(h.surah).name(true)} ${digits(h.from, true)}${h.to != h.from ? '–${digits(h.to, true)}' : ''}',
                      style: const TextStyle(fontSize: 12.5, color: Color(Brand.goldText), fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(h.snippet, maxLines: 4, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, height: 1.6)),
                ]),
              ),
            ),
          ),
      ],
      if (_bk.isNotEmpty) ...[
        _title('من «الشرح الإيماني لصحيح البخاري» للشيخ وحيد بالي', Icons.lightbulb_rounded),
        for (final h in _bk)
          if (_books.any((b) => b.n == h.book)) BukhariHitTile(hit: h, book: _books.firstWhere((b) => b.n == h.book)),
      ],
    ]);
  }
}


/// أول كلمة تدل على سؤال أو وصف حال، لا على نص حديث.
const _askStarts = {'ما', 'ماذا', 'كيف', 'هل', 'لماذا', 'لما', 'متي', 'اين', 'كم', 'من هو', 'اريد', 'انا', 'اشعر', 'حكم', 'علاج', 'ابحث', 'ابغي', 'عندي', 'لدي', 'ممكن', 'ارجو', 'ادعيه', 'دعاء', 'فضل', 'معني', 'شرح', 'كيفيه'};

/// قبل البحث في الكتب: هل يصلح المكتوب أن يكون نص حديث؟ (ثلاث كلمات فأكثر، وليس سؤالاً)
bool hadithShape(String q) {
  final t = q.trim();
  if (t.endsWith('؟') || t.endsWith('?')) return false;
  final w = normalizeArabic(t).replaceAll(RegExp(r'[^\u0621-\u064A ]'), ' ').split(RegExp(r'\s+')).where((x) => x.isNotEmpty).toList();
  if (w.length < 3) return false;
  return !_askStarts.contains(w.first);
}

/// نص حديث إذا وُجدت العبارة نفسها متصلة في أحد الكتب الستة.
Future<bool> looksLikeHadith(String q) async {
  if (!hadithShape(q)) return false;
  final all = await LocalSixBooks.all();
  if (all == null) return false;
  final nq = normalizeArabic(q).replaceAll(RegExp(r'[^\u0621-\u064A ]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  // هياكل النصوص (حروف فقط) تُحسب مرة واحدة، حتى لا تمنع علامات الترقيم مطابقة العبارة
  _skel ??= [for (final x in all) ' ${x.$5.replaceAll(RegExp(r'[^\u0621-\u064A ]'), ' ').replaceAll(RegExp(r'\s+'), ' ')} '];
  final probe = ' $nq ';
  for (final sk in _skel!) {
    if (sk.contains(probe)) return true;
  }
  return false;
}

List<String>? _skel;
