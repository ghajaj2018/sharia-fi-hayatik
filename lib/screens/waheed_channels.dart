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
/// صورة كل قناة من صورة صفحتها التي أرسلها المالك؛ وما لم تصل صورته يبقى بأيقونته
const waheedChannelImages = <String, String>{
  'https://www.youtube.com/@fatawabaly': 'assets/channels/fatawa.jpg',
};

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
          childAspectRatio: 1.55,
          children: [
            for (final c in waheedChannels)
              Material(
                color: Color(c.$4),
                borderRadius: BorderRadius.circular(16),
                elevation: 2,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => launchUrl(Uri.parse(c.$2), mode: LaunchMode.externalApplication),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      if (waheedChannelImages[c.$2] != null)
                        Container(
                          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
                          child: CircleAvatar(radius: 24, backgroundImage: AssetImage(waheedChannelImages[c.$2]!)),
                        )
                      else
                        Icon(c.$3, color: Colors.white, size: 34),
                      const SizedBox(height: 4),
                      Text(c.$1, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
                      ExcludeSemantics(
                        child: Text(c.$2.replaceFirst(RegExp(r'^https://(www\.|m\.)?'), ''),
                            textDirection: TextDirection.ltr, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 11)),
                      ),
                    ]),
                  ),
                ),
              ),
          ],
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
