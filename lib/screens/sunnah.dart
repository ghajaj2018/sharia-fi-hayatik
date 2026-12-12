import 'dart:async';
import 'package:flutter/material.dart';
import '../data/six_books.dart';
import '../config.dart';
import '../data/models.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../widgets.dart';
import 'hadith_reader.dart';
import 'six_books.dart';
import 'bukhari_sharh.dart';

/// «الأحاديث النبوية – شرح – تطبيق» (أمر الشيخ وحيد): خانة بحث بجزء من حديث،
/// تُظهر نص الحديث كاملاً، وشرحه، والتطبيق العملي.
class BooksScreen extends StatefulWidget {
  const BooksScreen({super.key});
  @override
  State<BooksScreen> createState() => _BooksScreenState();
}

class _BooksScreenState extends State<BooksScreen> {
  String q = '';
  final _c = TextEditingController();
  static const _ideas = ['إنما الأعمال بالنيات', 'من حسن إسلام المرء', 'الدين النصيحة', 'لا يؤمن أحدكم حتى يحب لأخيه', 'الكلمة الطيبة صدقة'];
  Timer? _t;
  int _seq = 0;
  bool _loading = false, _failed = false;
  List<SixHadith> _six = const [];
  final Map<String, Sharh?> _sharh = {};

  @override
  void dispose() {
    _c.dispose();
    _t?.cancel();
    super.dispose();
  }

  void _changed(String v) {
    setState(() => q = v);
    _t?.cancel();
    _t = Timer(const Duration(milliseconds: 400), () async {
      final my = ++_seq;
      if (normalizeArabic(v).length < 3) {
        setState(() => (_six = const [], _loading = false));
        return;
      }
      setState(() => (_loading = true, _failed = false));
      try {
        final r = await SixBooksApi.search(v.trim(), limit: 20);
        if (my != _seq || !mounted) return;
        setState(() => _six = r);
        for (final h in r) {
          SharhStore.of(h.key).then((x) {
            if (mounted) setState(() => _sharh[h.key] = x);
          });
        }
      } catch (_) {
        if (my == _seq && mounted) setState(() => _failed = true);
      } finally {
        if (my == _seq && mounted) setState(() => _loading = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final nq = normalizeArabic(q);
    final searching = nq.length >= 3;
    final curated = searching ? s.repo.hadiths.where((h) => normalizeArabic(h.text).contains(nq)).toList() : const <Hadith>[];
    final hint = Theme.of(context).hintColor;
    final txt = TextStyle(fontSize: 16, height: 1.85, color: Theme.of(context).brightness == Brightness.dark ? null : const Color(0xFF1D2A24));
    Widget head(String t, IconData i) => Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 2),
          child: Row(children: [
            Icon(i, size: 18, color: SectionColors.heading),
            const SizedBox(width: 6),
            Expanded(child: Text(t, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: SectionColors.heading))),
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
    Widget card({required String ref, required String text, String? grade, required List<Widget> body, required VoidCallback open}) => Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(ref, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: Color(Brand.goldText))),
              const SizedBox(height: 6),
              Text(text, textDirection: TextDirection.rtl, style: const TextStyle(fontSize: 18.5, height: 1.9, fontWeight: FontWeight.w600)),
              if (grade != null && grade.isNotEmpty) Text(grade, style: TextStyle(color: hint, fontSize: 13)),
              const Divider(height: 20),
              ...body,
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(onPressed: open, icon: const Icon(Icons.open_in_new_rounded, size: 18), label: const Text('افتح الحديث')),
              ),
            ]),
          ),
        );
    return AppPage(title: s.ar ? 'الأحاديث النبوية' : s.t('sunnah'), subtitle: s.ar ? 'شرح – تطبيق' : s.t('sunnahD'), icon: Icons.auto_stories_rounded, children: [
      // موسوعة الشرح الإيماني لصحيح البخاري للشيخ وحيد بالي (أمر المالك ١٣ ديسمبر)
      const BukhariCard(),
      const SizedBox(height: 12),
      TextField(
        controller: _c,
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          hintText: s.ar ? 'اكتب جزءاً من حديث… مثل: إنما الأعمال بالنيات' : 'Type part of a hadith…',
          border: const OutlineInputBorder(),
          suffixIcon: _loading ? const Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))) : null,
        ),
        onChanged: _changed,
      ),
      const SizedBox(height: 8),
      if (q.isEmpty && s.ar)
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final w in _ideas)
            ActionChip(
              avatar: const Icon(Icons.search, size: 16),
              label: Text(w, style: const TextStyle(fontSize: 13)),
              onPressed: () {
                _c.text = w;
                _changed(w);
              },
            ),
        ]),
      const SizedBox(height: 10),
      if (searching) ...[
        for (final h in curated)
          card(
            ref: '${s.repo.book(h.book).name(s.ar)} – ${digits(h.number, true)} · ${h.narrator}',
            text: h.text,
            grade: h.grade,
            open: () => go(context, HadithScreen(id: h.id)),
            body: [
              if (h.commentary['meaning'] != null) ...[head('شرح الحديث', Icons.menu_book_rounded), Text('${h.commentary['meaning']}', style: txt)],
              if (h.commentary['heart'] != null) ...[head('رسالة الحديث إليك', Icons.favorite_rounded), Text('${h.commentary['heart']}', style: txt)],
              if (h.commentary['apply'] is List) ...[
                head('التطبيق العملي: كيف نعمل بهذا الحديث؟', Icons.directions_run_rounded),
                points([for (final x in h.commentary['apply'] as List) '$x']),
              ],
            ],
          ),
        if (_failed && curated.isEmpty)
          Padding(padding: const EdgeInsets.all(12), child: Text('تعذّر البحث في الكتب الستة. في نسخة الهواتف القديمة حمّلها أولاً من «التحميل دون إنترنت».', style: TextStyle(color: hint))),
        if (!_loading && !_failed && curated.isEmpty && _six.isEmpty)
          Padding(padding: const EdgeInsets.all(12), child: Text('لم أجد حديثاً فيه «$q». جرّب كلمات أقل.', style: TextStyle(color: hint))),
        for (final h in _six)
          Builder(builder: (_) {
            final sh = _sharh[h.key];
            return card(
              ref: '${h.bookAr} – ${digits(h.number, true)}',
              text: h.matn,
              grade: h.grades.isEmpty ? null : h.grades.map((g) => '${g.$1}: ${g.$2}').join(' · '),
              open: () => go(context, SixHadithScreen(h: h)),
              body: [
                if (sh != null && (sh.text ?? '').isNotEmpty) ...[head('شرح الحديث', Icons.menu_book_rounded), Text(sh.text!, style: txt)],
                if (sh != null && sh.apply.isNotEmpty) ...[head('التطبيق العملي: كيف نعمل بهذا الحديث؟', Icons.directions_run_rounded), points(sh.apply)],
                if (sh == null || ((sh.text ?? '').isEmpty && sh.apply.isEmpty))
                  Text('شرح الحديث وتطبيقه العملي يُضافان قريباً بإذن الله.', style: TextStyle(color: hint, fontSize: 13.5)),
              ],
            );
          }),
      ],
      if (!searching) ...[
        ItemRow(
          badge: '٦',
          title: s.ar ? 'الكتب الستة: ابحث في ٣٤٬١٥٣ حديثاً' : 'The Six Books: search 34,153 hadiths',
          subtitle: s.ar ? 'المتن، وشرح الشيخ وحيد بالي مقروءاً وصوتياً ومرئياً عند توفّره' : 'Text, with Sheikh Waheed Bali’s explanation when available',
          onTap: () => go(context, const SixBooksScreen()),
        ),
        SectionTitle(s.ar ? 'أحاديث مشروحة' : s.t('books')),
        for (final h in s.repo.hadiths) HadithRow(h),
      ],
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
    return AppPage(title: s.repo.book(bookId).name(s.ar), icon: Icons.library_books_rounded, children: [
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
