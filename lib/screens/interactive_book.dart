import 'package:flutter/material.dart';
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
  State<InteractiveBookScreen> createState() => _InteractiveBookScreenState();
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
