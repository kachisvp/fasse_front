import 'package:fasse_front/features/items/item.dart';
import 'package:fasse_front/features/items/item_form_screen.dart';
import 'package:fasse_front/features/items/items_api.dart';
import 'package:fasse_front/features/items/items_list_screen.dart';
import 'package:fasse_front/shared/models/tax_category.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeItemsApi implements ItemsApi {
  _FakeItemsApi(this.items);

  List<Item> items;
  int listCount = 0;
  final List<int> deletedIds = [];
  final List<Item> created = [];

  @override
  Future<List<Item>> list() async {
    listCount++;
    return items;
  }

  @override
  Future<Item> create(Item item) async {
    created.add(item);
    return item;
  }

  @override
  Future<Item> update(int id, Item item) async => item;

  @override
  Future<void> delete(int id) async => deletedIds.add(id);
}

final _apple = Item(
  id: 1,
  itemName: 'りんご',
  unit: '個',
  standardPrice: 120,
  taxCategory: TaxCategory.reduced,
);
final _sugar = Item(
  id: 2,
  itemName: '砂糖',
  unit: 'kg',
  taxCategory: TaxCategory.standard,
  isActive: false,
);

Future<void> _pump(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(1400, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
  await tester.pumpAndSettle();
}

ButtonStyleButton _button(WidgetTester tester, String label) =>
    tester.widget<ButtonStyleButton>(
      find.ancestor(
        of: find.text(label),
        matching: find.bySubtype<ButtonStyleButton>(),
      ),
    );

Future<void> _selectRow(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pump(kDoubleTapTimeout);
}

void main() {
  group('ItemsListScreen', () {
    testWidgets('一覧の列と値が表示される', (tester) async {
      await _pump(
        tester,
        ItemsListScreen(api: _FakeItemsApi([_apple, _sugar])),
      );

      for (final label in ['品目名', '単位', '標準単価(税抜)', '税区分', '状態']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('りんご'), findsOneWidget);
      expect(find.text('120'), findsOneWidget);
      expect(find.text('軽減税率'), findsOneWidget);
      expect(find.text('有効'), findsOneWidget);
      expect(find.text('廃止'), findsOneWidget);
    });

    testWidgets('行が未選択のときは変更・削除が無効で、選択すると有効になる', (tester) async {
      await _pump(tester, ItemsListScreen(api: _FakeItemsApi([_apple])));

      expect(_button(tester, '変更').onPressed, isNull);
      expect(_button(tester, '削除').onPressed, isNull);
      expect(_button(tester, '追加').onPressed, isNotNull);

      await _selectRow(tester, 'りんご');

      expect(_button(tester, '変更').onPressed, isNotNull);
      expect(_button(tester, '削除').onPressed, isNotNull);
    });

    testWidgets('検索で一覧が取り直され、選択が解除される', (tester) async {
      final api = _FakeItemsApi([_apple]);
      await _pump(tester, ItemsListScreen(api: api));
      await _selectRow(tester, 'りんご');
      expect(api.listCount, 1);

      await tester.tap(find.text('検索'));
      await tester.pumpAndSettle();

      expect(api.listCount, 2);
      expect(_button(tester, '変更').onPressed, isNull);
    });

    testWidgets('追加で登録画面、変更で選択行の変更画面が開く', (tester) async {
      await _pump(tester, ItemsListScreen(api: _FakeItemsApi([_apple])));

      await tester.tap(find.text('追加'));
      await tester.pumpAndSettle();
      expect(find.text('品目の追加'), findsOneWidget);
      await tester.tap(find.text('キャンセル'));
      await tester.pumpAndSettle();

      await _selectRow(tester, 'りんご');
      await tester.tap(find.text('変更'));
      await tester.pumpAndSettle();
      expect(find.text('品目の変更'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'りんご'), findsOneWidget);
    });

    testWidgets('削除は確認ダイアログで確定すると削除APIが呼ばれる', (tester) async {
      final api = _FakeItemsApi([_apple]);
      await _pump(tester, ItemsListScreen(api: api));
      await _selectRow(tester, 'りんご');

      await tester.tap(find.text('削除'));
      await tester.pumpAndSettle();
      expect(find.text('「りんご」を削除しますか？'), findsOneWidget);
      // ダイアログ内の [削除] で確定する
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('削除'),
        ),
      );
      await tester.pumpAndSettle();

      expect(api.deletedIds, [1]);
      expect(api.listCount, 2);
    });

    testWidgets('削除の確認でキャンセルすると削除APIは呼ばれない', (tester) async {
      final api = _FakeItemsApi([_apple]);
      await _pump(tester, ItemsListScreen(api: api));
      await _selectRow(tester, 'りんご');

      await tester.tap(find.text('削除'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('キャンセル'));
      await tester.pumpAndSettle();

      expect(api.deletedIds, isEmpty);
    });
  });

  group('ItemFormScreen', () {
    testWidgets('必須項目が未入力の場合は送信されない', (tester) async {
      final api = _FakeItemsApi([]);
      await _pump(tester, ItemFormScreen(api: api));

      await tester.tap(find.text('登録'));
      await tester.pumpAndSettle();

      expect(api.created, isEmpty);
      expect(find.text('品目名を入力してください'), findsOneWidget);
      expect(find.text('単位を入力してください'), findsOneWidget);
      expect(find.text('税区分を選択してください'), findsOneWidget);
    });

    testWidgets('必須項目を入力すると登録APIが呼ばれる', (tester) async {
      final api = _FakeItemsApi([]);
      await _pump(tester, ItemFormScreen(api: api));

      await tester.enterText(
        find.widgetWithText(TextFormField, '品目名 *'),
        'みかん',
      );
      await tester.enterText(find.widgetWithText(TextFormField, '単位 *'), '個');
      await tester.tap(find.text('税区分 *'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('軽減税率').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('登録'));
      await tester.pumpAndSettle();

      expect(api.created, hasLength(1));
      expect(api.created.single.itemName, 'みかん');
      expect(api.created.single.taxCategory, TaxCategory.reduced);
      expect(api.created.single.standardPrice, isNull);
    });
  });
}
