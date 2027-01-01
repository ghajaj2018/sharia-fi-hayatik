import 'dart:convert';
import 'package:flutter/material.dart';
import 'interactive_book.dart';
import 'package:flutter/services.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config.dart';
import '../logic/downloads.dart';
import 'waheed_channels.dart';
import '../util/arabic.dart';
import '../widgets.dart';

/// كتاب من كتب الشيخ وحيد بالي (من assets/books/waheed.json).
class WaheedBook {
  final String id, title, desc, author;
  final int pages, size;
  final int? series; // رقمه في «سلسلة البدايات في طلب العلم»
  const WaheedBook(this.id, this.title, this.desc, this.author, this.pages, this.size, [this.series]);
  factory WaheedBook.fromJson(Map<String, dynamic> j) =>
      WaheedBook('${j['id']}', '${j['title']}', '${j['desc'] ?? ''}', '${j['author'] ?? ''}', j['pages'] as int, j['size'] as int, j['series'] as int?);
  String get cover => 'assets/books/$id.jpg';
  String get sizeAr => '${digits((size / 1048576).toStringAsFixed(size > 10 * 1048576 ? 0 : 1), true)} ميجابايت';

  static List<WaheedBook>? _all;
  static Future<List<WaheedBook>> all() async =>
      _all ??= [for (final j in jsonDecode(await rootBundle.loadString('assets/books/waheed.json')) as List) WaheedBook.fromJson(j as Map<String, dynamic>)];
}

/// «كتب الشيخ وحيد بالي»: أغلفة الكتب، والضغط على الكتاب يفتحه (ويُحمَّل أول مرة ثم يبقى دون إنترنت).
class WaheedBooksScreen extends StatefulWidget {
  const WaheedBooksScreen({super.key});
  @override
  State<WaheedBooksScreen> createState() => _WaheedBooksScreenState();
}

class _WaheedBooksScreenState extends State<WaheedBooksScreen> {
  List<WaheedBook> _books = [];
  Set<String> _have = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final b = await WaheedBook.all();
    final have = <String>{};
    for (final x in b) {
      if (await Downloads.bookPath(x.id) != null) have.add(x.id);
    }
    if (mounted) setState(() => (_books = b, _have = have));
  }

  Widget _grid(List<WaheedBook> books) => LayoutBuilder(builder: (context, c) {
        final cols = c.maxWidth > 600 ? 4 : 2;
        final w = (c.maxWidth - (cols - 1) * 12) / cols;
        return Wrap(spacing: 12, runSpacing: 14, children: [
          for (final b in books)
            SizedBox(
              width: w,
              child: Semantics(
                button: true,
                label: b.title,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () async {
                    // طلب الشيخ وحيد (١ يناير ٢٠٢٧ ١١:١٩ ص): «تم تحويل كتاب بداية المتفقه إلى كتاب تفاعلي مع ذكر الأدلة على كل نقطة…
                    // أستأذنك تضعه مكان الكتاب العادي وتحذف العادي» — «بداية المتفقه» يفتح النسخة التفاعلية بأدلتها
                    await Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(builder: (_) => b.id == '01' ? bidayaInteractive : BookReaderScreen(book: b)));
                    _load();
                  },
                  child: ExcludeSemantics(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      AspectRatio(
                        aspectRatio: .7,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(Brand.goldLight), width: 1.5),
                            boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 3))],
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Stack(fit: StackFit.expand, children: [
                            Image.asset(b.cover, fit: BoxFit.cover),
                            if (b.series != null)
                              PositionedDirectional(
                                bottom: 6,
                                end: 6,
                                child: CircleAvatar(
                                    radius: 13,
                                    backgroundColor: const Color(Brand.brown),
                                    child: Text(digits(b.series!, true), style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800))),
                              ),
                            if (_have.contains(b.id))
                              const PositionedDirectional(
                                top: 6,
                                start: 6,
                                child: CircleAvatar(radius: 13, backgroundColor: Color(Brand.green), child: Icon(Icons.offline_pin_rounded, size: 17, color: Colors.white)),
                              ),
                          ]),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(b.title, textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, height: 1.35)),
                      Text(b.author, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
                      Text('${digits(b.pages, true)} صفحة · ${b.sizeAr}',
                          textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, color: Theme.of(context).hintColor)),
                    ]),
                  ),
                ),
              ),
            ),
        ]);
      });

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'كتب الشيخ وحيد بالي',
      icon: Icons.menu_book_rounded,
      subtitle: '${digits(_books.length, true)} كتاباً · اضغط الكتاب لقراءته، ويُحمَّل مرة واحدة ثم يُقرأ دون إنترنت',
      children: [
        // أمر المالك (٢٦ ديسمبر ٧:٥٦ ص): زر «قنوات الشيخ» الرسمية
        const WaheedChannelsButton(),
        SectionTitle('سلسلة البدايات في طلب العلم (${digits(_books.where((b) => b.series != null).length, true)} كتاباً)'),
        _grid([..._books.where((b) => b.series != null)]..sort((a, b) => a.series!.compareTo(b.series!))),
        SectionTitle('كتب أخرى للشيخ'),
        _grid(_books.where((b) => b.series == null).toList()),
      ],
    );
  }
}

/// قارئ الكتاب: صفحات الكتاب كما هي، مع رقم الصفحة، والانتقال إلى صفحة، وحفظ موضع القراءة.
class BookReaderScreen extends StatefulWidget {
  final WaheedBook book;
  /// يفتح على هذه الصفحة (من فهرس الكتاب)، وإلا فعلى آخر صفحة قرأها.
  final int? page;
  const BookReaderScreen({super.key, required this.book, this.page});
  @override
  State<BookReaderScreen> createState() => _BookReaderScreenState();
}

class _BookReaderScreenState extends State<BookReaderScreen> {
  final d = Downloads.instance;
  final _c = PdfViewerController();
  String? _path;
  bool _failed = false, _checked = false;
  int _page = 1, _start = 1;

  String get _key => 'book_page_${widget.book.id}';

  @override
  void initState() {
    super.initState();
    d.addListener(_tick);
    _open();
  }

  @override
  void dispose() {
    d.removeListener(_tick);
    super.dispose();
  }

  void _tick() {
    if (mounted) setState(() {});
  }

  Future<void> _open() async {
    final prefs = await SharedPreferences.getInstance();
    _start = widget.page ?? prefs.getInt(_key) ?? 1;
    _page = _start;
    var p = await Downloads.bookPath(widget.book.id);
    if (mounted) setState(() => (_path = p, _checked = true));
    if (p != null) return;
    if (d.busy) {
      if (mounted) setState(() => _failed = true);
      return;
    }
    final ok = await d.book(widget.book.id, widget.book.title);
    p = await Downloads.bookPath(widget.book.id);
    if (mounted) setState(() => (_path = p, _failed = !ok || p == null));
  }

  Future<void> _savePage(int p) async {
    _page = p;
    (await SharedPreferences.getInstance()).setInt(_key, p);
    if (mounted) setState(() {});
  }

  Future<void> _goTo() async {
    final t = TextEditingController();
    final n = await showDialog<int>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('انتقل إلى صفحة'),
        content: TextField(
          controller: t,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: 'الصفحة (${digits(1, true)}–${digits(widget.book.pages, true)})'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(c, int.tryParse(toLatinDigits(t.text.trim()))), child: const Text('انتقل')),
        ],
      ),
    );
    if (n != null && n >= 1 && n <= widget.book.pages && _c.isReady) await _c.goToPage(pageNumber: n);
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.book;
    final top = MediaQuery.paddingOf(context).top;
    final loading = _path == null && !_failed;
    final mine = d.key == 'book:${b.id}';
    return Scaffold(
      body: Column(children: [
        PageHeader(
          title: b.title,
          subtitle: _path != null ? 'صفحة ${digits(_page, true)} من ${digits(b.pages, true)} · ${b.author}' : b.author,
          icon: Icons.menu_book_rounded,
          topInset: top,
        ),
        Expanded(
          child: _path != null
              ? Directionality(
                  textDirection: TextDirection.ltr,
                  child: PdfViewer.file(
                    _path!,
                    controller: _c,
                    initialPageNumber: _start,
                    params: PdfViewerParams(
                      backgroundColor: const Color(0xFFEDE6D6),
                      onPageChanged: (p) {
                        if (p != null) _savePage(p);
                      },
                    ),
                  ),
                )
              : Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.asset(b.cover, height: 180)),
                      const SizedBox(height: 16),
                      if (loading && _checked) ...[
                        Text('جارٍ تحميل الكتاب (${b.sizeAr}) مرة واحدة، ثم يُقرأ دون إنترنت', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 12),
                        LinearProgressIndicator(value: mine && d.total > 0 ? d.done / d.total : null, minHeight: 8),
                        const SizedBox(height: 6),
                        if (mine && d.total > 0)
                          Text('${digits((d.done / 1048576).toStringAsFixed(1), true)} من ${digits((d.total / 1048576).toStringAsFixed(1), true)} ميجابايت'),
                        if (mine && d.retries > 0)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text('الشبكة ضعيفة: يُستكمل التحميل من حيث توقّف${d.server == 1 ? ' من الخادم الاحتياطي' : ''} (محاولة ${digits(d.retries + 1, true)})',
                                textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13)),
                          ),
                        TextButton.icon(onPressed: d.cancel, icon: const Icon(Icons.stop_circle_outlined), label: const Text('إيقاف (ويُستكمل لاحقاً)')),
                      ] else if (_failed) ...[
                        Text(d.busy && !mine ? 'يوجد تحميل آخر جارٍ؛ انتظر حتى ينتهي ثم افتح الكتاب.' : 'تعذّر تحميل الكتاب. تأكد من الاتصال بالإنترنت ثم أعد المحاولة.',
                            textAlign: TextAlign.center),
                        const SizedBox(height: 10),
                        FilledButton.icon(
                          onPressed: () {
                            setState(() => _failed = false);
                            _open();
                          },
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('إعادة المحاولة'),
                        ),
                      ] else
                        const CircularProgressIndicator(),
                    ]),
                  ),
                ),
        ),
      ]),
      floatingActionButton: _path == null
          ? null
          : FloatingActionButton.extended(
              onPressed: _goTo,
              backgroundColor: const Color(Brand.green),
              foregroundColor: Colors.white,
              icon: const Icon(Icons.find_in_page_rounded),
              label: const Text('انتقل إلى صفحة'),
            ),
    );
  }
}
