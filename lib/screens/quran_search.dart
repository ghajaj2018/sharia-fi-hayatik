import 'package:flutter/material.dart';
import '../data/manar.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../config.dart';
import '../widgets.dart';
import 'quran.dart';

/// فهرس بحث الآيات بمفتاح [quranKey] (يُبنى مرة واحدة).
class QuranIndex {
  static List<(int, int, String, String)>? _all; // سورة، آية، المفتاح، النص الموحّد
  static List<(int, int, String, String)> of(AppState s) {
    final q = s.repo.quran;
    if (_all != null && _all!.length > 6000) return _all!;
    _all = [
      for (final e in q.entries)
        for (var i = 0; i < e.value.length; i++) (e.key, i + 1, quranKey(e.value[i]), normalizeArabic(e.value[i]))
    ]..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
    return _all!;
  }

  /// الآيات التي فيها النص المكتوب، والمطابِقة حرفياً أولاً.
  static List<(int, int)> find(AppState s, String query) {
    final k = quranKey(query);
    if (k.length < 3) return const [];
    final n = normalizeArabic(query);
    final exact = <(int, int)>[], loose = <(int, int)>[];
    for (final x in of(s)) {
      if (x.$3.contains(k)) (x.$4.contains(n) ? exact : loose).add((x.$1, x.$2));
    }
    return [...exact, ...loose];
  }
}

/// نتائج البحث بجزء من آية: الآية كاملة، ثم خلاصة التفسير، ورسالة الآية إليك، والتطبيق العملي
/// من «التفسير الإيماني العملي» للشيخ وحيد بالي ود. إبراهيم متولي.
class AyahSearchResults extends StatefulWidget {
  final String query;
  const AyahSearchResults({super.key, required this.query});
  @override
  State<AyahSearchResults> createState() => _AyahSearchResultsState();
}

class _AyahSearchResultsState extends State<AyahSearchResults> {
  static const _max = 25;
  String _for = '';
  List<(int, int)> _hits = const [];

  void _search(AppState s) {
    if (_for == widget.query) return;
    _for = widget.query;
    _hits = QuranIndex.find(s, widget.query);
    for (final su in {for (final h in _hits.take(_max)) h.$1}) {
      if (!Manar.loaded(su)) Manar.load(su).then((_) => mounted ? setState(() {}) : null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    _search(s);
    final hint = Theme.of(context).hintColor;
    if (quranKey(widget.query).length < 3) return const SizedBox.shrink();
    final txt = TextStyle(fontSize: 16, height: 1.85, color: Theme.of(context).brightness == Brightness.dark ? null : const Color(0xFF1D2A24));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 8),
        child: Text(
          _hits.isEmpty
              ? 'لم أجد آية فيها «${widget.query}». تأكّد من الكلمات أو اكتب جزءاً أقصر.'
              : 'الآيات: ${digits(_hits.length, true)}${_hits.length > _max ? ' — تظهر أول ${digits(_max, true)}، أضف كلمة لتضييق البحث' : ''}',
          style: const TextStyle(fontWeight: FontWeight.w800, color: Color(Brand.goldText)),
        ),
      ),
      for (final (su, a) in _hits.take(_max))
        Builder(builder: (context) {
          final t = Manar.forAyah(su, a);
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  const Icon(Icons.menu_book_rounded, color: Color(Brand.green), size: 20),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text('سورة ${s.repo.surah(su).nameAr} – الآية ${digits(a, true)}',
                        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: Color(Brand.goldText))),
                  ),
                ]),
                const SizedBox(height: 6),
                Text(s.repo.ayahText(su, a) ?? '', textDirection: TextDirection.rtl, textAlign: TextAlign.center, style: quranStyle(22, context)),
                const Divider(height: 22),
                if (t == null)
                  Text(Manar.loaded(su) ? 'لا يوجد تفسير لهذه الآية بعد.' : 'جارٍ تحميل التفسير…', style: TextStyle(color: hint))
                else ...[
                  _Head('خلاصة التفسير', Icons.menu_book_rounded),
                  Text(t.tafsir, style: txt),
                  if (t.message.isNotEmpty) ...[
                    _Head('رسالة الآية إليك', Icons.favorite_rounded),
                    Text(t.message, style: txt),
                  ],
                  if (t.applications.isNotEmpty) ...[
                    _Head('التطبيق العملي: كيف نعمل بهذه الآية؟', Icons.directions_run_rounded),
                    for (final x in t.applications)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Padding(padding: EdgeInsets.only(top: 9), child: Icon(Icons.check_circle_rounded, size: 16, color: Color(Brand.green))),
                          const SizedBox(width: 6),
                          Expanded(child: Text(x, style: txt)),
                        ]),
                      ),
                  ],
                ],
                const SizedBox(height: 6),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(
                    onPressed: () => go(context, AyahScreen(surah: su, ayah: a)),
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: const Text('افتح الآية: الاستماع والتفسير كاملاً'),
                  ),
                ),
              ]),
            ),
          );
        }),
    ]);
  }
}

class _Head extends StatelessWidget {
  final String text;
  final IconData icon;
  const _Head(this.text, this.icon);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 2),
        child: Row(children: [
          Icon(icon, size: 18, color: SectionColors.heading),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: SectionColors.heading))),
        ]),
      );
}
