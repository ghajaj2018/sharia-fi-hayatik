import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import '../config.dart';

/// «تحميل المصحف PDF» (أمر المالك ١٩ ديسمبر ١٢:٢٧ م: «اعمل ايقونة لتحميل القران ملف pdf»).
/// يُصنع الملف في الهاتف من صفحات مصحف المدينة الموجودة في التطبيق كما هي بايتاً ببايت:
/// كل صفحة صورة JPEG تُوضع في صفحة PDF دون إعادة ضغط ولا تغيير (DCTDecode)، ٦٠٤ صفحات.
class MushafPdf {
  static const pages = 604;
  static const fileName = 'مصحف-المدينة-النبوية.pdf';

  /// مكان الملف الجاهز داخل التطبيق (قبل نسخه إلى «التنزيلات»).
  static Future<File> file() async {
    final d = await getApplicationSupportDirectory();
    return File('${d.path}/mushaf-madinah.pdf');
  }

  /// هل الملف مصنوع كاملاً من قبل؟
  static Future<bool> ready() async {
    final f = await file();
    return f.existsSync() && f.lengthSync() > 1000000 && File('${f.path}.ok').existsSync();
  }

  /// أبعاد صورة JPEG وعدد ألوانها من رأسها (SOF).
  static (int w, int h, int c)? jpegInfo(Uint8List b) {
    if (b.length < 4 || b[0] != 0xFF || b[1] != 0xD8) return null;
    var i = 2;
    while (i + 9 < b.length) {
      if (b[i] != 0xFF) {
        i++;
        continue;
      }
      final m = b[i + 1];
      if (m == 0xD8 || m == 0x01 || (m >= 0xD0 && m <= 0xD7)) {
        i += 2;
        continue;
      }
      final len = (b[i + 2] << 8) | b[i + 3];
      if (m >= 0xC0 && m <= 0xCF && m != 0xC4 && m != 0xC8 && m != 0xCC) {
        final h = (b[i + 5] << 8) | b[i + 6], w = (b[i + 7] << 8) | b[i + 8], c = b[i + 9];
        return (w, h, c);
      }
      i += 2 + len;
    }
    return null;
  }

  /// نص PDF بالعربية (UTF-16BE ست عشري) لعنوان الملف.
  static String _pdfText(String s) {
    final sb = StringBuffer('<FEFF');
    for (final u in s.codeUnits) {
      sb.write(u.toRadixString(16).padLeft(4, '0').toUpperCase());
    }
    sb.write('>');
    return sb.toString();
  }

  /// يصنع الملف. [page] تعطي بايتات صورة الصفحة، و[progress] يُستدعى بعد كل صفحة.
  static Future<File> build(Future<Uint8List?> Function(int p) page, void Function(int done, int bytes) progress) async {
    final f = await file();
    final ok = File('${f.path}.ok');
    if (ok.existsSync()) ok.deleteSync();
    final tmp = File('${f.path}.part');
    final out = tmp.openSync(mode: FileMode.write);
    var pos = 0;
    final offsets = <int, int>{};
    void w(List<int> b) {
      out.writeFromSync(b);
      pos += b.length;
    }

    void ws(String s) => w(s.codeUnits);
    void obj(int n, String body) {
      offsets[n] = pos;
      ws('$n 0 obj\n$body\nendobj\n');
    }

    try {
      w([0x25, 0x50, 0x44, 0x46, 0x2D, 0x31, 0x2E, 0x34, 0x0A, 0x25, 0xE2, 0xE3, 0xCF, 0xD3, 0x0A]); // %PDF-1.4 وسطر ثنائي
      obj(1, '<< /Type /Catalog /Pages 2 0 R /PageLayout /SinglePage >>');
      final kids = <String>[];
      for (var p = 1; p <= pages; p++) {
        final b = await page(p);
        final info = b == null ? null : jpegInfo(b);
        if (b == null || info == null) throw Exception('تعذّر تجهيز الصفحة $p');
        final (iw, ih, comps) = info;
        // مقاس الصفحة بالنقاط بنسبة الصورة نفسها (العرض نحو ١٥ سم)
        final pw = 425.0, ph = (425.0 * ih / iw);
        final n = 3 + (p - 1) * 3;
        kids.add('$n 0 R');
        obj(n, '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 ${pw.toStringAsFixed(2)} ${ph.toStringAsFixed(2)}] '
            '/Resources << /XObject << /Im0 ${n + 2} 0 R >> >> /Contents ${n + 1} 0 R >>');
        final content = 'q ${pw.toStringAsFixed(2)} 0 0 ${ph.toStringAsFixed(2)} 0 0 cm /Im0 Do Q';
        obj(n + 1, '<< /Length ${content.length} >>\nstream\n$content\nendstream');
        offsets[n + 2] = pos;
        final cs = comps == 1 ? '/DeviceGray' : (comps == 4 ? '/DeviceCMYK' : '/DeviceRGB');
        ws('${n + 2} 0 obj\n<< /Type /XObject /Subtype /Image /Width $iw /Height $ih /ColorSpace $cs /BitsPerComponent 8 /Filter /DCTDecode /Length ${b.length} >>\nstream\n');
        w(b);
        ws('\nendstream\nendobj\n');
        progress(p, pos);
        if (p % 20 == 0) await Future<void>.delayed(Duration.zero); // تبقى الشاشة متجاوبة
      }
      obj(2, '<< /Type /Pages /Kids [${kids.join(' ')}] /Count $pages >>');
      final infoN = 3 + pages * 3;
      obj(infoN, '<< /Title ${_pdfText('مصحف المدينة النبوية')} /Subject ${_pdfText('طبعة مجمع الملك فهد لطباعة المصحف الشريف')} '
          '/Creator ${_pdfText('تطبيق الشريعة في حياتك — وقف لله تعالى')} >>');
      final xref = pos;
      final size = infoN + 1;
      final sb = StringBuffer('xref\n0 $size\n0000000000 65535 f \n');
      for (var i = 1; i < size; i++) {
        sb.write('${(offsets[i] ?? 0).toString().padLeft(10, '0')} 00000 n \n');
      }
      sb.write('trailer\n<< /Size $size /Root 1 0 R /Info $infoN 0 R >>\nstartxref\n$xref\n%%EOF\n');
      ws(sb.toString());
    } finally {
      out.closeSync();
    }
    if (f.existsSync()) f.deleteSync();
    tmp.renameSync(f.path);
    ok.writeAsStringSync('604');
    return f;
  }

  /// بايتات صورة الصفحة في النسخة الكاملة (مضمّنة في التطبيق).
  static Future<Uint8List?> assetPage(int p) async {
    try {
      final d = await rootBundle.load('assets/mushaf/pages/page${p.toString().padLeft(3, '0')}.jpg');
      return d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes);
    } catch (_) {
      return null;
    }
  }

  static bool get needsNet => Flavor.lite;
}
