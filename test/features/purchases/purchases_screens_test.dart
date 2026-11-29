import 'package:fasse_front/features/items/item.dart';
import 'package:fasse_front/features/purchases/purchase.dart';
import 'package:fasse_front/features/purchases/purchase_detail.dart';
import 'package:fasse_front/features/purchases/purchase_form_screen.dart';
import 'package:fasse_front/features/purchases/purchases_list_screen.dart';
import 'package:fasse_front/features/suppliers/supplier.dart';
import 'package:fasse_front/shared/models/tax_category.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_tax_rates_api.dart';
import '../../helpers/screen_test_helpers.dart';
import 'fakes.dart';

final _yamada = Supplier(id: 1, supplierName: '山田商店');
final _closed = Supplier(id: 2, supplierName: '閉店商店', isActive: false);
final _apple = Item(
  id: 10,
  itemName: 'りんご',
  unit: '個',
  standardPrice: 100,
  taxCategory: TaxCategory.reduced,
);
final _oldItem = Item(
  id: 11,
  itemName: '旧品目',
  unit: '個',
  taxCategory: TaxCategory.reduced,
  isActive: false,
);

Purchase _purchase(String id, String date, int supplierId, num total) =>
    Purchase(
      id: id,
      purchaseNo: 'P-$id',
      supplierId: supplierId,
      purchaseDate: date,
      subtotal: total,
      taxAmount: 0,
      totalAmount: total,
      details: const [],
    );

void main() {
  group('Purchase / PurchaseDetail', () {
    test('fromJson / toJson', () {
      final purchase = Purchase.fromJson({
        'id': 'abc',
        'purchase_no': 'P-1',
        'supplier_id': 1,
        'purchase_date': '2026-11-20',
        'delivery_date': null,
        'subtotal': 1000,
        'tax_amount': 80,
        'total_amount': 1080,
        'remarks': 'メモ',
        'details': [
          {
            'id': 'd1',
            'item_id': 10,
            'quantity': 10,
            'unit_price': 100,
            'amount': 1000,
            'tax_rate': 0.08,
          },
        ],
      });

      expect(purchase.details.single.itemId, 10);
      expect(purchase.toJson(), {
        'supplier_id': 1,
        'purchase_date': '2026-11-20',
        'delivery_date': null,
        'subtotal': 1000,
        'tax_amount': 80,
        'total_amount': 1080,
        'remarks': 'メモ',
        'details': [
          {
            'item_id': 10,
            'quantity': 10,
            'unit_price': 100,
            'amount': 1000,
            'tax_rate': 0.08,
          },
        ],
      });
    });

    test('detailsが無い場合は空の明細とする', () {
      final purchase = Purchase.fromJson({
        'supplier_id': 1,
        'purchase_date': '2026-11-20',
        'subtotal': 0,
        'tax_amount': 0,
        'total_amount': 0,
      });

      expect(purchase.details, isEmpty);
    });
  });

  group('PurchasesListScreen', () {
    Future<FakePurchasesApi> pumpList(
      WidgetTester tester, {
      List<Purchase> purchases = const [],
    }) async {
      final api = FakePurchasesApi(purchases: purchases);
      await pumpScreen(
        tester,
        PurchasesListScreen(
          purchasesApi: api,
          suppliersApi: FakeSuppliersApi([_yamada, _closed]),
          today: DateTime(2026, 11, 29),
        ),
      );
      return api;
    }

    testWidgets('初期表示は直近7日分を取得し、列と値が表示される', (tester) async {
      final api = await pumpList(
        tester,
        purchases: [_purchase('1', '2026-11-25', 2, 12345)],
      );

      expect(api.listCalls.single, (
        DateTime(2026, 11, 22),
        DateTime(2026, 11, 29),
      ));
      for (final label in ['仕入番号', '仕入日', '仕入先', '納品日', '小計', '消費税', '合計']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('2026-11-22 〜 2026-11-29'), findsOneWidget);
      // 論理削除済みの仕入先も名称を表示し、金額は3桁区切り
      expect(find.text('閉店商店'), findsOneWidget);
      expect(find.text('12,345'), findsNWidgets(2));
    });

    testWidgets('仕入日の新しい順に表示し、仕入先が解決できない場合は「不明」と表示する', (tester) async {
      await pumpList(
        tester,
        purchases: [
          _purchase('1', '2026-11-23', 1, 100),
          _purchase('2', '2026-11-28', 99, 200),
        ],
      );

      final newer = tester.getTopLeft(find.text('P-2')).dy;
      final older = tester.getTopLeft(find.text('P-1')).dy;
      expect(newer, lessThan(older));
      expect(find.text('不明'), findsOneWidget);
    });

    testWidgets('0件のときは文言が表示される', (tester) async {
      await pumpList(tester);

      expect(find.text('該当する仕入伝票がありません'), findsOneWidget);
    });

    testWidgets('検索で再取得され、クリアで期間が直近7日に戻る', (tester) async {
      final api = await pumpList(tester);

      await tester.tap(find.text('検索'));
      await tester.pumpAndSettle();
      expect(api.listCalls, hasLength(2));

      await tester.tap(find.text('クリア'));
      await tester.pumpAndSettle();
      // クリアだけでは一覧を取り直さない
      expect(api.listCalls, hasLength(2));
      expect(find.text('2026-11-22 〜 2026-11-29'), findsOneWidget);
    });

    testWidgets('行の選択で変更・削除が有効になり、削除を確定すると削除APIが呼ばれる', (tester) async {
      final api = await pumpList(
        tester,
        purchases: [_purchase('1', '2026-11-25', 1, 100)],
      );
      expect(buttonOf(tester, '変更').onPressed, isNull);
      expect(buttonOf(tester, '削除').onPressed, isNull);

      await selectRow(tester, 'P-1');
      expect(buttonOf(tester, '変更').onPressed, isNotNull);

      await confirmDelete(tester);
      expect(api.deletedIds, ['1']);
      expect(api.listCalls, hasLength(2));
    });
  });

  group('PurchaseFormScreen', () {
    Future<FakePurchasesApi> pumpForm(
      WidgetTester tester, {
      Purchase? existing,
      List<Item>? items,
    }) async {
      final api = FakePurchasesApi(existing: existing);
      await pumpScreen(
        tester,
        PurchaseFormScreen(
          purchaseId: existing?.id,
          purchasesApi: api,
          suppliersApi: FakeSuppliersApi([_yamada, _closed]),
          itemsApi: FakeItemsApi(items ?? [_apple, _oldItem]),
          taxRatesApi: FakeTaxRatesApi([standardRate, reducedRate]),
        ),
      );
      return api;
    }

    Future<void> selectSupplier(WidgetTester tester) async {
      await tester.tap(find.text('仕入先 *'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('山田商店').last);
      await tester.pumpAndSettle();
    }

    Future<void> addLine(
      WidgetTester tester, {
      required String quantity,
    }) async {
      await tester.tap(find.text('明細行を追加'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<Item>).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('りんご').last);
      await tester.pumpAndSettle();
      // 明細行の入力欄は [数量, 単価] の順。単価は品目の標準単価が入る
      final fields = find.descendant(
        of: find.byType(Table),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(fields.at(fields.evaluate().length - 2), quantity);
      await tester.pumpAndSettle();
    }

    testWidgets('明細が0件の場合は送信されない', (tester) async {
      final api = await pumpForm(tester);
      await selectSupplier(tester);

      await tester.tap(find.text('登録'));
      await tester.pumpAndSettle();

      expect(api.created, isEmpty);
      expect(find.text('明細行を1件以上追加してください'), findsOneWidget);
    });

    testWidgets('仕入先が未選択の場合は送信されない', (tester) async {
      final api = await pumpForm(tester);

      await tester.tap(find.text('登録'));
      await tester.pumpAndSettle();

      expect(api.created, isEmpty);
      expect(find.text('仕入先を選択してください'), findsOneWidget);
    });

    testWidgets('論理削除済みの品目・仕入先は新しい選択肢に表示されない', (tester) async {
      await pumpForm(tester);

      await tester.tap(find.text('仕入先 *'));
      await tester.pumpAndSettle();
      expect(find.textContaining('閉店商店'), findsNothing);
      await tester.tap(find.text('山田商店').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('明細行を追加'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<Item>).last);
      await tester.pumpAndSettle();
      expect(find.textContaining('旧品目'), findsNothing);
    });

    testWidgets('明細行を追加・削除でき、登録でヘッダと明細が1回のリクエストで送信される', (tester) async {
      final api = await pumpForm(tester);
      await selectSupplier(tester);
      await addLine(tester, quantity: '3');
      await addLine(tester, quantity: '5');

      await tester.tap(find.byTooltip('明細行を削除').first);
      await tester.pumpAndSettle();
      expect(find.byTooltip('明細行を削除'), findsOneWidget);

      await tester.tap(find.text('登録'));
      await tester.pumpAndSettle();

      final sent = api.created.single;
      expect(sent.supplierId, 1);
      expect(sent.details, hasLength(1));
      expect(sent.details.single.quantity, 5);
      expect(sent.details.single.unitPrice, 100);
      expect(sent.details.single.taxRate, 0.08);
      // 500 × 8% = 40
      expect(sent.subtotal, 500);
      expect(sent.taxAmount, 40);
      expect(sent.totalAmount, 540);
    });

    testWidgets('変更画面では既存の明細を表示し、論理削除済みの品目は「(取扱終了)」付きで表示する', (tester) async {
      final existing = Purchase(
        id: 'p1',
        supplierId: 2,
        purchaseDate: '2026-11-20',
        subtotal: 200,
        taxAmount: 16,
        totalAmount: 216,
        details: [
          PurchaseDetail(
            itemId: 11,
            quantity: 2,
            unitPrice: 100,
            amount: 200,
            taxRate: 0.08,
          ),
        ],
      );
      final api = await pumpForm(tester, existing: existing);

      expect(find.text('仕入伝票の変更'), findsOneWidget);
      expect(find.text('旧品目(取扱終了)'), findsOneWidget);
      expect(find.text('閉店商店(廃止)'), findsOneWidget);
      expect(find.text('8%'), findsOneWidget);

      await tester.tap(find.text('更新'));
      await tester.pumpAndSettle();

      expect(api.updated.single.$1, 'p1');
      expect(api.updated.single.$2.details.single.itemId, 11);
    });

    testWidgets('有効な税率が無い場合は明細行にエラーが表示され、送信されない', (tester) async {
      final standardItem = Item(
        id: 20,
        itemName: '洗剤',
        unit: '本',
        taxCategory: TaxCategory.exempt,
      );
      final api = await pumpForm(tester, items: [standardItem]);
      await selectSupplier(tester);

      await tester.tap(find.text('明細行を追加'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<Item>).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('洗剤').last);
      await tester.pumpAndSettle();

      expect(find.text('エラー'), findsOneWidget);
      expect(find.textContaining('1行目: 非課税の'), findsOneWidget);

      await tester.tap(find.text('登録'));
      await tester.pumpAndSettle();
      expect(api.created, isEmpty);
    });
  });
}
