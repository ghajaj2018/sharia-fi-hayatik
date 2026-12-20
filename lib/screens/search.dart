import 'dart:async';
import 'package:flutter/material.dart';
import 'hadith_finder.dart';
import '../config.dart';
import '../data/repository.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../widgets.dart';
import 'quran.dart';
import 'sunnah.dart';
import 'ask.dart';
import 'six_books.dart';
import 'books.dart';
import 'bukhari_sharh.dart';

/// هل المادة موجودة على الجهاز الآن؟ (قد يذكر المساعد مادة لم تصل حزمتها بعد)
bool canOpen(Repository r, String ref) {
  final p = ref.split(':');
  return switch (p[0]) {
    'ayah' => p.length == 3 && r.ayahText(int.tryParse(p[1]) ?? 0, int.tryParse(p[2]) ?? 0) != null,
    'hadith' => p.length == 2 && r.hadith(p[1]) != null,
    'bk' => p.length >= 3, // حديث من موسوعة الشرح الإيماني لصحيح البخاري: bk:الكتاب:الوحدة:الأرقام
    _ => false,
  };
}

/// يفتح الصفحة المناسبة لمرجع محفوظ أو نتيجة بحث: ayah:S:A، hadith:ID.
void openRef(BuildContext context, String ref) {
  if (!canOpen(AppScope.of(context).repo, ref)) {
    toast(context, AppScope.of(context).t('notHere'));
    return;
  }
  final p = ref.split(':');
  switch (p[0]) {
    case 'ayah':
      go(context, AyahScreen(surah: int.parse(p[1]), ayah: int.parse(p[2])));
    case 'hadith':
      go(context, HadithScreen(id: p[1]));
    case 'bk':
      openBukhariUnit(context, int.parse(p[1]), int.parse(p[2]));
  }
}

String refTitle(AppState s, String ref) {
  final p = ref.split(':');
  return switch (p[0]) {
    'ayah' => '${s.repo.surah(int.parse(p[1])).name(s.ar)} – ${digits(p[2], s.ar)}',
    'hadith' => () {
        final h = s.repo.hadith(p[1]);
        if (h == null) return ref;
        return '${s.repo.book(h.book).name(s.ar)} – ${digits(h.number, s.ar)}';
      }(),
    'bk' => 'موسوعة الشرح الإيماني – الحديث ${p.length > 3 ? p[3].split('-').map((x) => digits(x, s.ar)).join(' – ') : ''}',
    _ => ref,
  };
}

class SearchScreen extends StatefulWidget {
  /// تُفتح لوحة الكتابة مباشرة (عند الدخول من زر البحث، لا من تبويب «اكتشف»).
  final bool focus;
  const SearchScreen({super.key, this.focus = false});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  static const _max = 60;
  static const _ideas = ['الصبر', 'بر الوالدين', 'الصلاة', 'الربا', 'الصدق', 'الزكاة', 'التوبة', 'البيع', 'الرزق', 'الدعاء'];
  final _c = TextEditingController();
  String q = '';
  Section? only;
  Timer? _t;
  List<WaheedBook> _books = const [];

  @override
  void initState() {
    super.initState();
    WaheedBook.all().then((b) {
      if (mounted) setState(() => _books = b);
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _t?.cancel();
    _c.dispose();
    super.dispose();
  }

  void _set(String v, {bool now = false}) {
    _t?.cancel();
    if (now) {
      setState(() => q = v);
    } else {
      _t = Timer(const Duration(milliseconds: 300), () {
        if (mounted) setState(() => q = v);
      });
    }
  }

  void _fill(String v) {
    _c.text = v;
    _c.selection = TextSelection.collapsed(offset: v.length);
    _set(v, now: true);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final nq = normalizeArabic(q);
    final words = nq.isEmpty ? const <String>[] : nq.split(' ');
    var results = s.repo.search(q, only: only);
    // الآيات التي في نصها الكلمة أولاً، ثم ما جاء في تفسيرها
    if (results.length > 1) {
      final inText = <SearchEntry>[], other = <SearchEntry>[];
      for (final e in results) {
        (words.every(normalizeArabic(e.display).contains) ? inText : other).add(e);
      }
      results = [...inText, ...other];
    }
    final books = words.isEmpty || (only != null && only != Section.sunnah)
        ? const <WaheedBook>[]
        : _books.where((b) => words.every(normalizeArabic('${b.title} ${b.desc} ${b.author}').contains)).toList();
    final shown = results.take(_max).toList();
    final filters = <(Section?, String)>[(null, s.t('all')), (Section.quran, s.t('quran')), (Section.sunnah, s.t('sunnah'))];
    return AppPage(title: s.t('search'), icon: Icons.search_rounded, children: [
      TextField(
        controller: _c,
        autofocus: widget.focus,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          hintText: s.t('q'),
          border: const OutlineInputBorder(),
          suffixIcon: q.isEmpty ? null : IconButton(tooltip: s.ar ? 'مسح' : 'Clear', icon: const Icon(Icons.close), onPressed: () => _fill('')),
        ),
        onChanged: _set,
        onSubmitted: (v) => _set(v, now: true),
      ),
      // أوامر الشيخ وحيد (٢٠ ديسمبر): «كلما طلب المستخدم حديثاً أو كتب جزءاً منه» يُبحث بترتيب الكتب السبعة
      if (s.ar && words.length >= 2 && only != Section.quran)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: ActionChip(
            avatar: const Icon(Icons.manage_search_rounded, size: 18),
            label: const Text('ابحث عنه حديثاً بترتيب الشيخ وحيد'),
            onPressed: () => go(context, HadithFinderScreen(initial: q)),
          ),
        ),
      const SizedBox(height: 10),
      Wrap(spacing: 6, children: [
        for (final (sec, label) in filters)
          ChoiceChip(label: Text(label), selected: only == sec, onSelected: (_) => setState(() => only = sec)),
      ]),
      const SizedBox(height: 12),
      if (nq.isEmpty) ...[
        SectionTitle(s.ar ? 'جرّب البحث عن' : 'Try searching for'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final w in _ideas) ActionChip(avatar: const Icon(Icons.search, size: 18), label: Text(w), onPressed: () => _fill(w)),
        ]),
        const SizedBox(height: 10),
        Text(s.ar ? 'يبحث في آيات القرآن وتفسيرها، والأحاديث، وكتب الشيخ وحيد بالي، ومنه تنتقل إلى البحث في الكتب الستة أو إلى «اسأل».' : 'Searches the Quran and its tafsir, hadith and Sheikh Waheed Bali’s books.',
            style: TextStyle(color: Theme.of(context).hintColor)),
      ],
      if (nq.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            results.isEmpty && books.isEmpty
                ? s.t('none')
                : (s.ar
                    ? 'النتائج: ${digits(results.length + books.length, true)}${results.length > _max ? ' — تظهر أول ${digits(_max, true)}، أضف كلمة أخرى لتضييق البحث' : ''}'
                    : 'Results: ${results.length + books.length}${results.length > _max ? ' — showing the first $_max; add a word to narrow' : ''}'),
            style: const TextStyle(fontWeight: FontWeight.w800, color: Color(Brand.goldText)),
          ),
        ),
      for (final b in books)
        ItemRow(
          badge: '📖',
          title: b.title,
          subtitle: s.ar ? 'من كتب الشيخ وحيد بالي · ${b.author}' : 'Sheikh Waheed Bali’s books · ${b.author}',
          onTap: () => Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(builder: (_) => BookReaderScreen(book: b))),
        ),
      if (nq.isNotEmpty && (only == null || only == Section.sunnah))
        ItemRow(
          badge: '٦',
          title: s.ar ? 'ابحث عنه في الكتب الستة' : 'Search the Six Books',
          subtitle: q,
          onTap: () => go(context, SixBooksScreen(initial: q)),
        ),
      if (nq.isNotEmpty)
        ItemRow(badge: '؟', title: s.t('askThis'), subtitle: q, onTap: () => go(context, AskScreen(initial: q))),
      for (final e in shown)
        Card(
          child: InkWell(
            onTap: () => openRef(context, e.ref),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('${s.t(e.section.name)} – ${refTitle(s, e.ref)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(Brand.goldText))),
                Text(e.display, textDirection: TextDirection.rtl, style: e.section == Section.sunnah ? null : quranStyle(19, context)),
              ]),
            ),
          ),
        ),
    ]);
  }
}

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return AppPage(title: s.t('fav'), icon: Icons.favorite_rounded, children: [
      if (s.favorites.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Text(s.t('favEmpty'), textAlign: TextAlign.center)),
      for (final ref in s.favorites)
        ItemRow(badge: '♡', title: refTitle(s, ref), onTap: () => openRef(context, ref)),
    ]);
  }
}
