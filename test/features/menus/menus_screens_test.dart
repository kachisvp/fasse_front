import 'package:fasse_front/features/menus/menu.dart';
import 'package:fasse_front/features/menus/menu_form_screen.dart';
import 'package:fasse_front/features/menus/menus_api.dart';
import 'package:fasse_front/features/menus/menus_list_screen.dart';
import 'package:fasse_front/shared/models/tax_category.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/screen_test_helpers.dart';

class _FakeMenusApi implements MenusApi {
  _FakeMenusApi(this.menus);

  final List<Menu> menus;
  int listCount = 0;
  final List<int> deletedIds = [];
  final List<Menu> created = [];

  @override
  Future<List<Menu>> list() async {
    listCount++;
    return menus;
  }

  @override
  Future<Menu> create(Menu menu) async {
    created.add(menu);
    return menu;
  }

  @override
  Future<Menu> update(int id, Menu menu) async => menu;

  @override
  Future<void> delete(int id) async => deletedIds.add(id);
}

final _ramen = Menu(
  id: 3,
  menuName: 'ラーメン',
  category: '麺類',
  standardPrice: 800,
  taxCategory: TaxCategory.standard,
);

void main() {
  group('MenusListScreen', () {
    testWidgets('一覧の列と値が表示される', (tester) async {
      await pumpScreen(tester, MenusListScreen(api: _FakeMenusApi([_ramen])));

      for (final label in ['メニュー名', 'カテゴリ', '標準価格(税抜)', '税区分', '状態']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('ラーメン'), findsOneWidget);
      expect(find.text('800'), findsOneWidget);
      expect(find.text('標準税率'), findsOneWidget);
    });

    testWidgets('行の選択で変更・削除が有効になり、削除を確定すると削除APIが呼ばれる', (tester) async {
      final api = _FakeMenusApi([_ramen]);
      await pumpScreen(tester, MenusListScreen(api: api));
      expect(buttonOf(tester, '削除').onPressed, isNull);

      await selectRow(tester, 'ラーメン');
      expect(buttonOf(tester, '変更').onPressed, isNotNull);

      await confirmDelete(tester);
      expect(api.deletedIds, [3]);
    });

    testWidgets('行をダブルクリックすると変更画面が開く', (tester) async {
      await pumpScreen(tester, MenusListScreen(api: _FakeMenusApi([_ramen])));

      await tester.tap(find.text('ラーメン'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('ラーメン'));
      await tester.pumpAndSettle();

      expect(find.text('メニューの変更'), findsOneWidget);
    });
  });

  group('MenuFormScreen', () {
    testWidgets('必須項目が未入力の場合は送信されない', (tester) async {
      final api = _FakeMenusApi([]);
      await pumpScreen(tester, MenuFormScreen(api: api));

      await tester.tap(find.text('登録'));
      await tester.pumpAndSettle();

      expect(api.created, isEmpty);
      expect(find.text('メニュー名を入力してください'), findsOneWidget);
      expect(find.text('カテゴリを入力してください'), findsOneWidget);
      expect(find.text('標準価格を入力してください'), findsOneWidget);
      expect(find.text('税区分を選択してください'), findsOneWidget);
    });

    testWidgets('標準価格が数値でない場合は送信されない', (tester) async {
      final api = _FakeMenusApi([]);
      await pumpScreen(tester, MenuFormScreen(api: api, menu: _ramen));

      await tester.enterText(
        find.widgetWithText(TextFormField, '標準価格(税抜) *'),
        'abc',
      );
      await tester.tap(find.text('更新'));
      await tester.pumpAndSettle();

      expect(find.text('数値で入力してください'), findsOneWidget);
    });
  });
}
