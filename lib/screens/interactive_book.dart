import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'book_index.dart';

/// النسخة التفاعلية من كتب الشيخ وحيد — أمر الشيخ (٢٩ ديسمبر ٥:٣٣ ص):
/// «اجعل بداية المتفقه فى نسخة تفاعلية والضوابط فى مربعات هندسية ملونة والخط كبير واضح...
/// والتفاعلية معناها ان الفهرس يكون فى الجنب تضغط على أي موضوع من الفهرس يظهر الموضوع مباشرة».
/// الملف أرسله المالك («بداية_المتفقه_منسق.html»، نصّه منقول حرفياً من الكتاب)، ويعمل دون إنترنت بخطوط التطبيق.
/// أمر المالك (٢٩ ديسمبر ٨:٣٣ ص): «نفذ كما يريد الشيخ وحيد».
class InteractiveBookScreen extends StatefulWidget {
  final String id, title, asset;
  const InteractiveBookScreen({super.key, required this.id, required this.title, required this.asset});
  @override
  State<InteractiveBookScreen> createState() =>
      // الكمبيوتر لا يدعم عارض الويب داخل التطبيق: تُفتح النسخة التفاعلية في متصفح الجهاز (كشفه اختبار نسخة الكمبيوتر ٣٠ ديسمبر)
      _desktop ? _DesktopBookState() : _InteractiveBookScreenState();
}

final bool _desktop = !kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS);

class _DesktopBookState extends State<InteractiveBookScreen> {
  String? _err;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    try {
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}${Platform.pathSeparator}sfh_book_${widget.id}.html');
      final data = await rootBundle.load(widget.asset);
      await f.writeAsBytes(data.buffer.asUint8List(), flush: true);
      final ok = await launchUrl(Uri.file(f.path), mode: LaunchMode.externalApplication);
      if (!ok && mounted) setState(() => _err = 'تعذّر فتح المتصفح');
    } catch (e) {
      if (mounted) setState(() => _err = 'تعذّر فتح النسخة التفاعلية');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: const Color(0xFF072920),
          foregroundColor: Colors.white,
          title: Text(widget.title, style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.open_in_browser_rounded, size: 64, color: Color(0xFF0B6B4B)),
              const SizedBox(height: 12),
              Text(_err ?? 'فُتحت النسخة التفاعلية من «${widget.title}» في متصفح الكمبيوتر، بالفهرس الجانبي.',
                  textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, height: 1.6)),
              const SizedBox(height: 18),
              FilledButton.icon(
                key: const Key('desktopBookOpen'),
                onPressed: _open,
                icon: const Icon(Icons.open_in_new_rounded),
                label: const Text('افتح النسخة التفاعلية في المتصفح'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => BookIndexScreen(id: widget.id))),
                icon: const Icon(Icons.menu_book_rounded),
                label: const Text('الكتاب المصوّر (صفحات المجلد)'),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _InteractiveBookScreenState extends State<InteractiveBookScreen> {
  late final WebViewController _c;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFFF8F4EB))
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) {
          if (mounted) setState(() => _loading = false);
        },
        // الروابط الخارجية لا تُفتح داخل الكتاب
        onNavigationRequest: (r) => r.url.startsWith('file:') || r.url.startsWith('about:') ? NavigationDecision.navigate : NavigationDecision.prevent,
      ))
      ..loadFlutterAsset(widget.asset);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (did, _) async {
          if (did) return;
          // زر الرجوع يغلق الفهرس الجانبي أولاً إن كان مفتوحاً
          final open = await _c.runJavaScriptReturningResult("document.body.classList.contains('sidebar-open-mobile')");
          if (open.toString() == 'true') {
            await _c.runJavaScript("document.body.classList.remove('sidebar-open-mobile')");
          } else if (context.mounted) {
            Navigator.of(context).pop();
          }
        },
        child: Scaffold(
          appBar: AppBar(
            backgroundColor: const Color(0xFF072920),
            foregroundColor: Colors.white,
            title: Text(widget.title, style: const TextStyle(fontWeight: FontWeight.w800)),
            actions: [
              IconButton(
                tooltip: 'الكتاب المصوّر (صفحات المجلد)',
                icon: const Icon(Icons.menu_book_rounded),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => BookIndexScreen(id: widget.id))),
              ),
            ],
          ),
          body: Stack(children: [
            WebViewWidget(controller: _c),
            if (_loading) const Center(child: CircularProgressIndicator()),
          ]),
        ),
      ),
    );
  }
}

const bidayaInteractive = InteractiveBookScreen(id: '01', title: 'بداية المتفقه', asset: 'assets/books/interactive/bidaya.html');
