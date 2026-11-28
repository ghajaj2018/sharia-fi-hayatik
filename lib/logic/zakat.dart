// حساب زكاة عروض التجارة والنقود.
// القيم الافتراضية على قول الجمهور؛ الطريقة المعتمدة يحددها المشرف العلمي
// (جدول zakat_methods في قاعدة البيانات) وتُمرَّر هنا.

class ZakatMethod {
  final double nisabGoldGrams;
  final double rate;
  const ZakatMethod({this.nisabGoldGrams = 85, this.rate = 0.025});
}

class ZakatInput {
  final double goldPricePerGram, cash, goods, receivables, debts;
  final bool hawlPassed;
  const ZakatInput({
    required this.goldPricePerGram,
    this.cash = 0,
    this.goods = 0,
    this.receivables = 0,
    this.debts = 0,
    this.hawlPassed = true,
  });
}

enum ZakatStatus { needPrice, belowNisab, hawlNotPassed, due }

class ZakatResult {
  final ZakatStatus status;
  final double net, nisab, due;
  const ZakatResult(this.status, this.net, this.nisab, this.due);
}

ZakatResult calculateZakat(ZakatInput i, [ZakatMethod m = const ZakatMethod()]) {
  final net = i.cash + i.goods + i.receivables - i.debts;
  final nisab = m.nisabGoldGrams * i.goldPricePerGram;
  final shownNet = net < 0 ? 0.0 : net;
  if (i.goldPricePerGram <= 0) return ZakatResult(ZakatStatus.needPrice, shownNet, 0, 0);
  if (net < nisab) return ZakatResult(ZakatStatus.belowNisab, shownNet, nisab, 0);
  if (!i.hawlPassed) return ZakatResult(ZakatStatus.hawlNotPassed, shownNet, nisab, 0);
  return ZakatResult(ZakatStatus.due, net, nisab, net * m.rate);
}
