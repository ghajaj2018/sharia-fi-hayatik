import 'package:flutter/material.dart';
import '../logic/downloads.dart';
import '../logic/recitation.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../widgets.dart';
import 'adhan_adhkar.dart' show Adhkar;
import 'books.dart';
import '../config.dart';
import '../data/six_books.dart' show LocalSixBooks;

/// «التحميل للعمل دون إنترنت»: تلاوات القرّاء سورةً سورة أو المصحف كاملاً، وصوت الأذكار.
/// والمصحف والتفسير والكتب الستة والأذكار (نصاً) وأصوات المؤذنين مدمجة في التطبيق أصلاً.
class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({super.key});
  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  final d = Downloads.instance;
  late Reciter _r;
  Map<int, int> _have = {};
  int _adhkarHave = 0, _adhkarTotal = 0, _bytes = 0, _mushaf = 0;
  bool _six = false;
  List<WaheedBook> _books = [];
  Set<String> _haveBooks = {};
  List<String> _adhkarUrls = [];
  bool _init = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _init = true;
    _r = reciterById(AppScope.of(context).reciter);
    d.addListener(_onProgress);
    _refresh();
  }

  @override
  void dispose() {
    d.removeListener(_onProgress);
    super.dispose();
  }

  String? _lastKey;
  void _onProgress() {
    if (!mounted) return;
    if (_lastKey != null && d.key == null) _refresh(); // انتهت مهمة
    _lastKey = d.key;
    setState(() {});
  }

  Future<void> _refresh() async {
    final have = await Downloads.reciterStatus(_r, [for (var n = 1; n <= 114; n++) AppScope.of(context).repo.surah(n).ayahCount]);
    final cats = await Adhkar.load();
    final urls = [for (final c in cats) ...[c.audio, for (final x in c.items) x.audio]];
    final ah = await Downloads.adhkarCount();
    final bytes = await Downloads.sizeOf();
    final mushaf = await Downloads.mushafCount();
    final six = await Downloads.hasSix();
    final books = await WaheedBook.all();
    final hb = <String>{};
    for (final b in books) {
      if (await Downloads.bookPath(b.id) != null) hb.add(b.id);
    }
    if (mounted) {
      setState(() => (_have = have, _adhkarUrls = urls, _adhkarTotal = urls.toSet().length, _adhkarHave = ah, _bytes = bytes, _mushaf = mushaf, _six = six, _books = books, _haveBooks = hb));
    }
  }

  String _mb(int b) => digits((b / 1048576).toStringAsFixed(b > 100 * 1048576 ? 0 : 1), true);

  Future<void> _go(Future<bool> Function() f) async {
    if (d.busy) {
      toast(context, 'يوجد تحميل جارٍ؛ انتظر حتى ينتهي أو أوقفه');
      return;
    }
    final ok = await f();
    if (!mounted) return;
    toast(context, ok ? 'اكتمل التحميل ✓ ويعمل الآن دون إنترنت' : (d.failed > 0 ? 'لم يكتمل التحميل (${digits(d.failed, true)} ملفاً). تأكد من الاتصال ثم أعد المحاولة، ويُستأنف من حيث توقف.' : 'أُوقف التحميل'));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final repo = s.repo;
    final counts = [for (var n = 1; n <= 114; n++) repo.surah(n).ayahCount];
    final totalAyahs = counts.fold<int>(0, (a, b) => a + b);
    final haveAyahs = _have.values.fold<int>(0, (a, b) => a + b);
    final kbps = int.tryParse(RegExp(r'(\d+)kbps').firstMatch(_r.folder)?.group(1) ?? '') ?? 64;
    // تقدير: نحو 20 ساعة للمرتّل و35 للمجوّد
    final hours = _r.style == RecStyle.mujawwad ? 35 : 20;
    final estMb = (kbps * 1000 / 8 * hours * 3600 / 1048576).round();

    return AppPage(title: 'التحميل للعمل دون إنترنت', icon: Icons.download_for_offline_rounded, subtitle: 'حمّل ما تريد مرة واحدة، ثم استمع دون اتصال', children: [
      LabeledCard(
        icon: Icons.offline_pin_rounded,
        accent: SectionColors.tafsir,
        tone: Tone.green,
        label: 'يعمل دون إنترنت من غير تحميل',
        child: Text(
            Flavor.lite
                ? '${Flavor.nameAr}\n✓ نص المصحف\n✓ «التفسير الإيماني العملي للقرآن» كاملاً\n✓ الأذكار والأدعية (النص)\n✓ أصوات المؤذنين الـ19 والأذان في وقته\n✓ مواقيت الصلاة والقبلة\nوصفحات المصحف المصوّرة والكتب الستة تُحمَّل مرة واحدة من هنا.'
                : '${Flavor.nameAr}\n✓ المصحف (الصفحات والنص)\n✓ «التفسير الإيماني العملي للقرآن» كاملاً\n✓ الكتب الستة والبحث فيها\n✓ الأذكار والأدعية (النص)\n✓ أصوات المؤذنين الـ19 والأذان في وقته\n✓ مواقيت الصلاة والقبلة',
            style: const TextStyle(height: 1.9, fontWeight: FontWeight.w600)),
      ),
      // أمر المالك (١ يناير ٢٠٢٧ ١٠:٣٤ م): حذف الملاحظات الظاهرة: «التحميل متاح في تطبيق الهاتف»
      if (!Downloads.supported)
        const SizedBox.shrink()
      else ...[
        if (d.busy)
          LabeledCard(
            icon: Icons.downloading_rounded,
            accent: SectionColors.apply,
            label: 'جارٍ التحميل: ${d.task}',
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              LinearProgressIndicator(value: d.progress, minHeight: 8),
              const SizedBox(height: 6),
              Text(d.bytes
                  ? '${_mb(d.done)} من ${_mb(d.total)} ميجابايت'
                  : '${digits(d.done, true)} من ${digits(d.total, true)} ملفاً'),
              Align(alignment: AlignmentDirectional.centerEnd, child: TextButton.icon(onPressed: d.cancel, icon: const Icon(Icons.stop_circle_outlined), label: const Text('إيقاف التحميل'))),
            ]),
          ),
        if (Flavor.lite)
          LabeledCard(
            icon: Icons.auto_stories_rounded,
            accent: SectionColors.tafsir,
            label: 'صفحات المصحف (مصحف المدينة)',
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('المحمّل: ${digits(_mushaf, true)} من ${digits(604, true)} صفحة', style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              FilledButton.icon(
                onPressed: _mushaf >= 604 ? null : () => _go(() => d.mushafPages()),
                icon: const Icon(Icons.download_rounded),
                label: Text(_mushaf >= 604 ? 'صفحات المصحف محمّلة ✓' : 'تحميل صفحات المصحف (نحو ٩٣ ميجابايت)'),
              ),
            ]),
          ),
        if (Flavor.lite)
          LabeledCard(
            icon: Icons.library_books_rounded,
            accent: SectionColors.message,
            label: 'الكتب الستة (للبحث دون إنترنت)',
            child: FilledButton.icon(
              onPressed: _six
                  ? null
                  : () => _go(() async {
                        final ok = await d.sixBooks();
                        LocalSixBooks.reset();
                        return ok;
                      }),
              icon: const Icon(Icons.download_rounded),
              label: Text(_six ? 'الكتب الستة محمّلة ✓' : 'تحميل الكتب الستة (نحو ٣٧ ميجابايت)'),
            ),
          ),
        LabeledCard(
          icon: Icons.menu_book_rounded,
          accent: SectionColors.message,
          label: 'كتب الشيخ وحيد بالي',
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('المحمّل: ${digits(_haveBooks.length, true)} من ${digits(_books.length, true)} كتاباً', style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            FilledButton.icon(
              onPressed: _books.isNotEmpty && _haveBooks.length >= _books.length
                  ? null
                  : () => _go(() async {
                        var ok = true;
                        for (final b in _books) {
                          if (_haveBooks.contains(b.id)) continue;
                          if (!await d.book(b.id, b.title)) {
                            ok = false;
                            break;
                          }
                          await _refresh();
                        }
                        return ok;
                      }),
              icon: const Icon(Icons.download_rounded),
              label: Text(_books.isNotEmpty && _haveBooks.length >= _books.length
                  ? 'الكتب كلها محمّلة ✓'
                  : 'تحميل الكتب كلها (نحو ${digits((_books.fold<int>(0, (a, b) => a + b.size) / 1048576).round(), true)} ميجابايت)'),
            ),
            const SizedBox(height: 4),
            Text('أو افتح أي كتاب من «المكتبة» فيُحمَّل وحده.', style: TextStyle(fontSize: 12.5, color: Theme.of(context).hintColor)),
          ]),
        ),
        LabeledCard(
          icon: Icons.headphones_rounded,
          accent: SectionColors.apply,
          label: 'تلاوات القرّاء',
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            DropdownButtonFormField<String>(
              value: _r.id,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'القارئ', border: OutlineInputBorder()),
              items: [
                for (final (id, name, header) in reciterMenu(true))
                  DropdownMenuItem(value: id ?? 'h:$name', enabled: !header, child: Text(name, style: header ? const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF8A4B0F)) : null)),
              ],
              onChanged: (v) {
                if (v == null || v.startsWith('h:')) return;
                setState(() => (_r = reciterById(v), _have = {}));
                _refresh();
              },
            ),
            const SizedBox(height: 8),
            Text('المحمّل: ${digits(haveAyahs, true)} من ${digits(totalAyahs, true)} آية', style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Wrap(spacing: 8, runSpacing: 6, children: [
              FilledButton.icon(
                onPressed: haveAyahs >= totalAyahs ? null : () => _go(() => d.wholeQuran(_r, counts)),
                icon: const Icon(Icons.download_rounded),
                label: Text(haveAyahs >= totalAyahs ? 'المصحف كاملاً محمّل ✓' : 'تحميل المصحف كاملاً (نحو ${digits(estMb, true)} ميجابايت)'),
              ),
              if (haveAyahs > 0)
                OutlinedButton.icon(
                  onPressed: d.busy
                      ? null
                      : () async {
                          await Downloads.delete(reciterDir(_r));
                          _refresh();
                        },
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('حذف تلاوات هذا القارئ'),
                ),
            ]),
            const SizedBox(height: 4),
            Text('يُفضَّل التحميل الكامل على شبكة Wi-Fi. أو حمّل السور التي تحتاجها فقط:', style: TextStyle(fontSize: 12.5, color: Theme.of(context).hintColor)),
            const Divider(),
            for (var n = 1; n <= 114; n++)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(radius: 15, backgroundColor: const Color(0x1A0E5A32), child: Text(digits(n, true), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800))),
                title: Text('سورة ${repo.surah(n).nameAr}', style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${digits(_have[n] ?? 0, true)} / ${digits(counts[n - 1], true)} آية'),
                trailing: (_have[n] ?? 0) >= counts[n - 1]
                    ? const Icon(Icons.check_circle_rounded, color: Color(0xFF1B6B3F), semanticLabel: 'محمّلة')
                    : d.key == 'rec:${_r.id}:$n'
                        ? SizedBox(width: 26, height: 26, child: CircularProgressIndicator(value: d.progress, strokeWidth: 3))
                        : IconButton(
                            tooltip: 'تحميل سورة ${repo.surah(n).nameAr}',
                            onPressed: () => _go(() => d.surah(_r, n, counts[n - 1], repo.surah(n).nameAr)),
                            icon: const Icon(Icons.download_for_offline_rounded, color: Color(0xFF16457A)),
                          ),
              ),
          ]),
        ),
        LabeledCard(
          icon: Icons.record_voice_over_rounded,
          accent: SectionColors.message,
          tone: Tone.gold,
          label: 'صوت الأذكار والأدعية (الشيخ حمد الدريهم)',
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('المحمّل: ${digits(_adhkarHave, true)} من ${digits(_adhkarTotal, true)} ملفاً صوتياً (نحو ١٩٠ ميجابايت للكل)'),
            const SizedBox(height: 6),
            Wrap(spacing: 8, runSpacing: 6, children: [
              FilledButton.icon(
                onPressed: _adhkarTotal == 0 || _adhkarHave >= _adhkarTotal ? null : () => _go(() => d.adhkar(_adhkarUrls.toSet().toList())),
                icon: const Icon(Icons.download_rounded),
                label: Text(_adhkarTotal > 0 && _adhkarHave >= _adhkarTotal ? 'صوت الأذكار محمّل ✓' : 'تحميل صوت الأذكار كله'),
              ),
              if (_adhkarHave > 0)
                OutlinedButton.icon(
                  onPressed: d.busy
                      ? null
                      : () async {
                          await Downloads.delete('adhkar');
                          _refresh();
                        },
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('حذف صوت الأذكار'),
                ),
            ]),
          ]),
        ),
        Text('المساحة المستعملة للتحميلات: ${_mb(_bytes)} ميجابايت', style: TextStyle(color: Theme.of(context).hintColor)),
      ],
    ]);
  }
}
