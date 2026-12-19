import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import '../config.dart';
import '../logic/mushaf_pdf.dart';
import '../logic/native.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../widgets.dart';
import 'mushaf_image.dart';

/// نافذة «تحميل المصحف (PDF)» كما في الصورة المقترحة التي وافق عليها المالك (١٩ ديسمبر):
/// شريط تقدّم أثناء التجهيز، ثم «فتح الملف» و«مشاركة / حفظ في الهاتف».
class MushafPdfDialog extends StatefulWidget {
  const MushafPdfDialog({super.key});
  @override
  State<MushafPdfDialog> createState() => _MushafPdfDialogState();
}

class _MushafPdfDialogState extends State<MushafPdfDialog> {
  int done = 0, bytes = 0;
  String? uri; // رابط الملف في «التنزيلات»
  String? path; // في ويندوز: مكان الملف
  String? err;
  bool perm = false; // ينتظر إذن التخزين (أندرويد ٩ فما دونه)
  bool cancelled = false;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    setState(() => (err = null, perm = false));
    final s = AppScope.of(context);
    try {
      var f = await MushafPdf.file();
      if (!await MushafPdf.ready()) {
        f = await MushafPdf.build(
          (p) async {
            if (cancelled) throw Exception('أُلغي');
            return Flavor.lite ? litePageBytes(p) : MushafPdf.assetPage(p);
          },
          (d, b) {
            if (mounted) setState(() => (done = d, bytes = b));
          },
        );
      } else {
        setState(() => (done = MushafPdf.pages, bytes = f.lengthSync()));
      }
      if (!mounted) return;
      if (NativeBridge.supported) {
        final saved = s.prefs.getString('mushaf_pdf_uri');
        final u = saved ?? await NativeBridge.pdfSave(f.path, MushafPdf.fileName);
        if (u == 'perm') {
          setState(() => perm = true);
          return;
        }
        if (u == null) throw Exception('تعذّر الحفظ في مجلد التنزيلات');
        s.prefs.setString('mushaf_pdf_uri', u);
        setState(() => uri = u);
      } else {
        // ويندوز وغيره: نسخة في مجلد «التنزيلات»
        final d = await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();
        final out = File('${d.path}${Platform.pathSeparator}${MushafPdf.fileName}');
        await f.copy(out.path);
        setState(() => path = out.path);
      }
    } catch (e) {
      if (mounted && !cancelled) setState(() => err = '$e'.replaceFirst('Exception: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    final mb = (bytes / 1048576).round();
    final ready = uri != null || path != null;
    return AlertDialog(
      title: const Text('تحميل المصحف (PDF)'),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('مصحف المدينة النبوية كاملاً: ٦٠٤ صفحات كما هي، دون تغيير.', style: TextStyle(fontSize: 13.5)),
        const SizedBox(height: 10),
        if (err != null)
          Text(Flavor.lite ? 'تعذّر التجهيز: $err\nالنسخة الخفيفة تحتاج الإنترنت لتنزيل الصفحات غير المحفوظة.' : 'تعذّر التجهيز: $err',
              style: const TextStyle(color: Colors.red))
        else if (perm)
          const Text('اسمح للتطبيق بحفظ الملفات، ثم اضغط «حفظ في التنزيلات».')
        else if (!ready) ...[
          Text('جارٍ التجهيز… ${digits(done, true)} من ${digits(MushafPdf.pages, true)} صفحة (${digits(mb, true)} م.ب)'),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: done / MushafPdf.pages, color: const Color(Brand.green)),
          if (Flavor.lite) const Padding(padding: EdgeInsets.only(top: 6), child: Text('النسخة الخفيفة تنزّل الصفحات غير المحفوظة من الإنترنت.', style: TextStyle(fontSize: 12))),
        ] else ...[
          Row(children: [
            const Icon(Icons.check_circle_rounded, color: Color(Brand.green)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(path != null ? 'حُفظ الملف في: $path' : 'حُفظ في مجلد «التنزيلات» باسم:\n${MushafPdf.fileName} (${digits(mb, true)} م.ب)',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          ]),
        ],
      ]),
      actions: [
        if (!ready && err == null && !perm)
          TextButton(
              onPressed: () {
                cancelled = true;
                Navigator.pop(context);
              },
              child: const Text('إلغاء')),
        if (err != null) FilledButton(onPressed: _run, child: const Text('أعد المحاولة')),
        if (perm) FilledButton(onPressed: _run, child: const Text('حفظ في التنزيلات')),
        if (uri != null) ...[
          OutlinedButton.icon(
            onPressed: () async {
              if (!await NativeBridge.pdfShare(uri!) && context.mounted) toast(context, 'تعذّرت المشاركة');
            },
            icon: const Icon(Icons.share_rounded),
            label: const Text('مشاركة / حفظ في الهاتف'),
          ),
          FilledButton.icon(
            onPressed: () async {
              final ok = await NativeBridge.pdfOpen(uri!);
              if (!ok && context.mounted) {
                // ربما حُذف الملف من «التنزيلات»: يُحفظ من جديد
                AppScope.of(context).prefs.remove('mushaf_pdf_uri');
                setState(() => uri = null);
                _run();
              }
            },
            icon: const Icon(Icons.picture_as_pdf_rounded),
            label: const Text('فتح الملف'),
          ),
        ],
        if (path != null || (ready && kIsWeb)) TextButton(onPressed: () => Navigator.pop(context), child: const Text('تم')),
      ],
    );
  }
}
