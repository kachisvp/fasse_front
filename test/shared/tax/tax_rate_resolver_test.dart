import 'package:fasse_front/features/tax_rates/tax_rate.dart';
import 'package:fasse_front/shared/models/tax_category.dart';
import 'package:fasse_front/shared/tax/tax_rate_resolver.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_tax_rates_api.dart';

/// 呼び出し回数を数える消費税率 API。
class _CountingTaxRatesApi extends FakeTaxRatesApi {
  _CountingTaxRatesApi(super.taxRates);

  final List<TaxCategory?> calls = [];

  @override
  Future<List<TaxRate>> list({TaxCategory? taxCategory}) {
    calls.add(taxCategory);
    return super.list(taxCategory: taxCategory);
  }
}

TaxRate _rate(TaxCategory category, num rate, String validFrom) => TaxRate(
  taxCategory: category,
  description: category.label,
  rate: rate,
  validFrom: validFrom,
);

/// docs/specs/tax-calculation/design.md「2. 税率の決定」
void main() {
  final rates = [
    _rate(TaxCategory.standard, 0.08, '2014-04-01'),
    _rate(TaxCategory.standard, 0.1, '2019-10-01'),
    _rate(TaxCategory.reduced, 0.08, '2019-10-01'),
  ];

  test('基準日以前で適用開始日が最も新しい税率を選ぶ', () async {
    final resolver = TaxRateResolver(api: FakeTaxRatesApi(rates));

    expect(
      await resolver.resolveRate(TaxCategory.standard, DateTime(2026, 11, 29)),
      0.1,
    );
    expect(
      await resolver.resolveRate(TaxCategory.standard, DateTime(2019, 9, 30)),
      0.08,
    );
  });

  test('基準日と適用開始日が同じ日の税率を選ぶ', () async {
    final resolver = TaxRateResolver(api: FakeTaxRatesApi(rates));

    expect(
      await resolver.resolveRate(TaxCategory.standard, DateTime(2019, 10, 1)),
      0.1,
    );
  });

  test('該当する税率が無い場合はTaxRateNotFoundExceptionを送出する', () async {
    final resolver = TaxRateResolver(api: FakeTaxRatesApi(rates));

    await expectLater(
      resolver.resolveRate(TaxCategory.reduced, DateTime(2019, 9, 30)),
      throwsA(
        isA<TaxRateNotFoundException>().having(
          (e) => e.toString(),
          'message',
          '軽減税率の2019-09-30時点で有効な消費税率が見つかりません。消費税率マスタを確認してください',
        ),
      ),
    );
    // 非課税もクライアント側で0を決め打ちせず、マスタに無ければエラーとする
    await expectLater(
      resolver.resolveRate(TaxCategory.exempt, DateTime(2026, 11, 29)),
      throwsA(isA<TaxRateNotFoundException>()),
    );
  });

  test('同じ税区分の2回目以降はAPIを呼ばず、clearCacheの後は再取得する', () async {
    final api = _CountingTaxRatesApi(rates);
    final resolver = TaxRateResolver(api: api);

    await resolver.resolveRate(TaxCategory.standard, DateTime(2026, 11, 29));
    await resolver.resolveRate(TaxCategory.standard, DateTime(2019, 9, 30));
    await resolver.resolveRate(TaxCategory.reduced, DateTime(2026, 11, 29));
    expect(api.calls, [TaxCategory.standard, TaxCategory.reduced]);

    resolver.clearCache();
    await resolver.resolveRate(TaxCategory.standard, DateTime(2026, 11, 29));
    expect(api.calls, hasLength(3));
  });
}
