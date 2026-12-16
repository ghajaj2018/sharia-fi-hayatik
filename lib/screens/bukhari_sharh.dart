import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config.dart';
import '../data/bukhari_sharh.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../widgets.dart';

/// ألوان ملفات الشيخ نفسها: أزرق العناوين، والأحمر، وأخضر المتن.
const _navy = Color(0xFF1B365D), _red = Color(0xFF7A1C24), _green = Color(0xFF0F3D2E), _ink = Color(0xFF1E242B);

Color _kindColor(BuildContext c, String k) {
  final x = k.endsWith('n')
      ? _navy
      : k.endsWith('r')
          ? _red
          : k.endsWith('g')
              ? _green
              : null;
  if (x == null) return Theme.of(c).brightness == Brightness.dark ? Colors.white.withValues(alpha: .92) : _ink;
  return SectionColors.text(c, x);
}

/// فقرة من الموسوعة بتنسيقها كما في ملف Word.
TextSpan bkSpan(BuildContext c, Object p, double size) => TextSpan(children: [
      for (final (t, k) in bkRuns(p))
        TextSpan(text: t, style: TextStyle(fontSize: size, height: 1.95, fontWeight: k.contains('b') ? FontWeight.w800 : FontWeight.w400, color: _kindColor(c, k))),
    ]);

bool _isHeading(Object p) {
  final r = bkRuns(p);
  return r.length == 1 && r.first.$2 == 'bn';
}

String _numsAr(List<int> n) => n.map((x) => digits(x, true)).join(' – ');

/// يفتح وحدة شرح (حديث أو باب) بعد التأكد من وجود كتابها في الهاتف، وإلا نزّله مع نسبة التقدّم.
Future<void> openBukhariUnit(BuildContext context, int book, int unit) async {
  if (!BukhariSharh.isLoaded(book) && !(await BukhariSharh.saved()).contains(book)) {
    if (!context.mounted) return;
    final ok = await _downloadDialog(context, [book]);
    if (ok != true || !context.mounted) return;
  }
  if (context.mounted) go(context, BukhariUnitScreen(book: book, unit: unit));
}

/// نافذة التنزيل: كتاب واحد أو الموسوعة كلها.
Future<bool?> _downloadDialog(BuildContext context, List<int> books) => showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DownloadDialog(books: books),
    );

class _DownloadDialog extends StatefulWidget {
  final List<int> books;
  const _DownloadDialog({required this.books});
  @override
  State<_DownloadDialog> createState() => _DownloadDialogState();
}

class _DownloadDialogState extends State<_DownloadDialog> {
  double p = 0;
  int i = 0;
  String? err;
  bool stop = false;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    setState(() => err = null);
    for (; i < widget.books.length; i++) {
      if (stop) break;
      try {
        p = 0;
        await BukhariSharh.load(widget.books[i], progress: (x) {
          if (mounted) setState(() => p = x);
        });
      } catch (e) {
        debugPrint('BUKHARI_DOWNLOAD_ERROR: $e');
        if (mounted) setState(() => err = '$e');
        return;
      }
    }
    if (mounted) Navigator.of(context).pop(!stop);
  }

  @override
  Widget build(BuildContext context) {
    final many = widget.books.length > 1;
    final b = BukhariSharh.book(widget.books[i.clamp(0, widget.books.length - 1)]);
    final net = err != null && (err!.contains('Socket') || err!.contains('host') || err!.contains('Timeout'));
    return AlertDialog(
      title: Text(many ? 'تنزيل الموسوعة كلها' : 'تنزيل الكتاب'),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(b?.title ?? '', style: const TextStyle(fontWeight: FontWeight.w800, color: _navy)),
        if (many) Text('${digits(i + 1, true)} من ${digits(widget.books.length, true)}'),
        const SizedBox(height: 10),
        if (err == null) LinearProgressIndicator(value: many ? (i + p) / widget.books.length : null),
        if (err != null)
          Text(net ? 'التنزيل يحتاج اتصالاً بالإنترنت، ثم يعمل الكتاب دونه.' : 'تعذّر التنزيل، حاول مرة أخرى.',
              style: const TextStyle(color: Colors.red)),
        const SizedBox(height: 6),
        const Text('يُنزَّل الكتاب مرة واحدة، ثم يُقرأ دون إنترنت.', style: TextStyle(fontSize: 12, color: Colors.black54)),
      ]),
      actions: [
        TextButton(
            onPressed: () {
              stop = true;
              Navigator.of(context).pop(false);
            },
            child: const Text('إلغاء')),
        if (err != null) FilledButton(onPressed: _run, child: const Text('أعد المحاولة')),
      ],
    );
  }
}

/// الشاشة الأولى: كتب الموسوعة، والبحث برقم الحديث أو بكلمة.
class BukhariHomeScreen extends StatefulWidget {
  const BukhariHomeScreen({super.key});
  @override
  State<BukhariHomeScreen> createState() => _BukhariHomeScreenState();
}

class _BukhariHomeScreenState extends State<BukhariHomeScreen> {
  List<BkBook>? books;
  Set<int> saved = {};
  final _q = TextEditingController();
  BkFound? found;
  bool searching = false;
  Timer? _t;
  int _seq = 0;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final b = await BukhariSharh.index();
    final s = await BukhariSharh.saved();
    if (mounted) setState(() => (books = b, saved = s));
  }

  @override
  void dispose() {
    _t?.cancel();
    _q.dispose();
    super.dispose();
  }

  void _search(String v) {
    _t?.cancel();
    _t = Timer(const Duration(milliseconds: 450), () async {
      final my = ++_seq;
      if (v.trim().isEmpty) {
        setState(() => (found = null, searching = false));
        return;
      }
      setState(() => searching = true);
      try {
        final r = await BukhariSharh.find(v);
        if (my == _seq && mounted) setState(() => found = r);
      } finally {
        if (my == _seq && mounted) setState(() => searching = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final b = books;
    return AppPage(title: 'موسوعة الشرح الإيماني', subtitle: 'لصحيح البخاري — ${BukhariSharh.by}', icon: Icons.menu_book_rounded, children: [
      TextField(
        controller: _q,
        textInputAction: TextInputAction.search,
        decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'ابحث برقم الحديث، أو بكلمة، أو بجزء من النص', border: OutlineInputBorder()),
        onChanged: _search,
        onSubmitted: _search,
      ),
      const SizedBox(height: 10),
      if (b == null) const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator())),
      if (searching) const Padding(padding: EdgeInsets.all(14), child: Center(child: CircularProgressIndicator())),
      if (b != null && found != null && !searching) ...[
        if (found!.heads.isEmpty && found!.sharh.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('لا نتائج', textAlign: TextAlign.center)),
        if (found!.heads.isNotEmpty) ...[
          Text('في الأحاديث والأبواب: ${digits(found!.heads.length, true)}${found!.heads.length >= 80 ? '+' : ''}',
              style: const TextStyle(fontWeight: FontWeight.w800, color: Color(Brand.goldText))),
          const SizedBox(height: 6),
          for (final h in found!.heads) BukhariHitTile(hit: h, book: b.firstWhere((x) => x.n == h.book)),
        ],
        if (found!.sharh.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('في نص الشرح: ${digits(found!.sharh.length, true)}${found!.sharh.length >= 80 ? '+' : ''}',
              style: const TextStyle(fontWeight: FontWeight.w800, color: Color(Brand.goldText))),
          const SizedBox(height: 6),
          for (final h in found!.sharh) BukhariHitTile(hit: h, book: b.firstWhere((x) => x.n == h.book)),
        ],
        if (found!.savedBooks < b.length - 1 && int.tryParse(toLatinDigits(_q.text.trim())) == null)
          Card(
            color: const Color(Brand.softGold),
            child: ListTile(
              leading: const Icon(Icons.info_outline_rounded, color: Color(Brand.goldText)),
              title: Text('البحث في نص الشرح يشمل الكتب المنزَّلة فقط (${digits(found!.savedBooks, true)} من ${digits(b.length - 1, true)}).',
                  style: const TextStyle(fontSize: 13.5)),
              subtitle: const Text('نزّل الموسوعة كلها ليشمل البحث شرحها كله.'),
              trailing: TextButton(
                onPressed: () async {
                  await _downloadDialog(context, [for (final x in b) if (!saved.contains(x.n)) x.n]);
                  await _refresh();
                  _search(_q.text);
                },
                child: const Text('تنزيل الكل'),
              ),
            ),
          ),
      ],
      if (b != null && found == null) ...[
        Row(children: [
          Expanded(
              child: Text('${digits(b.length - 1, true)} كتاباً · المنزَّل منها ${digits(saved.where((x) => x > 0).length, true)}',
                  style: const TextStyle(fontWeight: FontWeight.w700, color: Color(Brand.goldText)))),
          if (saved.length < b.length)
            TextButton.icon(
              onPressed: () async {
                await _downloadDialog(context, [for (final x in b) if (!saved.contains(x.n)) x.n]);
                _refresh();
              },
              icon: const Icon(Icons.download_for_offline_rounded),
              label: const Text('تنزيل الكل'),
            ),
        ]),
        const SizedBox(height: 6),
        for (final x in b)
          Card(
            color: x.n == 0 ? const Color(Brand.softGold) : null,
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: x.n == 0 ? const Color(Brand.gold) : const Color(Brand.green),
                foregroundColor: Colors.white,
                child: x.n == 0 ? const Icon(Icons.auto_awesome, size: 20) : Text(digits(x.n, true), style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
              title: Text(x.n == 0 ? 'مقدمة وتمهيد الموسوعة' : x.title, style: const TextStyle(fontWeight: FontWeight.w800, color: _navy)),
              subtitle: Text(x.n == 0 ? 'منهج الشرح وطريقته' : '${digits(x.hadiths, true)} حديثاً · ${digits(x.babs, true)} باباً',
                  style: const TextStyle(color: Color(Brand.goldText))),
              // زرّان لكل كتاب: «اقرأ» متصلاً، و«تحميل» للقراءة دون إنترنت (طلب المالك ١٣ ديسمبر)
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                  tooltip: 'اقرأ',
                  visualDensity: VisualDensity.compact,
                  onPressed: () async {
                    await openBukhariRead(context, x.n);
                    _refresh();
                  },
                  icon: const Icon(Icons.chrome_reader_mode_rounded, color: Color(Brand.green)),
                ),
                IconButton(
                  tooltip: saved.contains(x.n) ? 'محمَّل' : 'تحميل',
                  visualDensity: VisualDensity.compact,
                  onPressed: saved.contains(x.n)
                      ? () => toast(context, 'الكتاب محمَّل، ويُقرأ دون إنترنت')
                      : () async {
                          await _downloadDialog(context, [x.n]);
                          _refresh();
                        },
                  icon: Icon(saved.contains(x.n) ? Icons.offline_pin_rounded : Icons.download_rounded,
                      color: saved.contains(x.n) ? const Color(Brand.green) : Colors.grey.shade600),
                ),
              ]),
              onTap: () async {
                if (x.n == 0) {
                  await openBukhariUnit(context, 0, 0);
                } else {
                  go(context, BukhariBookScreen(book: x.n));
                }
                _refresh();
              },
            ),
          ),
      ],
    ]);
  }
}

class BukhariHitTile extends StatelessWidget {
  final BkHit hit;
  final BkBook book;
  const BukhariHitTile({required this.hit, required this.book});
  @override
  Widget build(BuildContext context) {
    final row = hit.unit < book.rows.length ? book.rows[hit.unit] : const BkRow('', [], '');
    return Card(
      margin: const EdgeInsets.only(bottom: 7),
      child: InkWell(
        onTap: () => openBukhariUnit(context, hit.book, hit.unit),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: row.isHadith ? _red : _navy, borderRadius: BorderRadius.circular(14)),
                child: Text(row.isHadith ? 'الحديث ${_numsAr(row.nums)}' : (book.n == 0 ? 'المقدمة' : 'باب'),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12.5)),
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(book.n == 0 ? 'مقدمة الموسوعة' : book.title, style: const TextStyle(fontSize: 12, color: Color(Brand.goldText), fontWeight: FontWeight.w700))),
              if (hit.inSharh) const Text('في الشرح', style: TextStyle(fontSize: 11.5, color: _green, fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 4),
            Text(hit.snippet.isNotEmpty ? hit.snippet : (row.isHadith ? '${row.snip}…' : row.bab), maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, height: 1.6)),
          ]),
        ),
      ),
    );
  }
}

class _UnitTile extends StatelessWidget {
  final BkRow row;
  final String? bookTitle;
  final VoidCallback onTap;
  const _UnitTile({required this.row, this.bookTitle, required this.onTap});
  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 7),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(children: [
              Container(
                constraints: const BoxConstraints(minWidth: 38),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: row.isHadith ? _red : _navy, borderRadius: BorderRadius.circular(16)),
                child: Text(row.isHadith ? _numsAr(row.nums) : 'باب', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (bookTitle != null) Text(bookTitle!, style: const TextStyle(fontSize: 11.5, color: Color(Brand.goldText), fontWeight: FontWeight.w700)),
                  if (row.bab.isNotEmpty && bookTitle != null) Text(row.bab, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, color: _navy, fontSize: 13)),
                  if (row.isHadith) Text('${row.snip}…', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, height: 1.6)),
                  if (!row.isHadith && bookTitle == null) const Text('شرح الباب', style: TextStyle(fontSize: 13.5, color: _red, fontWeight: FontWeight.w700)),
                ]),
              ),
            ]),
          ),
        ),
      );
}

/// فهرس الكتاب: الأبواب وتحت كل باب أحاديثه.
class BukhariBookScreen extends StatelessWidget {
  final int book;
  const BukhariBookScreen({super.key, required this.book});
  @override
  Widget build(BuildContext context) => FutureBuilder<List<BkBook>>(
        future: BukhariSharh.index(),
        builder: (context, snap) {
          final b = snap.data?.firstWhere((x) => x.n == book);
          return AppPage(title: b?.title ?? '…', subtitle: 'فهرس الأبواب والأحاديث', icon: Icons.list_alt_rounded, children: [
            if (b == null) const Center(child: CircularProgressIndicator()),
            if (b != null)
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: const Color(Brand.green), padding: const EdgeInsets.all(14)),
                onPressed: () => openBukhariRead(context, book),
                icon: const Icon(Icons.chrome_reader_mode_rounded),
                label: const Text('اقرأ الكتاب متصلاً'),
              ),
            if (b != null)
              for (var i = 0; i < b.rows.length; i++) ...[
                if (b.rows[i].bab.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 10, bottom: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: _navy.withValues(alpha: .07),
                      borderRadius: BorderRadius.circular(8),
                      border: const BorderDirectional(start: BorderSide(color: _navy, width: 4)),
                    ),
                    child: Text(b.rows[i].bab, style: TextStyle(fontWeight: FontWeight.w800, color: SectionColors.text(context, _navy), fontSize: 14.5, height: 1.7)),
                  ),
                _UnitTile(row: b.rows[i], onTap: () => openBukhariUnit(context, book, i)),
              ],
          ]);
        },
      );
}

/// الحديث (أو الباب) وشرح الشيخ تحته كما هو، مع التنقّل بين الوحدات.
class BukhariUnitScreen extends StatefulWidget {
  final int book, unit;
  const BukhariUnitScreen({super.key, required this.book, required this.unit});
  @override
  State<BukhariUnitScreen> createState() => _BukhariUnitScreenState();
}

class _BukhariUnitScreenState extends State<BukhariUnitScreen> {
  late int unit = widget.unit;
  List<BkUnit>? units;
  String? err;

  @override
  void initState() {
    super.initState();
    BukhariSharh.index().then((_) => BukhariSharh.load(widget.book)).then((u) {
      if (mounted) setState(() => units = u);
    }).catchError((Object e) {
      debugPrint('BUKHARI_OPEN_ERROR: $e');
      if (mounted) setState(() => err = '$e');
    });
  }

  @override
  Widget build(BuildContext context) {
    final b = BukhariSharh.book(widget.book);
    final u = units == null || unit >= units!.length ? null : units![unit];
    final row = b != null && unit < b.rows.length ? b.rows[unit] : null;
    final title = widget.book == 0
        ? 'مقدمة الموسوعة'
        : row != null && row.isHadith
            ? 'الحديث ${_numsAr(row.nums)}'
            : 'شرح الباب';
    String plain() => u == null ? '' : [...u.head, if (u.mark != null) u.mark!, ...u.sharh].map(bkText).join('\n');
    Widget nav() => Row(children: [
          if (unit > 0)
            OutlinedButton.icon(onPressed: () => setState(() => unit--), icon: const Icon(Icons.arrow_forward_rounded), label: const Text('السابق')),
          const Spacer(),
          IconButton(
            tooltip: 'نسخ',
            onPressed: () {
              Clipboard.setData(ClipboardData(text: '${plain()}\n\n[${BukhariSharh.title} — ${BukhariSharh.by}]'));
              toast(context, 'نُسخ النص');
            },
            icon: const Icon(Icons.copy_rounded),
          ),
          const Spacer(),
          if (units != null && unit < units!.length - 1)
            OutlinedButton.icon(onPressed: () => setState(() => unit++), icon: const Icon(Icons.arrow_back_rounded), label: const Text('التالي')),
        ]);
    return AppPage(title: title, subtitle: b?.title, icon: Icons.menu_book_rounded, children: [
      if (err != null) Padding(padding: const EdgeInsets.all(20), child: Text('تعذّر فتح الكتاب: $err', textAlign: TextAlign.center)),
      if (u == null && err == null) const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator())),
      if (u != null) ...[
        nav(),
        const SizedBox(height: 8),
        if (u.head.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFCFE0D8)),
            ),
            foregroundDecoration: const BoxDecoration(border: BorderDirectional(start: BorderSide(color: _green, width: 5))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final p in u.head)
                Padding(padding: const EdgeInsets.only(bottom: 4), child: SelectableText.rich(bkSpan(context, p, 18), textDirection: TextDirection.rtl)),
            ]),
          ),
        if (u.mark != null) Padding(padding: const EdgeInsets.only(top: 12, bottom: 2), child: SelectableText.rich(bkSpan(context, u.mark!, 19))),
        for (final p in u.sharh)
          Padding(
            padding: EdgeInsets.only(top: _isHeading(p) ? 10 : 2, bottom: 2),
            child: SelectableText.rich(bkSpan(context, p, _isHeading(p) ? 17.5 : 17), textAlign: TextAlign.justify, textDirection: TextDirection.rtl),
          ),
        const SizedBox(height: 12),
        nav(),
        const SizedBox(height: 6),
        Text('${BukhariSharh.title} — ${BukhariSharh.by}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Color(Brand.goldText))),
      ],
    ]);
  }
}

/// بطاقة الموسوعة: في الواجهة تحت الأقسام الأربعة، وفي أول قسم الأحاديث.
class BukhariCard extends StatelessWidget {
  const BukhariCard({super.key});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      button: true,
      label: BukhariSharh.title,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => go(context, const BukhariHomeScreen()),
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              gradient: dark ? null : const LinearGradient(colors: [Color(Brand.softGold), Color(Brand.card)]),
              color: dark ? Theme.of(context).cardColor : null,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(Brand.gold), width: 1.6),
            ),
            child: Row(children: [
              Image.asset('assets/art/isl_bukhari.png', width: 58, height: 58, filterQuality: FilterQuality.medium),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(BukhariSharh.title, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, height: 1.5, color: SectionColors.text(context, const Color(0xFF0B5560)))),
                  const Text('للشيخ وحيد بالي — في ٩٧ كتاباً', style: TextStyle(fontSize: 12, color: Color(Brand.goldText))),
                ]),
              ),
              const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Color(Brand.gold)),
            ]),
          ),
        ),
      ),
    );
  }
}

/// قراءة الكتاب متصلاً من أوله إلى آخره (طلب المالك ١٣ ديسمبر): الأبواب والأحاديث وشروحها متتابعة بالتمرير،
/// وتُبنى الفقرات عند ظهورها فقط، فيفتح أكبر كتاب (التفسير) بسرعة.
class BukhariReadScreen extends StatefulWidget {
  final int book;
  const BukhariReadScreen({super.key, required this.book});
  @override
  State<BukhariReadScreen> createState() => _BukhariReadScreenState();
}

class _BukhariReadScreenState extends State<BukhariReadScreen> {
  List<BkUnit>? units;
  String? err;

  @override
  void initState() {
    super.initState();
    BukhariSharh.index().then((_) => BukhariSharh.load(widget.book)).then((u) {
      if (mounted) setState(() => units = u);
    }).catchError((Object e) {
      debugPrint('BUKHARI_READ_ERROR: $e');
      if (mounted) setState(() => err = '$e');
    });
  }

  @override
  Widget build(BuildContext context) {
    final b = BukhariSharh.book(widget.book);
    final top = MediaQuery.paddingOf(context).top;
    // كل عنصر في القائمة: (نوع، فقرة): h رأس الوحدة، m علامة الشرح، s فقرة شرح، g فاصل بين الوحدات
    final items = <(String, Object?)>[];
    for (final u in units ?? const <BkUnit>[]) {
      for (final p in u.head) {
        items.add(('h', p));
      }
      if (u.mark != null) items.add(('m', u.mark));
      for (final p in u.sharh) {
        items.add(('s', p));
      }
      items.add(('g', null));
    }
    return Scaffold(
      body: CustomScrollView(slivers: [
        SliverToBoxAdapter(
          child: PageHeader(title: widget.book == 0 ? 'مقدمة الموسوعة' : (b?.title ?? ''), subtitle: 'قراءة الكتاب متصلاً', icon: Icons.chrome_reader_mode_rounded, topInset: top),
        ),
        if (err != null) SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.all(24), child: Text('تعذّر فتح الكتاب: $err', textAlign: TextAlign.center))),
        if (units == null && err == null) const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))),
        if (units != null)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
            sliver: SliverList.builder(
              itemCount: items.length + 1,
              itemBuilder: (context, i) {
                if (i == items.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 20),
                    child: Text('${BukhariSharh.title} — ${BukhariSharh.by}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Color(Brand.goldText))),
                  );
                }
                final (k, p) = items[i];
                if (k == 'g') return const Divider(height: 34, thickness: 1.2, color: Color(Brand.gold));
                final heading = _isHeading(p!);
                return Padding(
                  padding: EdgeInsets.only(top: heading || k == 'm' ? 10 : 2, bottom: 2),
                  child: Container(
                    padding: k == 'h' ? const EdgeInsets.symmetric(horizontal: 10, vertical: 2) : EdgeInsets.zero,
                    decoration: k == 'h' ? const BoxDecoration(border: BorderDirectional(start: BorderSide(color: _green, width: 4))) : null,
                    child: Text.rich(bkSpan(context, p, k == 'h' ? 18 : (k == 'm' ? 19 : 17)), textAlign: TextAlign.justify, textDirection: TextDirection.rtl),
                  ),
                );
              },
            ),
          ),
      ]),
    );
  }
}

/// يفتح القراءة المتصلة بعد التأكد من تنزيل الكتاب.
Future<void> openBukhariRead(BuildContext context, int book) async {
  if (!BukhariSharh.isLoaded(book) && !(await BukhariSharh.saved()).contains(book)) {
    if (!context.mounted) return;
    final ok = await _downloadDialog(context, [book]);
    if (ok != true || !context.mounted) return;
  }
  if (context.mounted) go(context, BukhariReadScreen(book: book));
}
