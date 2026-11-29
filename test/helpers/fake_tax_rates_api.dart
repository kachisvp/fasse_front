import 'package:fasse_front/features/tax_rates/tax_rate.dart';
import 'package:fasse_front/features/tax_rates/tax_rates_api.dart';
import 'package:fasse_front/shared/models/tax_category.dart';

/// 伝票画面のテスト用の消費税率 API。税区分で絞り込んだ結果を返す。
class FakeTaxRatesApi implements TaxRatesApi {
  FakeTaxRatesApi(this.taxRates);

  final List<TaxRate> taxRates;

  @override
  Future<List<TaxRate>> list({TaxCategory? taxCategory}) async => [
    for (final t in taxRates)
      if (taxCategory == null || t.taxCategory == taxCategory) t,
  ];

  @override
  Future<TaxRate> create(TaxRate taxRate) => throw UnimplementedError();

  @override
  Future<TaxRate> update(TaxRate taxRate) => throw UnimplementedError();

  @override
  Future<void> delete(TaxCategory taxCategory, String validFrom) =>
      throw UnimplementedError();
}

final standardRate = TaxRate(
  taxCategory: TaxCategory.standard,
  description: '標準税率',
  rate: 0.1,
  validFrom: '2019-10-01',
);
final reducedRate = TaxRate(
  taxCategory: TaxCategory.reduced,
  description: '軽減税率',
  rate: 0.08,
  validFrom: '2019-10-01',
);
