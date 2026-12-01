import 'package:flutter/material.dart';
import '../config.dart';
import '../data/repository.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../widgets.dart';
import 'quran.dart';
import 'sunnah.dart';
import 'trade.dart';
import 'ask.dart';
import 'six_books.dart';

/// هل المادة موجودة على الجهاز الآن؟ (قد يذكر المساعد مادة لم تصل حزمتها بعد)
bool canOpen(Repository r, String ref) {
  final p = ref.split(':');
  return switch (p[0]) {
    'ayah' => p.length == 3 && r.ayahText(int.tryParse(p[1]) ?? 0, int.tryParse(p[2]) ?? 0) != null,
    'hadith' => p.length == 2 && r.hadith(p[1]) != null,
    'act' => p.length == 2 && r.activity(p[1]) != null,
    _ => false,
  };
}

/// يفتح الصفحة المناسبة لمرجع محفوظ أو نتيجة بحث: ayah:S:A، hadith:ID، act:ID.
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
    case 'act':
      go(context, ActivityScreen(id: p[1]));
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
    'act' => s.repo.activity(p[1])?.name(s.ar) ?? ref,
    _ => ref,
  };
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String q = '';
  Section? only;
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final results = s.repo.search(q, only: only);
    final filters = <(Section?, String)>[(null, s.t('all')), (Section.quran, s.t('quran')), (Section.sunnah, s.t('sunnah')), (Section.trade, s.t('trade'))];
    return AppPage(title: s.t('search'), icon: Icons.search_rounded, children: [
      TextField(
        autofocus: false,
        decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: s.t('q'), border: const OutlineInputBorder()),
        onChanged: (v) => setState(() => q = v),
      ),
      const SizedBox(height: 10),
      Wrap(spacing: 6, children: [
        for (final (sec, label) in filters)
          ChoiceChip(label: Text(label), selected: only == sec, onSelected: (_) => setState(() => only = sec)),
      ]),
      const SizedBox(height: 12),
      if (normalizeArabic(q).isNotEmpty && results.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Text(s.t('none'), textAlign: TextAlign.center)),
      if (normalizeArabic(q).isNotEmpty && (only == null || only == Section.sunnah))
        ItemRow(
          badge: '٦',
          title: s.ar ? 'ابحث عنه في الكتب الستة' : 'Search the Six Books',
          subtitle: q,
          onTap: () => go(context, SixBooksScreen(initial: q)),
        ),
      if (normalizeArabic(q).isNotEmpty)
        ItemRow(badge: '؟', title: s.t('askThis'), subtitle: q, onTap: () => go(context, AskScreen(initial: q))),
      for (final e in results)
        Card(
          child: InkWell(
            onTap: () => openRef(context, e.ref),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('${s.t(e.section.name)} – ${refTitle(s, e.ref)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(Brand.goldText))),
                Text(e.display, textDirection: TextDirection.rtl, style: e.section == Section.trade ? null : quranStyle(19, context)),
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
