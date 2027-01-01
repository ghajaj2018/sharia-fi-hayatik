import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config.dart';
import '../logic/turath.dart';
import '../widgets.dart';

/// شاشة «بحث في كتب التراث» — بحث إسلامي موثَّق في مكتبة «قاف» (أمر الشيخ وحيد ١٤ ديسمبر ٢٠٢٦،
/// والأيقونة: النموذج الأول الأخضر الذي اختاره المالك ١١:٤٤ ص).
class TurathSearchScreen extends StatefulWidget {
  final String? initial;
  const TurathSearchScreen({super.key, this.initial});
  @override
  State<TurathSearchScreen> createState() => _TurathSearchScreenState();
}

class _TurathSearchScreenState extends State<TurathSearchScreen> {
  static const title = 'بحث في كتب التراث';
  static const _examples = ['الصبر عند المصيبة', 'فضل طلب العلم', 'بر الوالدين'];
  final _c = TextEditingController();
  bool _busy = false;
  String _asked = '';
  TurathResult? _r;

  @override
  void initState() {
    super.initState();
    if ((widget.initial ?? '').isNotEmpty) {
      _c.text = widget.initial!;
      WidgetsBinding.instance.addPostFrameCallback((_) => _go());
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _go([String? text]) async {
    if (text != null) _c.text = text;
    final q = _c.text.trim();
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() => (_busy = true, _asked = q));
    final r = await TurathSearch.search(q);
    if (!mounted) return;
    setState(() => (_busy = false, _r = r));
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final hint = Theme.of(context).hintColor;
    final r = _r;
    return Scaffold(
      body: Column(children: [
        PageHeader(title: title, subtitle: 'بحث إسلامي موثَّق — نصوص أمهات كتب التراث كما هي', icon: Icons.local_library_rounded, topInset: top),
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(14, 12, 14, 40), children: [
            TextField(
              controller: _c,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(hintText: 'اكتب كلمة أو مسألة، مثل: الصبر عند المصيبة', border: OutlineInputBorder()),
              onSubmitted: (_) => _go(),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _busy ? null : () => _go(),
              icon: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.search_rounded),
              label: Text(_busy ? 'أبحث في كتب التراث…' : 'ابحث في كتب التراث'),
            ),
            const SizedBox(height: 10),
            // تنبيه ثابت (موافقة الشيخ): نصوص كما وردت، لا جواب ولا فتوى، ولا تُخلط بمكتبة التطبيق
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: const Color(Brand.softGold), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(Brand.goldLight))),
              // نصّ التنبيه الثابت كما كتبه الشيخ وحيد (الضابط الخامس)
              child: const Text(
                '${TurathSearch.notice}.',
                style: TextStyle(fontSize: 12.5, height: 1.7, color: Color(Brand.goldText)),
              ),
            ),
            if (r == null && !_busy) ...[
              const SizedBox(height: 12),
              Text('أمثلة:', style: TextStyle(color: hint, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              for (final e in _examples)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(alignment: AlignmentDirectional.centerStart, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
                    onPressed: () => _go(e),
                    icon: const Icon(Icons.menu_book_rounded, size: 18),
                    label: Text(e, style: const TextStyle(fontSize: 14.5)),
                  ),
                ),
              const SizedBox(height: 6),
              Text('بالتعاون مع مكتبة «قاف» (qaf.ai)', textAlign: TextAlign.center, style: TextStyle(color: hint, fontSize: 12)),
            ],
            if (r != null && !_busy) ...[
              const SizedBox(height: 14),
              // أمر المالك (١ يناير ٢٠٢٧ ١٠:٣٤ م): حذف الملاحظات الظاهرة: «في مرحلة تجريبية… يُفتح للجميع قريباً»
              if (r.error == TurathSearch.closed)
                const SizedBox.shrink()
              else if (r.error != null)
                _Msg(r.error!)
              else if (r.hits.isEmpty)
                _Msg('لم أجد في كتب التراث نصوصاً لـ«$_asked». جرّب كلمات أخرى.')
              else ...[
                Text('نصوص من كتب التراث: «$_asked»', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                const SizedBox(height: 8),
                for (final h in r.hits) TurathHitCard(h),
                Text('المصدر: مكتبة «قاف» (qaf.ai)', textAlign: TextAlign.center, style: TextStyle(color: hint, fontSize: 12)),
              ],
            ],
            // أمر المالك (١٥ ديسمبر ٦:٢٩ م): «حول البرنامج» أسفل كل صفحة
          ]),
        ),
      ]),
    );
  }
}

class _Msg extends StatelessWidget {
  final String text;
  const _Msg(this.text);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(Brand.goldLight))),
        child: Text(text, style: const TextStyle(height: 1.7)),
      );
}

/// بطاقة نص واحد: النص كما هو، ثم الكتاب والمؤلف والجزء والصفحة، ثم فتح الصفحة والنسخ.
class TurathHitCard extends StatelessWidget {
  final TurathHit h;
  const TurathHitCard(this.h);
  @override
  Widget build(BuildContext context) {
    final link = h.link;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: const BorderDirectional(start: BorderSide(color: Color(Brand.green2), width: 4)),
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (h.title.isNotEmpty) Text(h.title, style: const TextStyle(fontWeight: FontWeight.w700, color: Color(Brand.green2))),
        SelectableText(h.text, style: const TextStyle(fontSize: 15.5, height: 1.9)),
        const Divider(height: 14),
        Text.rich(TextSpan(style: const TextStyle(fontSize: 12.5, height: 1.6), children: [
          if (h.book.isNotEmpty) ...[const TextSpan(text: 'الكتاب: ', style: TextStyle(fontWeight: FontWeight.w800, color: Color(Brand.goldText))), TextSpan(text: '${h.book}   ')],
          if (h.author.isNotEmpty) ...[const TextSpan(text: 'المؤلف: ', style: TextStyle(fontWeight: FontWeight.w800, color: Color(Brand.goldText))), TextSpan(text: '${h.author}   ')],
          if (h.place.isNotEmpty) TextSpan(text: h.place, style: const TextStyle(fontWeight: FontWeight.w700)),
        ])),
        Row(children: [
          if (link != null)
            TextButton.icon(
              onPressed: () => launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication),
              icon: const Icon(Icons.open_in_new_rounded, size: 17),
              label: const Text('افتح الصفحة'),
            ),
          TextButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: '${h.text}\n\n${h.source}'));
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('نُسخ النص مع مصدره')));
            },
            icon: const Icon(Icons.copy_rounded, size: 17),
            label: const Text('نسخ'),
          ),
        ]),
      ]),
    );
  }
}

/// بطاقة «بحث في كتب التراث» في الرئيسية (تحت «البحث الذكي»).
class TurathCard extends StatelessWidget {
  const TurathCard({super.key});
  @override
  Widget build(BuildContext context) {
    // الضابط السادس: مرحلة تجريبية مغلقة، فلا تظهر البطاقة للعامة حتى يأذن الشيخ ويُفتح الخادم
    return FutureBuilder<bool>(
      future: TurathSearch.isOpen(),
      builder: (context, snap) => snap.data == true
          ? Padding(padding: const EdgeInsets.only(top: 10), child: _card(context))
          : const SizedBox.shrink(),
    );
  }

  Widget _card(BuildContext context) {
    return Semantics(
      button: true,
      label: 'بحث في كتب التراث – بحث إسلامي موثَّق',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => go(context, const TurathSearchScreen()),
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [Color(0xFF1E7F4F), Color(0xFF0A4A2B)]),
              border: Border.all(color: const Color(Brand.goldLight), width: 1.5),
            ),
            child: Row(children: [
              Image.asset('assets/art/isl_turath.png', width: 60, height: 60, filterQuality: FilterQuality.medium),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('بحث في كتب التراث', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17)),
                  Text('بحث إسلامي موثَّق', style: TextStyle(color: Color(0xFFF1D489), fontSize: 13, fontWeight: FontWeight.w700)),
                  Text('نصوص أمهات كتب التراث كما هي، بالكتاب والمؤلف والجزء والصفحة', style: TextStyle(color: Color(0xEEFFFFFF), fontSize: 12, height: 1.4)),
                ]),
              ),
              const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Color(Brand.goldLight)),
            ]),
          ),
        ),
      ),
    );
  }
}
