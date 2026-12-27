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
  TajweedChapter(1, 'مقدمة في علم التجويد', 0xFF0E5A32, ['01_1']),
  TajweedChapter(2, 'الاستعاذة والبسملة', 0xFF1565C0, ['02_1']),
  TajweedChapter(3, 'النون الساكنة والتنوين', 0xFFC62828, ['03_1', '03_2']),
  TajweedChapter(4, 'الميم الساكنة', 0xFF6A1B9A, ['04_1']),
  TajweedChapter(5, 'الميم والنون المشددتان', 0xFFEF6C00, ['05_1']),
  TajweedChapter(6, 'اللامات السواكن', 0xFF00838F, ['06_1']),
  TajweedChapter(7, 'مخارج الحروف', 0xFF8A4B0F, ['07_1', '07_2']),
  TajweedChapter(8, 'صفات الحروف', 0xFF2E7D32, ['08_1']),
  TajweedChapter(9, 'علاقات الحروف', 0xFFAD1457, ['09_1']),
  TajweedChapter(10, 'التفخيم والترقيق', 0xFF283593, ['10_1', '10_2']),
  TajweedChapter(11, 'المد والقصر', 0xFFBF360C, ['11_1']),
  TajweedChapter(12, 'الوقف والابتداء', 0xFF455A64, ['12_1']),
];

/// أمر المالك (٢٦ ديسمبر ٥:٠٥ م): لوحتا الخلاصة اللتان صنعهما بشات جي بي تي، بعد تصحيح نصهما على الكتاب
// أمر المالك (٢٧ ديسمبر ٢:٢٥ ص): «يمكنك ارفاق الملف او انت تقارن بينهم وترى الافضل فيهم واعطني النتيجة النهائية انا عملته على جيمني»
// أمر المالك (٢٧ ديسمبر ٢:٥٧ ص): «الشيخ وحيد يريد ما عملته انت بخط كبير وواضح» — لوحاتنا المفصّلة بنص الكتاب أولاً في كل باب، ثم ملخّص جيمني
const tajweedSummary = TajweedChapter(0, 'خلاصة الكتاب مصوَّرة', 0xFFB8862E, ['00_1', '00_2']);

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
      // أمر المالك (٢٧ ديسمبر ٣:٠٤ ص): «احذف لوحات جيمني واعتمد الملف الاخير اللي ارسلته للشيخ وحيد اعتمده لا تدخل عليه شئ اخر» — فلا زر خلاصة، والأبواب بلوحات الملف فقط
      // أمر المالك (٢٧ ديسمبر ٦:٣٦ م بالصورة): «الواجهة تكون مثل هذا» — واجهة القسم لوحة «سلسلة مصورات علم التجويد»
      // نفسها، وكل بطاقة فيها تُلمس فتفتح لوحة بابها
      const Text('اضغط على أي بطاقة لتفتح لوحة بابها', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF0E5A32))),
      const SizedBox(height: 6),
      ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: AspectRatio(
          aspectRatio: 1728 / 2304,
          child: LayoutBuilder(builder: (c, box) {
            final sx = box.maxWidth / 1659, sy = box.maxHeight / 2212;
            Widget card(double l, double t, double r, double btm, int n) {
              final ch = tajweedChapters[n - 1];
              return Positioned(
                left: l * sx,
                top: t * sy,
                width: (r - l) * sx,
                height: (btm - t) * sy,
                child: Semantics(
                  button: true,
                  label: ch.title,
                  excludeSemantics: true,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      splashColor: const Color(0x33C9A84A),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => TajweedBoardScreen(ch: ch))),
                    ),
                  ),
                ),
              );
            }

            const cols = [(37.0, 415.0), (440.0, 818.0), (843.0, 1221.0), (1245.0, 1623.0)];
            const rows = [(405.0, 930.0), (950.0, 1290.0), (1305.0, 1690.0), (1705.0, 2190.0)];
            // رقم الباب لكل بطاقة، صفاً صفاً من اليسار كما رُقّمت في اللوحة
            const map = [
              [1, 1, 2, 2],
              [3, 3, 5, 4],
              [6, 7, 7, 8],
              [9, 10, 11, 12],
            ];
            return Stack(children: [
              Positioned.fill(child: Image.asset('assets/tajweed/00_1.jpg', fit: BoxFit.fill)),
              for (var r = 0; r < 4; r++)
                for (var k = 0; k < 4; k++) card(cols[k].$1, rows[r].$1, cols[k].$2, rows[r].$2, map[r][k]),
            ]);
          }),
        ),
      ),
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
