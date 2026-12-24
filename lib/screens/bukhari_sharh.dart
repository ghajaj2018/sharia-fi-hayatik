import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config.dart';
import '../data/bukhari_sharh.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../widgets.dart';
import '../logic/native.dart';
import '../logic/dawah_card.dart' show cardsEnabled, matnWords;
import 'dawah_cards.dart' show DawahCardScreen;

/// ألوان ملفات الشيخ نفسها: أزرق العناوين، والأحمر، وأخضر المتن.
const _navy = Color(0xFF1B365D), _red = Color(0xFF7A1C24), _green = Color(0xFF0F3D2E), _ink = Color(0xFF1E242B);
const _wordBlue = Color(0xFF1565C0);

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

/// تقرير الشيخ وحيد (١٩ ديسمبر): معاينة الفهرس تُقطع عند نهاية كلمة، لا في منتصفها.
String wordCut(String t) {
  final s = t.trimRight();
  final i = s.lastIndexOf(' ');
  return i > s.length * .5 ? s.substring(0, i) : s;
}

/// الأحاديث المقروءة في الموسوعة (علامة «مقروء» في الفهرس).
bool bkIsRead(AppState s, int book, int unit) => (s.prefs.getStringList('bk_read') ?? const []).contains('$book:$unit');
void bkMarkRead(AppState s, int book, int unit) {
  final l = s.prefs.getStringList('bk_read') ?? <String>[];
  if (!l.contains('$book:$unit')) s.prefs.setStringList('bk_read', [...l, '$book:$unit']);
}

/// يفتح وحدة شرح (حديث أو باب) بعد التأكد من وجود كتابها في الهاتف، وإلا نزّله مع نسبة التقدّم.
Future<void> openBukhariUnit(BuildContext context, int book, int unit) async {
  if (!BukhariSharh.isLoaded(book) && !(await BukhariSharh.saved()).contains(book)) {
    if (!context.mounted) return;
    final ok = await _downloadDialog(context, [book]);
    if (ok != true || !context.mounted) return;
  }
  if (context.mounted) await Navigator.of(context).push(MaterialPageRoute(builder: (_) => BukhariUnitScreen(book: book, unit: unit)));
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
  final bool read;
  const _UnitTile({required this.row, this.bookTitle, required this.onTap, this.read = false});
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
                  if (row.isHadith) Text('${wordCut(row.snip)}…', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, height: 1.6)),
                  if (!row.isHadith && bookTitle == null) const Text('شرح الباب', style: TextStyle(fontSize: 13.5, color: _red, fontWeight: FontWeight.w700)),
                ]),
              ),
              if (read)
                const Padding(
                  padding: EdgeInsetsDirectional.only(start: 6),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.check_circle_rounded, size: 18, color: Color(Brand.green)),
                    Text('مقروء', style: TextStyle(fontSize: 10.5, color: Color(Brand.green), fontWeight: FontWeight.w700)),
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
                _UnitTile(row: b.rows[i], read: bkIsRead(AppScope.of(context), book, i), onTap: () => openBukhariUnit(context, book, i).then((_) {
                  if (context.mounted) (context as Element).markNeedsBuild(); // علامة «مقروء» بعد الرجوع
                })),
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

/// تقرير الشيخ وحيد (١٩ ديسمبر) — شكل (١): «تبويبات + تحكم بالتشكيل»:
/// متن الحديث في بطاقة وفيها درجته، ثم شريط بعناصر الشرح، وكل عنصر قائمة تُفتح وتُطوى،
/// مع زر إظهار/إخفاء التشكيل وتكبير الخط وحفظ الحديث والمشاركة والنسخ المرن.
class _BkSection {
  final Object head; // فقرة العنوان بتنسيقها
  final String title; // العنوان كما في الشرح
  final String tab; // اسم مختصر للتبويب
  final List<Object> paras;
  _BkSection(this.head, this.title, this.tab, this.paras);
}

String _plainAr(String s) => s.replaceAll(RegExp(r'[\u064B-\u0652\u0670\u0640]'), '');

/// اسم التبويب المختصر من عنوان العنصر (بلا تأليف: من العنوان نفسه).
String _tabName(String heading) {
  final h = _plainAr(heading);
  if (h.contains('رسالة')) return 'رسالة للقلب';
  if (h.contains('معاني الكلمات')) return 'معاني الكلمات';
  if (h.contains('المعنى الإجمالي')) return 'المعنى الإجمالي';
  if (h.contains('الأحكام')) return 'الأحكام';
  if (h.contains('نطبق')) return 'التطبيق العملي';
  if (h.contains('موعظة')) return 'موعظة';
  final t = h.replaceFirst(RegExp(r'^[^:]*?(أولا|ثانيا|ثالثا|رابعا|خامسا|سادسا|سابعا|ثامنا|تاسعا|عاشرا)\s*:\s*'), '').replaceAll(':', '').trim();
  return t.length > 22 ? '${wordCut(t.substring(0, 22))}…' : t;
}

/// يقسم الشرح إلى عناصره، ويستخرج «درجة الحديث» لترتفع إلى بطاقة المتن.
(List<Object> intro, List<_BkSection> secs, String? grade) _splitSharh(List<Object> sharh) {
  final intro = <Object>[];
  final secs = <_BkSection>[];
  String? grade;
  for (final p in sharh) {
    final t = _plainAr(bkText(p)).trim();
    if (t.contains('درجة الحديث')) {
      // «سابعاً: درجة الحديث: رواه البخاري.» ← ما بعد النقطتين الأخيرتين كما هو
      final raw = bkText(p).trim();
      final at = raw.lastIndexOf(':');
      final g = (at >= 0 && at < raw.length - 1 ? raw.substring(at + 1) : raw).trim();
      grade = g.isEmpty ? raw : g;
      continue;
    }
    if (_isHeading(p)) {
      secs.add(_BkSection(p, bkText(p).trim(), _tabName(bkText(p)), []));
    } else if (secs.isEmpty) {
      intro.add(p);
    } else {
      secs.last.paras.add(p);
    }
  }
  return (intro, secs, grade);
}

class _BukhariUnitScreenState extends State<BukhariUnitScreen> {
  late int unit = widget.unit;
  List<BkUnit>? units;
  String? err;
  int _open = 0; // العنصر المفتوح
  final _keys = <GlobalKey>[];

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

  void _go(int d) => setState(() {
        unit += d;
        _open = 0;
      });

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final b = BukhariSharh.book(widget.book);
    final u = units == null || unit >= units!.length ? null : units![unit];
    final row = b != null && unit < b.rows.length ? b.rows[unit] : null;
    final isHadith = row != null && row.isHadith;
    final title = widget.book == 0
        ? 'مقدمة الموسوعة'
        : isHadith
            ? 'الحديث ${_numsAr(row!.nums)}'
            : 'شرح الباب';
    if (u != null) bkMarkRead(s, widget.book, unit);
    // التفضيلات: التشكيل وحجم الخط
    final tashkeel = s.prefs.getBool('bk_tashkeel') ?? true;
    final fs = s.prefs.getDouble('bk_fs') ?? 19.0; // البند ٤: الخط أكبر
    String shown(String t) => tashkeel ? t : _plainAr(t);
    // ملاحظة الشيخ وحيد (٢٣ ديسمبر، اعتمدها المالك ٢٤ ديسمبر ٦:٢٨ ص): الكلمة المشروحة في «معاني الكلمات» بالأزرق وبخط أكبر بدل الأحمر
    TextSpan span(Object p, double size, {String tab = ''}) => TextSpan(children: [
          for (final (t, k) in bkRuns(p))
            TextSpan(
              text: shown(t),
              style: TextStyle(
                fontSize: tab == 'معاني الكلمات' && k.endsWith('r') ? size + 2 : size,
                height: 1.95,
                // البند ٤ (اعتمده المالك ٢٤ ديسمبر ٦:٢٩ ص): نص الشرح أسود عريض واضح
                fontWeight: k.contains('b') ? FontWeight.w800 : FontWeight.w700,
                color: tab == 'معاني الكلمات' && k.endsWith('r')
                    ? SectionColors.text(context, _wordBlue)
                    : k.isEmpty && Theme.of(context).brightness != Brightness.dark
                        ? Colors.black
                        : _kindColor(context, k),
              ),
            ),
        ]);
    final split = u == null ? null : _splitSharh(u.sharh);
    final secs = split?.$2 ?? const <_BkSection>[];
    while (_keys.length < secs.length) {
      _keys.add(GlobalKey());
    }
    final favRef = isHadith ? 'bk:${widget.book}:$unit:${row!.nums.join('-')}' : null;
    final cite = '[${BukhariSharh.title} — ${BukhariSharh.by} • تطبيق الشريعة في حياتك]';
    String txt(Iterable<Object> ps, bool withT) => ps.map((p) => withT ? bkText(p) : _plainAr(bkText(p))).join('\n');
    String matn(bool withT) => u == null ? '' : txt(u.head, withT);
    String all(bool withT) => u == null ? '' : txt([...u.head, if (u.mark != null) u.mark!, ...u.sharh], withT);
    void copy(String t, String what) {
      Clipboard.setData(ClipboardData(text: '$t\n\n$cite'));
      toast(context, 'نُسخ $what');
    }

    // النسخ المرن (تقرير الشيخ وحيد): المتن وحده، أو عنصر من الشرح، أو المادة كاملة بالتشكيل أو بدونه
    void copyMenu() => showModalBottomSheet<void>(
          context: context,
          showDragHandle: true,
          builder: (c) => SafeArea(
            child: ListView(shrinkWrap: true, children: [
              const Padding(padding: EdgeInsets.fromLTRB(16, 0, 16, 8), child: Text('ماذا تريد أن تنسخ؟', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
              if (u != null && u.head.isNotEmpty)
                ListTile(leading: const Icon(Icons.format_quote_rounded), title: const Text('نسخ متن الحديث فقط'), onTap: () {
                  Navigator.pop(c);
                  copy(matn(tashkeel), 'متن الحديث');
                }),
              for (final x in secs)
                ListTile(dense: true, leading: const Icon(Icons.subdirectory_arrow_left_rounded), title: Text('نسخ: ${x.tab}'), onTap: () {
                  Navigator.pop(c);
                  copy('${x.title}\n${txt(x.paras, tashkeel)}', x.tab);
                }),
              ListTile(leading: const Icon(Icons.copy_all_rounded), title: const Text('نسخ المادة كاملة بالتشكيل'), onTap: () {
                Navigator.pop(c);
                copy(all(true), 'المادة كاملة بالتشكيل');
              }),
              ListTile(leading: const Icon(Icons.text_fields_rounded), title: const Text('نسخ المادة كاملة بدون تشكيل'), onTap: () {
                Navigator.pop(c);
                copy(all(false), 'المادة كاملة بدون تشكيل');
              }),
            ]),
          ),
        );

    Widget nav() => Row(children: [
          if (unit > 0) OutlinedButton.icon(onPressed: () => _go(-1), icon: const Icon(Icons.arrow_forward_rounded), label: const Text('السابق')),
          const Spacer(),
          if (units != null && unit < units!.length - 1) OutlinedButton.icon(onPressed: () => _go(1), icon: const Icon(Icons.arrow_back_rounded), label: const Text('التالي')),
        ]);

    // تقرير المتابعة (٢١ ديسمبر) — «تخفيف الازدحام البصري»: شريط هادئ من أربعة أزرار بدل الأزرار الكثيرة،
    // و«الخط والتشكيل» تفتح لوحة صغيرة، و«المزيد» فيه النسخ بأنواعه.
    Widget tbtn(String label, IconData icon, VoidCallback onTap, {bool on = false}) => Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, size: 22, color: const Color(Brand.green)),
                const SizedBox(height: 2),
                Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: on ? FontWeight.w800 : FontWeight.w600, color: const Color(Brand.green))),
              ]),
            ),
          ),
        );

    void fontSheet() => showModalBottomSheet<void>(
          context: context,
          showDragHandle: true,
          builder: (c) => StatefulBuilder(builder: (c, set) {
            final t = s.prefs.getBool('bk_tashkeel') ?? true;
            final f = s.prefs.getDouble('bk_fs') ?? 19.0;
            void fsTo(double v) {
              s.prefs.setDouble('bk_fs', v.clamp(16, 23));
              set(() {});
              setState(() {});
            }

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('الخط والتشكيل', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  SwitchListTile(
                    title: const Text('إظهار التشكيل'),
                    value: t,
                    onChanged: (v) {
                      s.prefs.setBool('bk_tashkeel', v);
                      set(() {});
                      setState(() {});
                    },
                  ),
                  Row(children: [
                    const Expanded(child: Text('حجم الخط')),
                    IconButton(tooltip: 'تصغير الخط', onPressed: f <= 16 ? null : () => fsTo(f - 1), icon: const Icon(Icons.remove_circle_outline_rounded)),
                    Text(digits(f.round(), true), style: const TextStyle(fontWeight: FontWeight.w800)),
                    IconButton(tooltip: 'تكبير الخط', onPressed: f >= 23 ? null : () => fsTo(f + 1), icon: const Icon(Icons.add_circle_outline_rounded)),
                  ]),
                ]),
              ),
            );
          }),
        );

    void shareSheet() => showModalBottomSheet<void>(
          context: context,
          showDragHandle: true,
          builder: (c) => SafeArea(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('مشاركة', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              // «مشاركة كصورة» (تقرير المتابعة، التوصية ١) تظهر حين تُفتح البطاقات بالخط المعتمد
              if (cardsEnabled && isHadith && matnWords(matn(true)) != null)
                ListTile(leading: const Icon(Icons.image_rounded, color: Color(0xFF11751A)), title: const Text('مشاركة كصورة'), subtitle: const Text('بطاقة فيها الحديث وتخريجه واسم التطبيق'), onTap: () {
                  Navigator.pop(c);
                  go(context, DawahCardScreen(words: matnWords(matn(true))!, source: 'صحيح البخاري ${_numsAr(row!.nums)}'));
                }),
              ListTile(leading: const Icon(Icons.short_text_rounded), title: const Text('مشاركة كنص'), onTap: () {
                Navigator.pop(c);
                final t = isHadith ? matn(tashkeel) : all(tashkeel);
                NativeBridge.shareText('$t\n\n$cite');
              }),
            ]),
          ),
        );

    final fav = favRef != null && s.isFav(favRef);
    final tools = Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0x1F2E7D5B))),
      child: Row(children: [
        tbtn('الخط والتشكيل', Icons.text_fields_rounded, fontSheet),
        if (favRef != null)
          tbtn(fav ? 'محفوظ' : 'حفظ', fav ? Icons.favorite_rounded : Icons.favorite_border_rounded, () {
            final added = s.toggleFav(favRef);
            toast(context, added ? 'حُفظ في «المفضلة»' : 'أُزيل من «المفضلة»');
          }, on: fav),
        tbtn('مشاركة', Icons.share_rounded, shareSheet),
        tbtn('المزيد', Icons.more_horiz_rounded, copyMenu),
      ]),
    );

    return AppPage(title: title, subtitle: b?.title, icon: Icons.menu_book_rounded, children: [
      if (err != null) Padding(padding: const EdgeInsets.all(20), child: Text('تعذّر فتح الكتاب: $err', textAlign: TextAlign.center)),
      if (u == null && err == null) const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator())),
      if (u != null) ...[
        nav(),
        const SizedBox(height: 6),
        tools,
        const SizedBox(height: 4),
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
              for (final p in u.head) Padding(padding: const EdgeInsets.only(bottom: 4), child: SelectableText.rich(span(p, fs + 1), textDirection: TextDirection.rtl)),
              if (split!.$3 != null || isHadith)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(children: [
                    // درجة الحديث كما في شرح الشيخ، مرفوعة إلى بطاقة المتن (تقرير الشيخ وحيد)
                    Flexible(
                      child: Semantics(
                        container: true,
                        child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(color: const Color(0x1F2E7D5B), borderRadius: BorderRadius.circular(14)),
                        child: Text(
                          [if (split!.$3 != null) 'درجة الحديث: ${shown(split!.$3!)}', if (isHadith && split!.$3 == null) 'صحيح البخاري', if (isHadith) '(${_numsAr(row!.nums)})'].join(' '),
                          style: const TextStyle(fontWeight: FontWeight.w800, color: Color(Brand.green), fontSize: 13.5),
                        ),
                      ),
                      ),
                    ),

                  ]),
                ),
            ]),
          ),
        if (u.mark != null) Padding(padding: const EdgeInsets.only(top: 12, bottom: 2), child: SelectableText.rich(span(u.mark!, fs + 2))),
        for (final p in split!.$1)
          Padding(padding: const EdgeInsets.only(top: 2, bottom: 2), child: SelectableText.rich(span(p, fs), textAlign: TextAlign.justify, textDirection: TextDirection.rtl)),
        if (secs.length > 1)
          // أمر المالك (٢٤ ديسمبر ٨:٣٩ ص: «اجعل الثلاثة فوق الثلاثة ويكون ظاهرين») وملاحظة الشيخ وحيد: عناصر الشرح كلها ظاهرة مربعاتٍ، ثلاثة فوق وثلاثة تحت، يختار منها القارئ
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: LayoutBuilder(builder: (context, c) {
              final w = (c.maxWidth - 16) / 3;
              return Wrap(spacing: 8, runSpacing: 8, children: [
                for (var i = 0; i < secs.length; i++)
                  SizedBox(
                    width: w,
                    child: Material(
                      color: _open == i ? const Color(0xFFB5651D) : Theme.of(context).cardColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: _open == i ? const Color(0xFFB5651D) : const Color(0xFFD9C48A), width: 1.6),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          setState(() => _open = i);
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            final c = _keys[i].currentContext;
                            if (c != null) Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 300), alignment: .12);
                          });
                        },
                        child: Container(
                          height: 54,
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text(
                            secs[i].tab,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, height: 1.3, color: _open == i ? Colors.white : const Color(Brand.green)),
                          ),
                        ),
                      ),
                    ),
                  ),
              ]);
            }),
          ),
        // العناصر قوائم تُفتح وتُطوى (Accordion)
        Column(children: [
          for (var i = 0; i < secs.length; i++)
            Container(
              key: _keys[i],
              margin: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _open == i ? const Color(0xFFB5651D) : const Color(0xFFD9DED9), width: _open == i ? 1.6 : 1),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setState(() => _open = _open == i ? -1 : i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Row(children: [
                      Expanded(child: Text.rich(span(secs[i].head, fs))),
                      Icon(_open == i ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: const Color(Brand.green)),
                    ]),
                  ),
                ),
                if (_open == i)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      for (final p in secs[i].paras)
                        Padding(padding: const EdgeInsets.only(bottom: 2), child: SelectableText.rich(span(p, fs, tab: secs[i].tab), textAlign: TextAlign.justify, textDirection: TextDirection.rtl)),
                      if (i < secs.length - 1)
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: TextButton(
                            onPressed: () {
                              setState(() => _open = i + 1);
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                final c = _keys[i + 1].currentContext;
                                if (c != null) Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 300), alignment: .12);
                              });
                            },
                            child: Text('التالي: ${secs[i + 1].tab} ←'),
                          ),
                        ),
                    ]),
                  ),
              ]),
            ),
        ]),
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
