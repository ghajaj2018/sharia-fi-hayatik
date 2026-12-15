import 'package:flutter/material.dart';
import '../logic/adhan.dart';
import '../logic/native.dart';
import '../logic/prayer.dart';
import '../state.dart';
import '../util/arabic.dart';
import '../widgets.dart';
import 'tools.dart' show PlacePicker, currentPlace, fmtHour, hijriMonths;

/// إعدادات الصلاة (أمر المالك ١٥ ديسمبر ٤:٤١ م: «اريد تنفذ مثل هذا في اعدادات التطبيق» مع صور تطبيق «صلاتك»):
/// «حساب أوقات الصلاة» و«التوقيت والتقويم» و«مواقيت الصلاة على شاشة الهاتف».

/// بعد كل تغيير في الحساب أو العرض: يُعاد ترتيب الأذان والتنبيهات وتُحدَّث بطاقة الشاشة.
Future<void> _reapply(AppState s) async {
  if (Adhan.supported) await Adhan.reschedule(s.prefs, currentPlace(s));
}

/// زرّا «−» و«+» مع القيمة بينهما.
class _Stepper extends StatelessWidget {
  final String label;
  final int value, min, max;
  final ValueChanged<int> onChanged;
  final String unit;
  const _Stepper({required this.label, required this.value, required this.min, required this.max, required this.onChanged, required this.unit});
  @override
  Widget build(BuildContext context) {
    final v = value > 0 ? '+${digits(value, true)}' : digits(value, true);
    return Row(children: [
      Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5))),
      IconButton(tooltip: 'إنقاص', onPressed: value > min ? () => onChanged(value - 1) : null, icon: const Icon(Icons.remove_circle_outline_rounded)),
      SizedBox(width: 74, child: Text('$v $unit', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700))),
      IconButton(tooltip: 'زيادة', onPressed: value < max ? () => onChanged(value + 1) : null, icon: const Icon(Icons.add_circle_outline_rounded)),
    ]);
  }
}

class PrayerCalcScreen extends StatelessWidget {
  const PrayerCalcScreen({super.key});
  static const _ar = {'fajr': 'الفجر', 'sunrise': 'الشروق', 'dhuhr': 'الظهر', 'asr': 'العصر', 'maghrib': 'المغرب', 'isha': 'العشاء'};

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = currentPlace(s);
    final t = prayerTimes(DateTime.now(), p.lat, p.lng, p.tz, p.method);
    return AppPage(title: 'حساب أوقات الصلاة', icon: Icons.calculate_rounded, subtitle: 'الموقع، وطريقة الحساب، ومذهب العصر، والتعديل بالدقائق', children: [
      // المدينة أو الموقع، وطريقة الحساب
      const PlacePicker(),
      LabeledCard(
        icon: Icons.wb_sunny_rounded,
        label: 'مذهب صلاة العصر',
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('الجمهور (المِثْل)')),
              ButtonSegment(value: true, label: Text('الحنفي (المِثْلان)')),
            ],
            selected: {PrayerPrefs.hanafi},
            onSelectionChanged: (v) async {
              s.setPrayerPref('asr_hanafi', v.first);
              await _reapply(s);
            },
          ),
          const SizedBox(height: 6),
          Text('الجمهور: إذا صار ظل الشيء مثله. والحنفي: إذا صار مثليه. والعصر اليوم: ${fmtHour(t['asr']!, true)}',
              style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13, height: 1.6)),
        ]),
      ),
      LabeledCard(
        icon: Icons.tune_rounded,
        label: 'تعديل يدوي بالدقائق',
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('إذا اختلف وقت مسجدك عن الحساب، فعدّل كل صلاة بالدقائق، فيتبعها الأذان والتنبيهات والبطاقة.',
              style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13, height: 1.6)),
          for (final k in PrayerPrefs.keys)
            _Stepper(
              label: '${_ar[k]}  ${fmtHour(t[k]!, true)}',
              value: PrayerPrefs.adjust[k] ?? 0,
              min: -30,
              max: 30,
              unit: 'د',
              onChanged: (v) async {
                s.setPrayerPref('adj_$k', v);
                await _reapply(s);
              },
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () async {
                for (final k in PrayerPrefs.keys) {
                  s.setPrayerPref('adj_$k', 0);
                }
                await _reapply(s);
              },
              icon: const Icon(Icons.restart_alt_rounded),
              label: const Text('إرجاع كل التعديلات إلى صفر'),
            ),
          ),
        ]),
      ),
    ]);
  }
}

class TimeCalendarScreen extends StatelessWidget {
  const TimeCalendarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = currentPlace(s);
    final h = hijriToday();
    final tzs = p.tz >= 0 ? '+${p.tz % 1 == 0 ? p.tz.toInt() : p.tz}' : '${p.tz % 1 == 0 ? p.tz.toInt() : p.tz}';
    final hint = Theme.of(context).hintColor;
    return AppPage(title: 'التوقيت والتقويم', icon: Icons.schedule_rounded, subtitle: 'المنطقة الزمنية، والتاريخ الهجري، ونظام عرض الأوقات', children: [
      LabeledCard(
        icon: Icons.place_rounded,
        label: 'معلومات عن موقعك',
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('المدينة: ${p.name}', style: const TextStyle(fontWeight: FontWeight.w700, height: 1.8)),
          Text('فارق التوقيت: UTC$tzs', textDirection: TextDirection.rtl, style: const TextStyle(fontWeight: FontWeight.w700, height: 1.8)),
          Text('المنطقة الزمنية والتوقيت الصيفي يُحسبان تلقائياً حسب البلد. ولتغيير المدينة: «حساب أوقات الصلاة».', style: TextStyle(color: hint, fontSize: 13, height: 1.6)),
        ]),
      ),
      LabeledCard(
        icon: Icons.calendar_month_rounded,
        label: 'التقويم الهجري',
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('اليوم: ${digits(h.hDay, true)} ${hijriMonths(true)[h.hMonth - 1]} ${digits(h.hYear, true)}هـ',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          _Stepper(
            label: 'تعديل التاريخ الهجري',
            value: PrayerPrefs.hijriAdj,
            min: -2,
            max: 2,
            unit: 'يوم',
            onChanged: (v) async {
              s.setPrayerPref('hijri_adj', v);
              await NativeBridge.updateWidget(p);
            },
          ),
          Text('إذا اختلف التاريخ في بلدك عن الحساب (برؤية الهلال)، فزد يوماً أو أنقص.', style: TextStyle(color: hint, fontSize: 13, height: 1.6)),
        ]),
      ),
      LabeledCard(
        icon: Icons.access_time_rounded,
        label: 'نظام عرض الأوقات',
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('١٢ ساعة (ص/م)')),
              ButtonSegment(value: true, label: Text('٢٤ ساعة')),
            ],
            selected: {PrayerPrefs.h24},
            onSelectionChanged: (v) async {
              s.setPrayerPref('time_24', v.first);
              await _reapply(s);
            },
          ),
          const SizedBox(height: 6),
          Text('مثال: المغرب ${fmtHour(prayerTimes(DateTime.now(), p.lat, p.lng, p.tz, p.method)['maghrib']!, true)}', style: TextStyle(color: hint, fontSize: 13)),
        ]),
      ),
    ]);
  }
}

/// «مواقيت الصلاة على شاشة الهاتف»: طريقة وضع البطاقة وتكبيرها.
class PrayerWidgetHelpScreen extends StatefulWidget {
  const PrayerWidgetHelpScreen({super.key});
  @override
  State<PrayerWidgetHelpScreen> createState() => _PrayerWidgetHelpScreenState();
}

class _PrayerWidgetHelpScreenState extends State<PrayerWidgetHelpScreen> {
  int? _n;
  @override
  void initState() {
    super.initState();
    NativeBridge.widgetCount().then((n) => mounted ? setState(() => _n = n) : null);
  }

  @override
  Widget build(BuildContext context) {
    final hint = Theme.of(context).hintColor;
    return AppPage(title: 'مواقيت الصلاة على شاشة الهاتف', icon: Icons.widgets_rounded, subtitle: 'البطاقة الخضراء: المواقيت والصلاة القادمة والتاريخ', children: [
      LabeledCard(
        icon: Icons.add_to_home_screen_rounded,
        label: 'طريقة وضع البطاقة',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final (i, t) in const [
            'اضغط ضغطة مطوّلة على مكان فارغ في شاشة الهاتف الرئيسية.',
            'اختر «الأدوات» أو «المصغّرات» (Widgets).',
            'ابحث عن «تطبيق الشريعة في حياتك» واختر «مواقيت الصلاة».',
            'اسحبها إلى المكان الذي تريده أعلى الشاشة.',
          ].indexed)
            Padding(padding: const EdgeInsets.only(bottom: 3), child: Text('${digits(i + 1, true)}. $t', style: const TextStyle(height: 1.6))),
          if ((_n ?? 0) > 0) Text('البطاقة موضوعة على شاشتك الآن ✓', style: TextStyle(color: hint, fontWeight: FontWeight.w700)),
        ]),
      ),
      const LabeledCard(
        icon: Icons.open_in_full_rounded,
        label: 'إذا لم تظهر الأوقات كاملة',
        child: Text('اضغط على البطاقة ضغطة مطوّلة، ثم اسحب حافتها السفلى إلى الأسفل لتكبيرها. وإذا كانت البطاقة قصيرة، أخفى التطبيق سطر التاريخ الميلادي حتى تظهر الأوقات الستة.',
            style: TextStyle(height: 1.7)),
      ),
    ]);
  }
}

/// يُستعمل من الإعدادات لفتح الصفحات.
void openPrayerPage(BuildContext context, Widget page) => go(context, page);
