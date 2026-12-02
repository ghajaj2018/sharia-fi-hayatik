import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/widgets.dart';

/// أمر الشيخ وحيد بالي: عناوين أقسام التفسير الثلاثة باللون الأحمر.
void main() {
  for (final label in ['خلاصة التفسير', 'رسالة الآية إليك', 'كيف نطبّق هذه الآية في حياتنا العملية؟']) {
    testWidgets('العنوان «$label» أحمر', (t) async {
      await t.pumpWidget(MaterialApp(
        home: Scaffold(
          body: LabeledCard(icon: Icons.menu_book_rounded, accent: SectionColors.tafsir, titleColor: SectionColors.heading, label: label, child: const Text('نص')),
        ),
      ));
      final w = t.widget<Text>(find.text(label));
      expect(w.style!.color, SectionColors.heading);
    });
  }
  test('لون العناوين أحمر', () {
    final c = SectionColors.heading;
    expect((c.r * 255).round() > 180 && (c.g * 255).round() < 80 && (c.b * 255).round() < 80, isTrue);
  });
}
