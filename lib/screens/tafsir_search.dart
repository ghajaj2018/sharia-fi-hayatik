import 'dart:async';
import 'package:flutter/material.dart';
import '../logic/extra_texts.dart';
import '../logic/tafsir_search.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../widgets.dart';
import 'extra_texts.dart';
import 'quran.dart';

/// خانة «ابحث في كل التفاسير» أعلى صفحتي «التفاسير» و«المعاني».
class TafsirSearchBox extends StatefulWidget {
  const TafsirSearchBox({super.key});
  @override
  State<TafsirSearchBox> createState() => _TafsirSearchBoxState();
}

class _TafsirSearchBoxState extends State<TafsirSearchBox> {
  final _c = TextEditingController();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _go() {
    if (_c.text.trim().length < 2) return;
    go(context, TafsirSearchScreen(query: _c.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final ar = AppScope.of(context).ar;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TextField(
        controller: _c,
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => _go(),
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          hintText: ar ? 'ابحث في كل التفاسير والترجمات… مثل: الصبر' : 'Search all tafsirs and translations…',
          border: const OutlineInputBorder(),
          suffixIcon: IconButton(tooltip: ar ? 'ابحث' : 'Search', icon: const Icon(Icons.arrow_circle_left_rounded, color: Color(0xFF0E5A32)), onPressed: _go),
        ),
      ),
    );
  }
}

/// نتائج البحث في كل التفاسير: تفسير الشيخ وحيد أولاً، ثم التفاسير، ثم معاني الكلمات، ثم الترجمات.
class TafsirSearchScreen extends StatefulWidget {
  final String query;
  const TafsirSearchScreen({super.key, required this.query});
  @override
  State<TafsirSearchScreen> createState() => _TafsirSearchScreenState();
}

class _TafsirSearchScreenState extends State<TafsirSearchScreen> {
  late final TextEditingController _c = TextEditingController(text: widget.query);
  StreamSubscription<TafsirSearchEvent>? _sub;
  final _groups = <TafsirGroup>[];
  List<ExtraSource> _skipped = const [];
  String? _now; // المصدر الجاري البحث فيه
  bool _done = false;
  String _q = '';

  @override
  void initState() {
    super.initState();
    _start(widget.query);
  }

  void _start(String q) {
    _sub?.cancel();
    setState(() {
      _q = q.trim();
      _groups.clear();
      _skipped = const [];
      _done = false;
      _now = null;
    });
    if (normQuery(_q).length < 2) {
      setState(() => _done = true);
      return;
    }
    _sub = TafsirSearch.run(_q).listen((e) {
      if (!mounted) return;
      setState(() {
        if (e.searching != null) _now = e.searching;
        if (e.group != null) _groups.add(e.group!);
        if (e.skipped.isNotEmpty) _skipped = e.skipped;
      });
    }, onDone: () => mounted ? setState(() => _done = true) : null, onError: (_) => mounted ? setState(() => _done = true) : null);
  }

  @override
  void dispose() {
    _sub?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final ar = s.ar;
    final hint = Theme.of(context).hintColor;
    final others = _groups.where((g) => !g.manar).fold<int>(0, (n, g) => n + g.total);
    return Scaffold(
      body: Directionality(
        textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
        child: Column(children: [
          PageHeader(
            title: ar ? 'البحث في كل التفاسير' : 'Search all tafsirs',
            subtitle: ar ? 'تفسير الشيخ وحيد أولاً، ثم التفاسير ومعاني الكلمات والترجمات بكل اللغات' : 'Sheikh Waheed’s tafsir first, then all tafsirs and translations',
            icon: Icons.manage_search_rounded,
            topInset: MediaQuery.paddingOf(context).top,
          ),
          Expanded(
            child: ListView(padding: EdgeInsets.fromLTRB(12, 12, 12, MediaQuery.paddingOf(context).bottom + 12), children: [
              TextField(
                controller: _c,
                textInputAction: TextInputAction.search,
                onSubmitted: _start,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: ar ? 'اكتب كلمة أو موضوعاً بأي لغة… مثل: الصبر، patience' : 'Type a word in any language…',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(tooltip: ar ? 'ابحث' : 'Search', icon: const Icon(Icons.arrow_circle_left_rounded, color: Color(0xFF0E5A32)), onPressed: () => _start(_c.text)),
                ),
              ),
              const SizedBox(height: 10),
              if (!_done)
                Row(children: [
                  const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.4)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(ar ? 'جارٍ البحث في: ${_now ?? '…'}' : 'Searching: ${_now ?? '…'}', style: TextStyle(color: hint))),
                ]),
              if (_done && normQuery(_q).length < 2) Text(ar ? 'اكتب حرفين على الأقل.' : 'Type at least two letters.', style: TextStyle(color: hint)),
              for (final g in _groups) _GroupView(group: g, query: _q),
              if (_done && _groups.isNotEmpty && others == 0 && _groups.length == 1)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(ar ? 'لم ترد الكلمة في التفاسير والترجمات الأخرى التي بُحث فيها.' : 'Not found in the other sources searched.', style: TextStyle(color: hint)),
                ),
              if (_done && _skipped.isNotEmpty)
                Card(
                  color: const Color(0xFFFFF8E1),
                  margin: const EdgeInsets.only(top: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      ar
                          ? 'لم يُبحث في: ${_skipped.map((x) => x.ar).join('، ')}؛ لأنها غير محمّلة على الجهاز (أو لا يوجد إنترنت). حمّلها كاملة من صفحة «التفاسير» أو «المعاني» لتدخل في البحث دون إنترنت.'
                          : 'Not searched (not downloaded): ${_skipped.map((x) => x.en).join(', ')}.',
                      style: const TextStyle(height: 1.7),
                    ),
                  ),
                ),
              // أمر المالك (١٥ ديسمبر ٦:٢٩ م): «حول البرنامج» أسفل كل صفحة
              const Divider(height: 32),
              const CreditFooter(),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _GroupView extends StatelessWidget {
  final TafsirGroup group;
  final String query;
  const _GroupView({required this.group, required this.query});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final ar = s.ar;
    final g = group;
    final x = g.source;
    final rtl = x?.rtl ?? true;
    final color = g.manar ? const Color(0xFF0E5A32) : const Color(0xFF123E73);
    return Card(
      margin: const EdgeInsets.only(top: 10),
      color: g.manar ? const Color(0xFFEEF6EF) : null,
      shape: g.manar ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Color(0xFF0E5A32), width: 1.4)) : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Icon(g.manar ? Icons.verified_rounded : (x!.kind == ExtraKind.translation ? Icons.translate_rounded : Icons.menu_book_rounded), color: color, size: 22),
            const SizedBox(width: 8),
            Expanded(child: Text(g.title, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, color: color))),
          ]),
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 6),
            child: Text(
              g.total == 0
                  ? (ar ? 'لم ترد «$query» في هذا التفسير.' : 'No matches.')
                  : (ar
                      ? '${_count(g.total)}${g.total > g.hits.length ? ' — يظهر أول ${digits(g.hits.length, true)}' : ''}${g.online ? ' · بعضها من الإنترنت' : ''}'
                      : '${g.total} matches'),
              style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13),
            ),
          ),
          for (final h in g.hits)
            InkWell(
              onTap: () => g.manar ? go(context, AyahScreen(surah: h.surah, ayah: h.from)) : go(context, ExtraSurahScreen(source: x!, surah: h.surah, ayah: h.from)),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(
                    ar
                        ? 'سورة ${s.repo.surah(h.surah).nameAr} – ${h.to > h.from ? 'الآيات ${digits(h.from, true)}–${digits(h.to, true)}' : 'الآية ${digits(h.from, true)}'}'
                        : '${s.repo.surah(h.surah).nameEn} ${h.from}${h.to > h.from ? '–${h.to}' : ''}',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: Color(0xFF8A6D1B)),
                  ),
                  const SizedBox(height: 3),
                  Directionality(
                    textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                    child: Text.rich(
                      _highlight(h, Theme.of(context).textTheme.bodyMedium?.color),
                      style: const TextStyle(fontSize: 15, height: 1.75),
                    ),
                  ),
                  const Divider(height: 14),
                ]),
              ),
            ),
        ]),
      ),
    );
  }

  static String _count(int n) => n == 1
      ? 'موضع واحد'
      : n == 2
          ? 'موضعان'
          : n <= 10
              ? '${digits(n, true)} مواضع'
              : '${digits(n, true)} موضعاً';

  TextSpan _highlight(TafsirHit h, Color? c) {
    final t = h.snippet;
    if (h.len <= 0 || h.at < 0 || h.at + h.len > t.length) return TextSpan(text: t, style: TextStyle(color: c));
    return TextSpan(style: TextStyle(color: c), children: [
      TextSpan(text: t.substring(0, h.at)),
      TextSpan(text: t.substring(h.at, h.at + h.len), style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFFB71C1C), backgroundColor: Color(0x33C9A227))),
      TextSpan(text: t.substring(h.at + h.len)),
    ]);
  }
}
