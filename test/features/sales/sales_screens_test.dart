import 'package:fasse_front/features/menus/menu.dart';
import 'package:fasse_front/features/menus/menus_api.dart';
import 'package:fasse_front/features/sales/sales_api.dart';
import 'package:fasse_front/features/sales/sales_detail.dart';
import 'package:fasse_front/features/sales/sales_form_screen.dart';
import 'package:fasse_front/features/sales/sales_list_screen.dart';
import 'package:fasse_front/features/sales/sales_order.dart';
import 'package:fasse_front/shared/models/tax_category.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_tax_rates_api.dart';
import '../../helpers/screen_test_helpers.dart';

class _FakeSalesApi implements SalesApi {
  _FakeSalesApi({this.salesList = const [], this.existing});

  final List<SalesOrder> salesList;
  final SalesOrder? existing;
  final List<(DateTime, DateTime)> listCalls = [];
  final List<SalesOrder> created = [];
  final List<(String, SalesOrder)> updated = [];
  final List<String> deletedIds = [];

  @override
  Future<List<SalesOrder>> list({
    required DateTime from,
    required DateTime to,
  }) async {
    listCalls.add((from, to));
    return salesList;
  }

  @override
  Future<SalesOrder> get(String id) async => existing!;

  @override
  Future<SalesOrder> create(SalesOrder sales) async {
    created.add(sales);
    return sales;
  }

  @override
  Future<SalesOrder> update(String id, SalesOrder sales) async {
    updated.add((id, sales));
    return sales;
  }

  @override
  Future<void> delete(String id) async => deletedIds.add(id);
}

class _FakeMenusApi implements MenusApi {
  _FakeMenusApi(this.menus);

  final List<Menu> menus;

  @override
  Future<List<Menu>> list() async => menus;

  @override
  Future<Menu> create(Menu menu) => throw UnimplementedError();

  @override
  Future<Menu> update(int id, Menu menu) => throw UnimplementedError();

  @override
  Future<void> delete(int id) => throw UnimplementedError();
}

final _ramen = Menu(
  id: 1,
  menuName: 'ラーメン',
  category: '麺類',
  standardPrice: 800,
  taxCategory: TaxCategory.standard,
);
final _oldMenu = Menu(
  id: 2,
  menuName: '旧メニュー',
  category: '麺類',
  standardPrice: 500,
  taxCategory: TaxCategory.standard,
  isActive: false,
);

SalesOrder _sales(String id, String businessDate, num total) => SalesOrder(
  id: id,
  salesNo: 'S-$id',
  salesDatetime: '${businessDate}T19:30:00+09:00',
  businessDate: businessDate,
  tableNo: 'A1',
  customerCount: 2,
  subtotal: total,
  taxAmount: 0,
  totalAmount: total,
  paymentMethod: '現金',
  details: const [],
);

void main() {
  group('SalesOrder / SalesDetail', () {
    test('fromJson / toJson', () {
      final sales = SalesOrder.fromJson({
        'id': 's1',
        'sales_no': 'S-1',
        'sales_datetime': '2026-11-20T19:30:00+09:00',
        'business_date': '2026-11-20',
        'table_no': 'A1',
        'customer_count': 3,
        'subtotal': 1600,
        'tax_amount': 160,
        'discount_amount': 100,
        'total_amount': 1660,
        'payment_method': '現金',
        'remarks': null,
        'details': [
          {
            'id': 'd1',
            'menu_id': 1,
            'quantity': 2,
            'unit_price': 800,
            'amount': 1600,
            'tax_rate': 0.1,
          },
        ],
      });

      expect(sales.toJson(), {
        'sales_datetime': '2026-11-20T19:30:00+09:00',
        'business_date': '2026-11-20',
        'table_no': 'A1',
        'customer_count': 3,
        'subtotal': 1600,
        'tax_amount': 160,
        'discount_amount': 100,
        'total_amount': 1660,
        'payment_method': '現金',
        'remarks': null,
        'details': [
          {
            'menu_id': 1,
            'quantity': 2,
            'unit_price': 800,
            'amount': 1600,
            'tax_rate': 0.1,
          },
        ],
      });
    });

    test('値引き額・人数が無い場合は既定値(0・1)とする', () {
      final sales = SalesOrder.fromJson({
        'sales_datetime': '2026-11-20T19:30:00+09:00',
        'business_date': '2026-11-20',
        'subtotal': 0,
        'tax_amount': 0,
        'total_amount': 0,
        'payment_method': '現金',
      });

      expect(sales.discountAmount, 0);
      expect(sales.customerCount, 1);
      expect(sales.details, isEmpty);
    });
  });

  group('SalesListScreen', () {
    Future<_FakeSalesApi> pumpList(
      WidgetTester tester, {
      List<SalesOrder> salesList = const [],
    }) async {
      final api = _FakeSalesApi(salesList: salesList);
      await pumpScreen(
        tester,
        SalesListScreen(salesApi: api, today: DateTime(2026, 11, 29)),
      );
      return api;
    }

    testWidgets('初期表示は直近7日分を取得し、列と値が表示される', (tester) async {
      final api = await pumpList(
        tester,
        salesList: [_sales('1', '2026-11-25', 4321)],
      );

      expect(api.listCalls.single, (
        DateTime(2026, 11, 22),
        DateTime(2026, 11, 29),
      ));
      for (final label in ['売上番号', '営業日', '売上日時', '卓番', '人数', '支払方法', '合計']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('2026-11-25 19:30'), findsOneWidget);
      expect(find.text('4,321'), findsOneWidget);
    });

    testWidgets('営業日の新しい順に表示する', (tester) async {
      await pumpList(
        tester,
        salesList: [
          _sales('1', '2026-11-23', 100),
          _sales('2', '2026-11-28', 200),
        ],
      );

      final newer = tester.getTopLeft(find.text('S-2')).dy;
      final older = tester.getTopLeft(find.text('S-1')).dy;
      expect(newer, lessThan(older));
    });

    testWidgets('0件のときは文言が表示される', (tester) async {
      await pumpList(tester);

      expect(find.text('該当する売上伝票がありません'), findsOneWidget);
    });

    testWidgets('検索で再取得され、クリアだけでは再取得されない', (tester) async {
      final api = await pumpList(tester);

      await tester.tap(find.text('検索'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('クリア'));
      await tester.pumpAndSettle();

      expect(api.listCalls, hasLength(2));
      expect(find.text('2026-11-22 〜 2026-11-29'), findsOneWidget);
    });

    testWidgets('行の選択で変更・削除が有効になり、削除を確定すると削除APIが呼ばれる', (tester) async {
      final api = await pumpList(
        tester,
        salesList: [_sales('1', '2026-11-25', 100)],
      );
      expect(buttonOf(tester, '削除').onPressed, isNull);

      await selectRow(tester, 'S-1');
      expect(buttonOf(tester, '変更').onPressed, isNotNull);

      await confirmDelete(tester);
      expect(api.deletedIds, ['1']);
    });
  });

  group('SalesFormScreen', () {
    Future<_FakeSalesApi> pumpForm(
      WidgetTester tester, {
      SalesOrder? existing,
    }) async {
      final api = _FakeSalesApi(existing: existing);
      await pumpScreen(
        tester,
        SalesFormScreen(
          salesId: existing?.id,
          salesApi: api,
          menusApi: _FakeMenusApi([_ramen, _oldMenu]),
          taxRatesApi: FakeTaxRatesApi([standardRate, reducedRate]),
        ),
      );
      return api;
    }

    Future<void> selectPaymentMethod(WidgetTester tester, String method) async {
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text(method).last);
      await tester.pumpAndSettle();
    }

    Future<void> addRamen(
      WidgetTester tester, {
      required String quantity,
    }) async {
      await tester.tap(find.text('明細行を追加'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<Menu>).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('ラーメン').last);
      await tester.pumpAndSettle();
      final fields = find.descendant(
        of: find.byType(Table),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(fields.at(fields.evaluate().length - 2), quantity);
      await tester.pumpAndSettle();
    }

    testWidgets('支払方法が未選択の場合は送信されない', (tester) async {
      final api = await pumpForm(tester);
      await addRamen(tester, quantity: '1');

      await tester.tap(find.text('登録'));
      await tester.pumpAndSettle();

      expect(api.created, isEmpty);
      expect(find.text('支払方法を選択してください'), findsOneWidget);
    });

    testWidgets('明細が0件の場合は送信されない', (tester) async {
      final api = await pumpForm(tester);
      await selectPaymentMethod(tester, '現金');

      await tester.tap(find.text('登録'));
      await tester.pumpAndSettle();

      expect(api.created, isEmpty);
      expect(find.text('明細行を1件以上追加してください'), findsOneWidget);
    });

    testWidgets('支払方法は固定リストから選ぶ', (tester) async {
      await pumpForm(tester);

      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();

      for (final method in ['現金', 'クレジット', '電子マネー']) {
        expect(find.text(method), findsWidgets, reason: method);
      }
    });

    testWidgets('論理削除済みのメニューは新しい選択肢に表示されない', (tester) async {
      await pumpForm(tester);

      await tester.tap(find.text('明細行を追加'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<Menu>));
      await tester.pumpAndSettle();

      expect(find.text('ラーメン'), findsWidgets);
      expect(find.textContaining('旧メニュー'), findsNothing);
    });

    testWidgets('値引き額が合計に反映され、登録でヘッダと明細が1回のリクエストで送信される', (tester) async {
      final api = await pumpForm(tester);
      await selectPaymentMethod(tester, 'クレジット');
      await addRamen(tester, quantity: '2');
      await tester.enterText(find.widgetWithText(TextFormField, '値引き額'), '100');
      await tester.pumpAndSettle();

      // 小計 1,600 + 消費税 160 − 値引き 100 = 1,660
      expect(find.text('1,660'), findsOneWidget);

      await tester.tap(find.text('登録'));
      await tester.pumpAndSettle();

      final sent = api.created.single;
      expect(sent.paymentMethod, 'クレジット');
      expect(sent.details.single.menuId, 1);
      expect(sent.details.single.quantity, 2);
      expect(sent.details.single.taxRate, 0.1);
      expect(sent.subtotal, 1600);
      expect(sent.taxAmount, 160);
      expect(sent.discountAmount, 100);
      expect(sent.totalAmount, 1660);
    });

    testWidgets('変更画面では論理削除済みのメニューを「(取扱終了)」付きで表示する', (tester) async {
      final existing = SalesOrder(
        id: 's1',
        salesDatetime: '2026-11-20T19:30:00+09:00',
        businessDate: '2026-11-20',
        subtotal: 500,
        taxAmount: 50,
        totalAmount: 550,
        paymentMethod: '現金',
        details: [
          SalesDetail(
            menuId: 2,
            quantity: 1,
            unitPrice: 500,
            amount: 500,
            taxRate: 0.1,
          ),
        ],
      );
      final api = await pumpForm(tester, existing: existing);

      expect(find.text('売上伝票の変更'), findsOneWidget);
      expect(find.text('旧メニュー(取扱終了)'), findsOneWidget);

      await tester.tap(find.text('更新'));
      await tester.pumpAndSettle();

      expect(api.updated.single.$1, 's1');
      expect(api.updated.single.$2.details.single.menuId, 2);
    });
  });
}
