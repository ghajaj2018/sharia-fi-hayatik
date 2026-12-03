import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config.dart';
import '../util/arabic.dart';
import '../widgets.dart';
import 'books.dart';

/// فهرس كتاب من كتب الشيخ وحيد (assets/books/index/NN.json):
/// «صحيح الآداب الإسلامية» بأبوابه، و«بداية المتفقه» بكتبه وأبوابه الفقهية.
/// الضغط على أي كتاب أو باب يفتح الكتاب على أول صفحته مباشرة.
class BookIndexScreen extends StatefulWidget {
  final String id;
  const BookIndexScreen({super.key, required this.id});
  @override
  State<BookIndexScreen> createState() => _BookIndexScreenState();
}

class _IndexItem {
  final String title, kind; // i مقدمة، b كتاب/باب رئيسي، a باب فرعي
  final int page;
  final int? n;
  const _IndexItem(this.title, this.kind, this.page, this.n);
}

class _BookIndexScreenState extends State<BookIndexScreen> {
  WaheedBook? _book;
  List<_IndexItem> _items = const [];
  String _title = '', _note = '', _q = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final j = jsonDecode(await rootBundle.loadString('assets/books/index/${widget.id}.json')) as Map<String, dynamic>;
      final all = await WaheedBook.all();
      setState(() {
        _title = '${j['title']}';
        _note = '${j['note'] ?? ''}';
        _items = [for (final x in j['items'] as List) _IndexItem('${x['t']}', '${x['k']}', x['p'] as int, x['n'] as int?)];
        final m = all.where((b) => b.id == widget.id);
        _book = m.isEmpty ? null : m.first;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _open(int page) {
    final b = _book;
    if (b == null) return;
    Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(builder: (_) => BookReaderScreen(book: b, page: page)));
  }

  @override
  Widget build(BuildContext context) {
    final nq = normalizeArabic(_q);
    final hint = Theme.of(context).hintColor;
    final dark = Theme.of(context).brightness == Brightness.dark;
    // عند البحث: يظهر الباب المطابق مع كتابه
    final shown = <_IndexItem>[];
    if (nq.isEmpty) {
      shown.addAll(_items);
    } else {
      _IndexItem? parent;
      for (final it in _items) {
        if (it.kind == 'b') parent = it;
        if (normalizeArabic(it.title).contains(nq)) {
          if (it.kind == 'a' && parent != null && !shown.contains(parent)) shown.add(parent);
          if (!shown.contains(it)) shown.add(it);
        }
      }
    }
    final hasSub = _items.any((e) => e.kind == 'a');
    return AppPage(
      title: _title.isEmpty ? 'الفهرس' : _title,
      subtitle: _note,
      icon: Icons.format_list_bulleted_rounded,
      children: [
        if (_loading) const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator())),
        if (!_loading) ...[
          TextField(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: hasSub ? 'ابحث عن كتاب أو باب… مثل: الزكاة' : 'ابحث عن باب… مثل: النوم',
              border: const OutlineInputBorder(),
            ),
            onChanged: (v) => setState(() => _q = v),
          ),
          const SizedBox(height: 10),
          if (_book != null)
            OutlinedButton.icon(onPressed: () => _open(1), icon: const Icon(Icons.auto_stories_rounded), label: const Text('افتح الكتاب من أوله')),
          const SizedBox(height: 8),
          if (shown.isEmpty) Padding(padding: const EdgeInsets.all(20), child: Text('لا يوجد باب بهذا الاسم', textAlign: TextAlign.center, style: TextStyle(color: hint))),
          for (final it in shown)
            if (it.kind == 'a')
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 22, bottom: 4),
                child: Material(
                  color: dark ? const Color(0x14FFFFFF) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _open(it.page),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                      child: Row(children: [
                        const Icon(Icons.subdirectory_arrow_left_rounded, size: 18, color: Color(Brand.gold)),
                        const SizedBox(width: 8),
                        Expanded(child: Text(it.title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600))),
                        Text('ص ${digits(it.page, true)}', style: TextStyle(color: hint, fontSize: 12.5)),
                      ]),
                    ),
                  ),
                ),
              )
            else
              Padding(
                padding: EdgeInsets.only(top: it.kind == 'b' ? 8 : 2, bottom: 4),
                child: Material(
                  color: it.kind == 'b' ? const Color(0xFF0E5A32) : (dark ? const Color(0x22FFFFFF) : const Color(0xFFF3EBDD)),
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => _open(it.page),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                      child: Row(children: [
                        if (it.n != null)
                          Container(
                            width: 30,
                            height: 30,
                            margin: const EdgeInsetsDirectional.only(end: 10),
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(color: Color(Brand.goldLight), shape: BoxShape.circle),
                            child: Text(digits(it.n!, true), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(Brand.brownDeep))),
                          )
                        else
                          Padding(
                            padding: const EdgeInsetsDirectional.only(end: 10),
                            child: Icon(it.kind == 'b' ? Icons.menu_book_rounded : Icons.info_outline_rounded, color: it.kind == 'b' ? const Color(Brand.goldLight) : hint),
                          ),
                        Expanded(
                          child: Text(it.title,
                              style: TextStyle(fontSize: it.kind == 'b' ? 17 : 15, fontWeight: FontWeight.w800, color: it.kind == 'b' ? Colors.white : null)),
                        ),
                        Text('ص ${digits(it.page, true)}', style: TextStyle(color: it.kind == 'b' ? const Color(0xCCFFFFFF) : hint, fontSize: 12.5)),
                      ]),
                    ),
                  ),
                ),
              ),
        ],
      ],
    );
  }
}
