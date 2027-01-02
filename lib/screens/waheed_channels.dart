import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets.dart';
import 'waheed_audio.dart';

/// قنوات الشيخ وحيد بالي الرسمية (أمر المالك ٢٦ ديسمبر ٧:١٠ ص، والموافقة على الصورة ٧:٥٦ ص).
/// «جوجل بلس» لم يُضف لأن جوجل أغلقته نهائياً سنة ٢٠١٩.
const waheedChannels = <(String, String, IconData, int)>[
  ('يوتيوب', 'https://www.youtube.com/c/wahidbaly', Icons.smart_display_rounded, 0xFFD32F2F),
  // أمر المالك (١ يناير ٢٠٢٧ ١٠:٢١ م): «قناة الفتاوى جنب قناة اليوتيوب فوق»
  ('قناة الفتاوى', 'https://www.youtube.com/@fatawabaly', Icons.live_help_rounded, 0xFFB71C1C),
  // أمر المالك (٢٦ ديسمبر ١٠:٢٧ ص): «https://wahedbaly.com/ موقع الشيخ وحيد على Google»
  ('الموقع الرسمي', 'https://wahedbaly.com/', Icons.language_rounded, 0xFF0E5A32),
  ('فيسبوك', 'https://www.facebook.com/Wahidbaly', Icons.facebook_rounded, 0xFF1565C0),
  ('تليجرام', 'https://t.me/wahidbaly', Icons.send_rounded, 0xFF0288D1),
  ('تويتر (إكس)', 'https://twitter.com/wahidbaly', Icons.alternate_email_rounded, 0xFF111111),
  ('انستجرام', 'https://www.instagram.com/wahidbaly', Icons.camera_alt_rounded, 0xFFC2185B),
  ('ساوند كلاود', 'https://m.soundcloud.com/wahidbaly', Icons.cloud_rounded, 0xFFEF6C00),
  // أمر المالك (١ يناير ٢٠٢٧ ١٠:١٦ م، بملاحظات ابن الشيخ وحيد): حُذف «البث المباشر» و«اسأل الشيخ»
];

/// أمر المالك (٢ يناير ٢٠٢٧ ٧:٥٤ ص): «اريد ان تضع على كل قناة صورة الشيخ وحيد بما يناسبها مثلا قناة الفتاوى هكذا»
/// صورة الشيخ على كل قناة (من صورة صفحة قناة الفتاوى التي أرسلها المالك)
const waheedPhoto = 'assets/channels/fatawa.jpg';

/// ثم (٧:٥٧ ص): «اجعلها مثل التي ارسلتها وبلاش اللون الاحمر هذا خذ من صور قنواته الرسمية ضعها كما هي»:
/// القناة التي وصلت صور صفحتها تظهر بطاقةً عريضة كصفحتها الرسمية: اللافتة كما هي، ثم الصورة والاسم والمعرّف
const waheedChannelPages = <String, (String banner, String name, String handle)>{
  'https://www.youtube.com/@fatawabaly': ('assets/channels/fatawa_banner.jpg', 'فتاوى الشيخ وحيد بالي', '@fatawabaly'),
  // ثم (٨:١١ ص): «اجعل جميع وجهة القنوات مثل هذا، القناة الرسمية في اليوتيوب مثلا هكذا»: لافتة كل قناة هي لافتة الفتاوى نفسها
  // (صورة الشيخ والاسم بالخط)، وعنوانها الذهبي «القناة الرسمية على …» — صُنعت من صورة المالك بـ tools/channel_banners.py
  'https://www.youtube.com/c/wahidbaly': ('assets/channels/youtube_banner.jpg', 'يوتيوب', 'youtube.com/c/wahidbaly'),
  'https://wahedbaly.com/': ('assets/channels/site_banner.jpg', 'الموقع الرسمي', 'wahedbaly.com'),
  'https://www.facebook.com/Wahidbaly': ('assets/channels/facebook_banner.jpg', 'فيسبوك', 'facebook.com/Wahidbaly'),
  'https://t.me/wahidbaly': ('assets/channels/telegram_banner.jpg', 'تليجرام', 't.me/wahidbaly'),
  'https://twitter.com/wahidbaly': ('assets/channels/twitter_banner.jpg', 'تويتر (إكس)', 'twitter.com/wahidbaly'),
  'https://www.instagram.com/wahidbaly': ('assets/channels/instagram_banner.jpg', 'انستجرام', 'instagram.com/wahidbaly'),
  'https://m.soundcloud.com/wahidbaly': ('assets/channels/soundcloud_banner.jpg', 'ساوند كلاود', 'soundcloud.com/wahidbaly'),
};

/// ثم (٨:٠١ ص): «اريد جميع واجهة جميع القنوات مثلها ولكل قناة شعارها»، ثم (٨:٠٤ ص): «ضع صورة الشيخ وحيد على كل قناة
/// واجعلهم صفين مقابل بعض»: بطاقتان في كل صف؛ في كل بطاقة لافتة (لافتة القناة الرسمية إن وصلت، وإلا لافتة بألوان لافتة
/// الفتاوى)، وصورة الشيخ (من صورة صفحة قناة الفتاوى التي أرسلها المالك) وعليها شعار المنصّة، ثم الاسم والرابط.
class _ChannelPageCard extends StatelessWidget {
  final (String, String, IconData, int) c;
  const _ChannelPageCard(this.c);

  String get _handle => c.$2.replaceFirst(RegExp(r'^https://(www\.|m\.)?'), '').replaceFirst(RegExp(r'/$'), '');

  Widget _banner() => DecoratedBox(
        decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF0B2530), Color(0xFF14414F), Color(0xFF0B2530)])),
        child: LayoutBuilder(builder: (context, k) {
          final h = k.maxHeight;
          return Stack(children: [
            // القوسان الذهبيان على الجانبين كما في لافتة قناة الفتاوى
            for (final right in [false, true])
              Positioned(
                top: -h * .5,
                bottom: -h * .5,
                left: right ? null : -h * 1.2,
                right: right ? -h * 1.2 : null,
                width: h * 1.8,
                child: DecoratedBox(decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0xFFE9C27A), width: h * .07))),
              ),
          ]);
        }),
      );

  @override
  Widget build(BuildContext context) {
    final p = waheedChannelPages[c.$2];
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => launchUrl(Uri.parse(c.$2), mode: LaunchMode.externalApplication),
        // أمر المالك (٢ يناير ١٠:٥٦ ص، صورة الكمبيوتر): «كبر العنوان والشعار وصورة الشيخ وحيد بدلا من الفراغ الابيض»:
        // كل ما في البطاقة يكبر مع حجمها، فلا يبقى فراغ أبيض على الشاشات الواسعة (ولا يصغر عن مقاسه على الهاتف)
        child: LayoutBuilder(builder: (context, k) {
          final h = k.maxHeight;
          double at(double min, double f) => (h * f) < min ? min : h * f;
          final bh = at(52, .42); // اللافتة
          final r = at(29, .2); // صورة الشيخ
          final ic = at(24, .16); // شعار المنصّة
          final nameSize = at(15, .085), handleSize = at(11, .052);
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(
              height: bh + r * 1.15,
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned(left: 0, right: 0, top: 0, height: bh, child: p != null ? Image.asset(p.$1, fit: BoxFit.cover, alignment: const Alignment(.3, 0)) : _banner()), // العنوان الذهبي كاملاً
                Positioned(
                  top: bh - r * 1.0,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Stack(clipBehavior: Clip.none, children: [
                      Container(
                        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: r * .1)),
                        child: CircleAvatar(radius: r, backgroundImage: const AssetImage(waheedPhoto)),
                      ),
                      // أمر المالك (٨:٠٦ ص): «كبر شعار القنوات»
                      Positioned(
                        bottom: -r * .2,
                        right: -r * .55,
                        child: Container(
                          decoration: BoxDecoration(shape: BoxShape.circle, color: Color(c.$4), border: Border.all(color: Colors.white, width: r * .08)),
                          padding: EdgeInsets.all(ic * .25),
                          child: Icon(c.$3, color: Colors.white, size: ic),
                        ),
                      ),
                    ]),
                  ),
                ),
              ]),
            ),
            SizedBox(height: r * .2),
            Text(p?.$2 ?? c.$1, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w900, fontSize: nameSize, color: Colors.black87)),
            ExcludeSemantics(
              child: Text(p?.$3 ?? _handle, textAlign: TextAlign.center, textDirection: TextDirection.ltr, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: handleSize, color: Colors.black54)),
            ),
          ]);
        }),
      ),
    );
  }
}

class WaheedChannelsScreen extends StatelessWidget {
  const WaheedChannelsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'قنوات الشيخ وحيد بالي الرسمية',
      icon: Icons.podcasts_rounded,
      children: [
        // أمر المالك (٢٩ ديسمبر ١:٠٥ ص): صفحة «صوتيات الشيخ وحيد بالي» تُفتح من هنا
        Card(
          key: const Key('waheedAudioTile'),
          color: const Color(0xFF0E5A32),
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Color(0xFFF3D98A), width: 1.5)),
          child: ListTile(
            leading: const CircleAvatar(backgroundColor: Color(0xFFF3D98A), child: Icon(Icons.headphones_rounded, color: Color(0xFF0E5A32))),
            title: const Text('صوتيات الشيخ وحيد بالي', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17)),
            subtitle: const Text('منبّه الاستيقاظ • التفسير الناطق • متن صحيح الأذكار', style: TextStyle(color: Color(0xFFF3D98A), fontSize: 12.5)),
            trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WaheedAudioScreen())),
          ),
        ),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.25,
          children: [for (final c in waheedChannels) _ChannelPageCard(c)],
        ),
      ],
    );
  }
}

/// زر ذهبي «قنوات الشيخ» (في أعلى صفحة كتب الشيخ)
class WaheedChannelsButton extends StatelessWidget {
  const WaheedChannelsButton({super.key});
  @override
  Widget build(BuildContext context) => Align(
        alignment: AlignmentDirectional.centerStart,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFFC9A84A), foregroundColor: const Color(0xFF1B2A1B)),
          onPressed: () => go(context, const WaheedChannelsScreen()),
          icon: const Icon(Icons.podcasts_rounded),
          label: const Text('قنوات الشيخ', style: TextStyle(fontWeight: FontWeight.w900)),
        ),
      );
}
