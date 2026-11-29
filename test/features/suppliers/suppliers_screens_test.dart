import 'package:fasse_front/features/suppliers/supplier.dart';
import 'package:fasse_front/features/suppliers/supplier_form_screen.dart';
import 'package:fasse_front/features/suppliers/suppliers_api.dart';
import 'package:fasse_front/features/suppliers/suppliers_list_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/screen_test_helpers.dart';

class _FakeSuppliersApi implements SuppliersApi {
  _FakeSuppliersApi(this.suppliers);

  final List<Supplier> suppliers;
  int listCount = 0;
  final List<int> deletedIds = [];
  final List<Supplier> created = [];

  @override
  Future<List<Supplier>> list() async {
    listCount++;
    return suppliers;
  }

  @override
  Future<Supplier> create(Supplier supplier) async {
    created.add(supplier);
    return supplier;
  }

  @override
  Future<Supplier> update(int id, Supplier supplier) async => supplier;

  @override
  Future<void> delete(int id) async => deletedIds.add(id);
}

final _shop = Supplier(
  id: 7,
  supplierName: '山田商店',
  postalCode: '100-0001',
  phoneNumber: '03-0000-0000',
);

void main() {
  group('SuppliersListScreen', () {
    testWidgets('一覧の列と値が表示される', (tester) async {
      await pumpScreen(
        tester,
        SuppliersListScreen(api: _FakeSuppliersApi([_shop])),
      );

      for (final label in ['仕入先名', '郵便番号', '住所', '電話番号', 'メールアドレス', '状態']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('山田商店'), findsOneWidget);
      expect(find.text('100-0001'), findsOneWidget);
      expect(find.text('有効'), findsOneWidget);
    });

    testWidgets('行の選択で変更・削除が有効になり、削除を確定すると削除APIが呼ばれる', (tester) async {
      final api = _FakeSuppliersApi([_shop]);
      await pumpScreen(tester, SuppliersListScreen(api: api));
      expect(buttonOf(tester, '変更').onPressed, isNull);
      expect(buttonOf(tester, '削除').onPressed, isNull);

      await selectRow(tester, '山田商店');
      expect(buttonOf(tester, '変更').onPressed, isNotNull);

      await confirmDelete(tester);
      expect(api.deletedIds, [7]);
      expect(api.listCount, 2);
    });

    testWidgets('検索で一覧が取り直される', (tester) async {
      final api = _FakeSuppliersApi([_shop]);
      await pumpScreen(tester, SuppliersListScreen(api: api));

      await tester.tap(find.text('検索'));
      await tester.pumpAndSettle();

      expect(api.listCount, 2);
    });
  });

  group('SupplierFormScreen', () {
    testWidgets('仕入先名が未入力の場合は送信されない', (tester) async {
      final api = _FakeSuppliersApi([]);
      await pumpScreen(tester, SupplierFormScreen(api: api));

      await tester.tap(find.text('登録'));
      await tester.pumpAndSettle();

      expect(api.created, isEmpty);
      expect(find.text('仕入先名を入力してください'), findsOneWidget);
    });

    testWidgets('未入力の任意項目はnullとして登録される', (tester) async {
      final api = _FakeSuppliersApi([]);
      await pumpScreen(tester, SupplierFormScreen(api: api));

      await tester.enterText(
        find.widgetWithText(TextFormField, '仕入先名 *'),
        '佐藤青果',
      );
      await tester.tap(find.text('登録'));
      await tester.pumpAndSettle();

      expect(api.created.single.supplierName, '佐藤青果');
      expect(api.created.single.postalCode, isNull);
      expect(api.created.single.email, isNull);
    });
  });
}
