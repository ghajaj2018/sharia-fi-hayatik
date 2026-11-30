import 'package:flutter/material.dart';
import '../config.dart';
import '../data/models.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../widgets.dart';
import 'hadith_reader.dart';
import 'six_books.dart';

class BooksScreen extends StatelessWidget {
  const BooksScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return AppPage(title: s.t('sunnah'), subtitle: s.t('sunnahD'), children: [
      ItemRow(
        badge: '٦',
        title: s.ar ? 'الكتب الستة: ابحث في ٣٤٬١٥٣ حديثاً' : 'The Six Books: search 34,153 hadiths',
        subtitle: s.ar ? 'المتن، وشرح الشيخ وحيد بالي مقروءاً وصوتياً ومرئياً عند توفّره' : 'Text, with Sheikh Waheed Bali’s explanation when available',
        onTap: () => go(context, const SixBooksScreen()),
      ),
      const SizedBox(height: 14),
      Text(s.t('books'), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
      const SizedBox(height: 10),
      for (final b in s.repo.books)
        Builder(builder: (_) {
          final count = s.repo.hadiths.where((h) => h.book == b.id).length;
          return ItemRow(
            badge: '',
            leading: const Icon(Icons.star_outline, color: Color(Brand.gold)),
            title: b.name(s.ar),
            subtitle: count > 0 ? '${digits(count, s.ar)} ${s.t('hadiths')}' : s.t('later'),
            onTap: () => go(context, BookScreen(bookId: b.id)),
          );
        }),
    ]);
  }
}

class BookScreen extends StatelessWidget {
  final String bookId;
  const BookScreen({super.key, required this.bookId});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final list = s.repo.hadiths.where((h) => h.book == bookId).toList();
    return AppPage(title: s.repo.book(bookId).name(s.ar), children: [
      if (list.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Text(s.t('noH'), textAlign: TextAlign.center)),
      for (final h in list) HadithRow(h),
    ]);
  }
}

class HadithRow extends StatelessWidget {
  final Hadith h;
  const HadithRow(this.h, {super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return ItemRow(
      badge: digits(h.number, s.ar),
      title: h.text.length > 70 ? '${h.text.substring(0, 70)}…' : h.text,
      subtitle: '${s.repo.book(h.book).name(s.ar)} – ${h.narrator}',
      onTap: () => go(context, HadithScreen(id: h.id)),
    );
  }
}

/// صفحة الحديث: المتن ثم العناصر السبعة قابلة للطي (القرار السادس)، أول عنصرين مفتوحان.
class HadithScreen extends StatelessWidget {
  final String id;
  const HadithScreen({super.key, required this.id});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final h = s.repo.hadith(id);
    if (h == null) return AppPage(title: s.t('sunnah'), children: [Padding(padding: const EdgeInsets.all(24), child: Text(s.t('notHere'), textAlign: TextAlign.center))]);
    final book = s.repo.book(h.book).name(s.ar);
    final present = s.repo.elements.where((e) => h.commentary[e.id] != null).toList();
    final missing = s.repo.elements.length - present.length;

    Widget body(String key, dynamic v) {
      if (key == 'words') {
        return Bullets([for (final w in v as List) '${w[0]}: ${w[1]}']);
      }
      if (v is List) return Bullets(v.cast<String>());
      return Text(v.toString(), textDirection: TextDirection.rtl);
    }

    return AppPage(title: '$book – ${digits(h.number, s.ar)}', children: [
      LabeledCard(
        label: '${s.t('narr')}: ${h.narrator}',
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          HadithReader(h),
          Text('${s.t('grade')}: ${h.grade}', style: TextStyle(fontSize: 13, color: Theme.of(context).hintColor)),
        ]),
      ),
      for (var i = 0; i < present.length; i++)
        Card(
          child: ExpansionTile(
            initiallyExpanded: i < 2,
            shape: const Border(),
            title: Text(present[i].name(s.ar), style: const TextStyle(fontWeight: FontWeight.w800, color: Color(Brand.goldText))),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            children: [body(present[i].id, h.commentary[present[i].id])],
          ),
        ),
      if (missing > 0) Text('${digits(missing, s.ar)} ${s.t('missing')}', style: TextStyle(color: Theme.of(context).hintColor)),
      const SampleNote(),
      Wrap(spacing: 8, runSpacing: 8, children: [FavButton('hadith:${h.id}'), LaterButton('hadith:${h.id}'), CopyButton('${h.text} — $book ${h.number}')]),
    ]);
  }
}
