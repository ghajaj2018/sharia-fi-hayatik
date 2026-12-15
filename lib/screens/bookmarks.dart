import 'package:flutter/material.dart';
import '../data/quran_remote.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../widgets.dart';
import 'mushaf.dart';

/// العلامات المرجعية (أمر المالك ٩ ديسمبر، كالصورة المرسلة): السورة والآية والصفحة ونص الآية،
/// و«علامة توقف سابقة» (آخر موضع قرأت فيه)، والترتيب حسب الإضافة أو حسب المصحف.
/// تُضاف العلامة من قائمة الآية في المصحف: «إضافة علامة مرجعية».
class BookmarksScreen extends StatefulWidget {
  const BookmarksScreen({super.key});
  @override
  State<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends State<BookmarksScreen> {
  bool _byMushaf = false;
  Map<(int, int), String> _text = const {};

  @override
  void initState() {
    super.initState();
    QuranRemote.bundled().then((b) {
      if (!mounted || b == null) return;
      setState(() => _text = {for (final x in b) (x[0] as int, x[1] as int): '${x[4]}'});
    });
  }

  // أمر المالك (١٠ ديسمبر ١١:٠٨ ص): العلامة تعود إلى الآية نفسها مظلَّلة، لا إلى الصفحة فقط
  void _open(int page, int surah, int ayah) =>
      Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(builder: (_) => MushafScreen(page: page, focus: (surah, ayah))));

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    var list = s.bookmarks.reversed.toList(); // الأحدث أولاً
    if (_byMushaf) list.sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2));
    final stop = s.lastStop;
    final hint = Theme.of(context).hintColor;
    String name(int su) => s.repo.surah(su).name(s.ar);
    return Scaffold(
      body: Directionality(
        textDirection: s.ar ? TextDirection.rtl : TextDirection.ltr,
        child: Column(children: [
          PageHeader(
            title: s.ar ? 'العلامات المرجعية' : 'Bookmarks',
            subtitle: s.ar ? 'اضغط العلامة لتفتح صفحتها في المصحف' : 'Tap a bookmark to open its page',
            icon: Icons.bookmark_rounded,
            topInset: MediaQuery.paddingOf(context).top,
          ),
          Expanded(
            child: ListView(padding: const EdgeInsets.all(14), children: [
              if (stop != null)
                Card(
                  color: const Color(0xFFFBF6E6),
                  child: ListTile(
                    leading: const Icon(Icons.history_rounded, color: Color(0xFF8A6A12)),
                    title: Text(s.ar ? 'علامة توقف سابقة' : 'Where you stopped', style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text(s.ar
                        ? '${name(stop.$1)} – الآية ${digits(stop.$2, true)} – صفحة ${digits(stop.$3, true)}'
                        : '${name(stop.$1)} ${stop.$2} – page ${stop.$3}'),
                    trailing: OutlinedButton(onPressed: () => _open(stop.$3, stop.$1, stop.$2), child: Text(s.ar ? 'انتقل إليها' : 'Go')),
                  ),
                ),
              const SizedBox(height: 8),
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(value: false, label: Text(s.ar ? 'ترتيب حسب الإضافة' : 'By date added')),
                  ButtonSegment(value: true, label: Text(s.ar ? 'ترتيب حسب المصحف' : 'Mushaf order')),
                ],
                selected: {_byMushaf},
                onSelectionChanged: (v) => setState(() => _byMushaf = v.first),
              ),
              const SizedBox(height: 10),
              if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    s.ar ? 'لا توجد علامات بعد.\nافتح المصحف، واضغط على الآية، ثم «إضافة علامة مرجعية».' : 'No bookmarks yet. In the mushaf, tap an ayah, then “Add bookmark”.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: hint, height: 1.8),
                  ),
                ),
              for (final b in list)
                Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _open(b.$3, b.$1, b.$2),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 8, 8),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          const Icon(Icons.bookmark_rounded, color: Color(0xFFB8860B), size: 22),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(s.ar ? '${name(b.$1)} – آية ${digits(b.$2, true)}' : '${name(b.$1)} – ayah ${b.$2}',
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                          ),
                          Text(s.ar ? 'صفحة ${digits(b.$3, true)}' : 'Page ${b.$3}', style: TextStyle(color: hint)),
                          IconButton(
                            tooltip: s.ar ? 'حذف العلامة' : 'Delete',
                            icon: const Icon(Icons.close_rounded, color: Color(0xFFC62828)),
                            onPressed: () => s.toggleBookmark(b.$1, b.$2, b.$3),
                          ),
                        ]),
                        if (_text[(b.$1, b.$2)] != null)
                          Text(_text[(b.$1, b.$2)]!, textDirection: TextDirection.rtl, maxLines: 3, overflow: TextOverflow.ellipsis, style: mushafText(19, Theme.of(context).brightness == Brightness.dark)),
                      ]),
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
