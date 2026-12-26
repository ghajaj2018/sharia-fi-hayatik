import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../logic/native.dart';
import '../widgets.dart';
import 'books.dart';

/// أمر المالك (٢٦ ديسمبر ٢٠٢٦ ٦:٣٢ ص، والموافقة ٧:٠٨ ص): كتاب «البداية في علم التجويد» مصوَّراً
/// بشكل صور شات جي بي تي التي صنعها المالك. النص في اللوحات منقول من الكتاب بلفظه
/// (إعداد زكريا بن يحيى بن زكريا، بتقديم الشيخ وحيد بالي)، والتلوين والترتيب للتصوير فقط.
/// اللوحات في assets/tajweed، وتُبنى بالأداة tools/tajweed/render.py.
class TajweedChapter {
  final int n;
  final String title;
  final int color;
  final List<String> boards;
  const TajweedChapter(this.n, this.title, this.color, this.boards);
}

const tajweedChapters = [
  TajweedChapter(1, 'مقدمة في علم التجويد', 0xFF0E5A32, ['01_1', 'g03']),
  TajweedChapter(2, 'الاستعاذة والبسملة', 0xFF1565C0, ['02_1', 'g03']),
  TajweedChapter(3, 'النون الساكنة والتنوين', 0xFFC62828, ['03_1', '03_2', 'g03']),
  TajweedChapter(4, 'الميم الساكنة', 0xFF6A1B9A, ['04_1', 'g04']),
  TajweedChapter(5, 'الميم والنون المشددتان', 0xFFEF6C00, ['05_1', 'g04']),
  TajweedChapter(6, 'اللامات السواكن', 0xFF00838F, ['06_1', 'g04']),
  TajweedChapter(7, 'مخارج الحروف', 0xFF8A4B0F, ['07_1', '07_2', 'g05', 'g06']),
  TajweedChapter(8, 'صفات الحروف', 0xFF2E7D32, ['08_1', 'g07', 'g10']),
  TajweedChapter(9, 'علاقات الحروف', 0xFFAD1457, ['09_1', 'g08', 'g10']),
  TajweedChapter(10, 'التفخيم والترقيق', 0xFF283593, ['10_1', '10_2', 'g09', 'g10']),
  TajweedChapter(11, 'المد والقصر', 0xFFBF360C, ['11_1', 'g11']),
  TajweedChapter(12, 'الوقف والابتداء', 0xFF455A64, ['12_1', 'g12']),
];

/// أمر المالك (٢٦ ديسمبر ٥:٠٥ م): لوحتا الخلاصة اللتان صنعهما بشات جي بي تي، بعد تصحيح نصهما على الكتاب
// أمر المالك (٢٧ ديسمبر ٢:٢٥ ص): «يمكنك ارفاق الملف او انت تقارن بينهم وترى الافضل فيهم واعطني النتيجة النهائية انا عملته على جيمني»
// أمر المالك (٢٧ ديسمبر ٢:٥٧ ص): «الشيخ وحيد يريد ما عملته انت بخط كبير وواضح» — لوحاتنا المفصّلة بنص الكتاب أولاً في كل باب، ثم ملخّص جيمني
const tajweedSummary = TajweedChapter(0, 'خلاصة الكتاب مصوَّرة', 0xFFB8862E, ['g02', '00_1', '00_2']);

const _ord = ['', 'الأول', 'الثاني', 'الثالث', 'الرابع', 'الخامس', 'السادس', 'السابع', 'الثامن', 'التاسع', 'العاشر', 'الحادي عشر', 'الثاني عشر'];

/// صفحة الكتاب المصوَّر: اثنا عشر باباً، ثم «الكتاب كما هو»
class TajweedBoardsScreen extends StatelessWidget {
  const TajweedBoardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(title: 'البداية في علم التجويد', icon: Icons.graphic_eq_rounded, children: [
      const Padding(
        padding: EdgeInsets.only(bottom: 8),
        child: Text('مصوَّراً · إعداد زكريا بن يحيى بن زكريا · بتقديم الشيخ وحيد بالي', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700, color: Colors.black54)),
      ),
      FilledButton.icon(
        key: const Key('tajweedSummary'),
        style: FilledButton.styleFrom(backgroundColor: Color(tajweedSummary.color), minimumSize: const Size.fromHeight(52)),
        icon: const Icon(Icons.auto_awesome_mosaic_rounded),
        label: const Text('خلاصة الكتاب مصوَّرة (٣ لوحات)', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TajweedBoardScreen(ch: tajweedSummary))),
      ),
      const SizedBox(height: 10),
      LayoutBuilder(builder: (c, box) {
        final w = (box.maxWidth - 16) / 3;
        return Wrap(spacing: 8, runSpacing: 8, children: [
          for (final ch in tajweedChapters)
            SizedBox(
              width: w,
              child: Material(
                color: Color(ch.color),
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => TajweedBoardScreen(ch: ch))),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 78),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                    alignment: Alignment.center,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text('الباب ${_ord[ch.n]}', style: const TextStyle(color: Colors.white70, fontSize: 11.5, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(ch.title, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5)),
                    ]),
                  ),
                ),
              ),
            ),
        ]);
      }),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        icon: const Icon(Icons.picture_as_pdf_rounded),
        label: const Text('الكتاب كما هو (صفحاته الأصلية)'),
        onPressed: () async {
          final b = (await WaheedBook.all()).firstWhere((x) => x.id == '15');
          if (context.mounted) await Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(builder: (_) => BookReaderScreen(book: b)));
        },
      ),
    ]);
  }
}

/// لوحة الباب: تُكبَّر بإصبعين، وتُحفظ أو تُشارك صورةً
class TajweedBoardScreen extends StatefulWidget {
  final TajweedChapter ch;
  const TajweedBoardScreen({super.key, required this.ch});
  @override
  State<TajweedBoardScreen> createState() => _TajweedBoardScreenState();
}

class _TajweedBoardScreenState extends State<TajweedBoardScreen> {
  int _i = 0;
  bool _busy = false;

  Future<void> _act(bool share) async {
    if (_busy) return;
    setState(() => _busy = true);
    final m = ScaffoldMessenger.of(context);
    try {
      final id = widget.ch.boards[_i];
      final data = await rootBundle.load('assets/tajweed/$id.jpg');
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/tajweed_$id.jpg');
      await f.writeAsBytes(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes), flush: true);
      final u = await NativeBridge.imageSave(f.path, 'لوحة-التجويد-الباب-${widget.ch.n}-${_i + 1}.jpg');
      if (u == 'perm') {
        m.showSnackBar(const SnackBar(content: Text('اسمح بحفظ الصور ثم اضغط مرة أخرى')));
      } else if (u == null) {
        m.showSnackBar(const SnackBar(content: Text('تعذّر حفظ اللوحة')));
      } else if (share) {
        await NativeBridge.imageShare(u);
      } else {
        m.showSnackBar(const SnackBar(content: Text('حُفظت اللوحة في معرض الصور')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ch = widget.ch;
    final many = ch.boards.length > 1;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Color(ch.color),
        foregroundColor: Colors.white,
        title: Text(ch.n == 0 ? ch.title : 'الباب ${_ord[ch.n]}: ${ch.title}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
        actions: [
          IconButton(tooltip: 'حفظ اللوحة', icon: const Icon(Icons.download_rounded), onPressed: _busy ? null : () => _act(false)),
          IconButton(tooltip: 'مشاركة اللوحة', icon: const Icon(Icons.share_rounded), onPressed: _busy ? null : () => _act(true)),
        ],
      ),
      body: Column(children: [
        if (many)
          Padding(
            padding: const EdgeInsets.all(8),
            child: SegmentedButton<int>(
              segments: [for (var k = 0; k < ch.boards.length; k++) ButtonSegment(value: k, label: Text('اللوحة ${k + 1}'))],
              selected: {_i},
              onSelectionChanged: (v) => setState(() => _i = v.first),
            ),
          ),
        Expanded(
          child: InteractiveViewer(
            key: ValueKey(_i),
            minScale: 1,
            maxScale: 4,
            child: SingleChildScrollView(
              child: Image.asset('assets/tajweed/${ch.boards[_i]}.jpg', width: double.infinity, fit: BoxFit.fitWidth, semanticLabel: 'لوحة ${ch.title}'),
            ),
          ),
        ),
      ]),
    );
  }
}
