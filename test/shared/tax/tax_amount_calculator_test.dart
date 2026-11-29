import 'package:fasse_front/shared/tax/tax_amount_calculator.dart';
import 'package:fasse_front/shared/tax/taxable_line.dart';
import 'package:flutter_test/flutter_test.dart';

/// docs/specs/tax-calculation/design.md「3. 消費税額の計算」
void main() {
  group('taxAmount', () {
    test('同じ税率の明細は合計してから1回だけ切り捨てる', () {
      // 明細ごとに切り捨てると 7.92→7 が 3 件で 21 になるが、
      // 合計してから切り捨てると 23.76→23 になる
      const lines = [
        TaxableLine(amount: 99, taxRate: 0.08),
        TaxableLine(amount: 99, taxRate: 0.08),
        TaxableLine(amount: 99, taxRate: 0.08),
      ];

      expect(TaxAmountCalculator.taxAmount(lines), 23);
    });

    test('税率が混在する場合は税率ごとに切り捨ててから合計する', () {
      const lines = [
        TaxableLine(amount: 105, taxRate: 0.1), // 10.5
        TaxableLine(amount: 105, taxRate: 0.1), // 10.5 → 標準税率の合計 21.0 → 21
        TaxableLine(amount: 99, taxRate: 0.08), // 7.92 → 7
        TaxableLine(amount: 500, taxRate: 0), // 0
      ];

      expect(TaxAmountCalculator.taxAmount(lines), 28);
    });

    test('明細が0件の場合は0', () {
      expect(TaxAmountCalculator.taxAmount(const []), 0);
    });
  });

  group('subtotal', () {
    test('明細の金額の合計', () {
      const lines = [
        TaxableLine(amount: 100, taxRate: 0.1),
        TaxableLine(amount: 250, taxRate: 0.08),
      ];

      expect(TaxAmountCalculator.subtotal(lines), 350);
    });

    test('明細が0件の場合は0', () {
      expect(TaxAmountCalculator.subtotal(const []), 0);
    });
  });

  group('totalAmount', () {
    const lines = [
      TaxableLine(amount: 1000, taxRate: 0.1),
      TaxableLine(amount: 99, taxRate: 0.08),
    ];

    test('小計 + 消費税額(値引き額を省略した場合は0)', () {
      // 1,099 + (100 + 7) = 1,206
      expect(TaxAmountCalculator.totalAmount(lines), 1206);
    });

    test('値引き額を差し引く', () {
      expect(TaxAmountCalculator.totalAmount(lines, discountAmount: 206), 1000);
    });
  });
}
