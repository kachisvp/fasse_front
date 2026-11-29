import 'package:fasse_front/features/tax_rates/tax_rate.dart';
import 'package:fasse_front/features/tax_rates/tax_rate_form_screen.dart';
import 'package:fasse_front/features/tax_rates/tax_rates_api.dart';
import 'package:fasse_front/features/tax_rates/tax_rates_list_screen.dart';
import 'package:fasse_front/shared/models/tax_category.dart';
import 'package:fasse_front/shared/utils/number_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/screen_test_helpers.dart';

class _FakeTaxRatesApi implements TaxRatesApi {
  _FakeTaxRatesApi(this.taxRates);

  final List<TaxRate> taxRates;
  final List<String> deleted = [];
  final List<TaxRate> created = [];

  @override
  Future<List<TaxRate>> list({TaxCategory? taxCategory}) async => taxRates;

  @override
  Future<TaxRate> create(TaxRate taxRate) async {
    created.add(taxRate);
    return taxRate;
  }

  @override
  Future<TaxRate> update(TaxRate taxRate) async => taxRate;

  @override
  Future<void> delete(TaxCategory taxCategory, String validFrom) async =>
      deleted.add('${taxCategory.apiValue}/$validFrom');
}

final _reduced = TaxRate(
  taxCategory: TaxCategory.reduced,
  description: '軽減税率',
  rate: 0.08,
  validFrom: '2019-10-01',
);

void main() {
  group('formatRate', () {
    test('税率を百分率で表示する', () {
      expect(formatRate(0.1), '10%');
      expect(formatRate(0.08), '8%');
      expect(formatRate(0), '0%');
      expect(formatRate(0.025), '2.5%');
    });
  });

  group('TaxRatesListScreen', () {
    testWidgets('一覧の列と値が表示される', (tester) async {
      await pumpScreen(
        tester,
        TaxRatesListScreen(api: _FakeTaxRatesApi([_reduced])),
      );

      for (final label in ['税区分', '説明', '税率', '適用開始日', '適用終了日']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('8%'), findsOneWidget);
      expect(find.text('2019-10-01'), findsOneWidget);
    });

    testWidgets('削除を確定すると税区分と適用開始日で削除APIが呼ばれる', (tester) async {
      final api = _FakeTaxRatesApi([_reduced]);
      await pumpScreen(tester, TaxRatesListScreen(api: api));

      await selectRow(tester, '2019-10-01');
      await confirmDelete(tester);

      expect(api.deleted, ['REDUCED/2019-10-01']);
    });
  });

  group('TaxRateFormScreen', () {
    testWidgets('必須項目が未入力の場合は送信されない', (tester) async {
      final api = _FakeTaxRatesApi([]);
      await pumpScreen(tester, TaxRateFormScreen(api: api));

      await tester.tap(find.text('登録'));
      await tester.pumpAndSettle();

      expect(api.created, isEmpty);
      expect(find.text('税区分を選択してください'), findsOneWidget);
      expect(find.text('説明を入力してください'), findsOneWidget);
      expect(find.text('税率を入力してください'), findsOneWidget);
      expect(find.text('適用開始日を選択してください'), findsOneWidget);
    });

    testWidgets('変更画面では税区分と適用開始日を変更できない', (tester) async {
      await pumpScreen(
        tester,
        TaxRateFormScreen(api: _FakeTaxRatesApi([]), taxRate: _reduced),
      );

      final dropdown = tester.widget<DropdownButton<TaxCategory>>(
        find.byType(DropdownButton<TaxCategory>),
      );
      expect(dropdown.onChanged, isNull);
      final validFrom = tester.widget<InkWell>(
        find.ancestor(
          of: find.text('2019-10-01'),
          matching: find.byType(InkWell),
        ),
      );
      expect(validFrom.onTap, isNull);
    });
  });
}
