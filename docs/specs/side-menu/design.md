# サイドメニュー 設計

## 1. 構成

| ファイル | 役割 |
|---|---|
| `lib/shared/layout/app_shell.dart` | 左メニューと作業領域を並べる(`AppShell`) |
| `lib/shared/layout/side_menu.dart` | 左メニューの描画(`SideMenu`) |
| `lib/shared/layout/menu_entries.dart` | メニューの項目の定義(`MenuEntry`、`menuEntries`) |
| `lib/features/home/home_screen.dart` | ホーム画面(`HomeScreen`) |

- `MyApp` の `home` は `AuthGate(child: AppShell())` とする(`docs/specs/authentication/design.md` 参照)

## 2. メニューの定義(`menu_entries.dart`)

```dart
enum MenuGroup { slips, masters }  // 表示名: 伝票 / マスタ

class MenuEntry {
  const MenuEntry({required this.group, required this.label, required this.builder});
  final MenuGroup group;
  final String label;
  final WidgetBuilder builder;  // 作業領域に表示する一覧画面
}
```

| `group` | `label` | `builder` |
|---|---|---|
| `slips` | 仕入伝票 | `PurchasesListScreen` |
| `slips` | 売上伝票 | `SalesListScreen` |
| `masters` | 品目 | `ItemsListScreen` |
| `masters` | 仕入先 | `SuppliersListScreen` |
| `masters` | メニュー | `MenusListScreen` |
| `masters` | 消費税率 | `TaxRatesListScreen` |

- `menuEntries` はこの順のリストとし、`SideMenu` はリストの順に、グループが変わるところでグループ見出しを挟んで描画する
- 画面を追加するときは、`menuEntries` に項目を追加するだけで左メニューに表示されるようにする

## 3. `AppShell`

- `StatefulWidget` とし、状態として選択中の項目(`MenuEntry?`。ホーム画面表示中は `null`)と、作業領域の `GlobalKey<NavigatorState>` を持つ
- `Scaffold` の `body` に `Row` を置き、左に `SideMenu`(幅 220px 固定)、区切り線、右に作業領域(`Expanded`)を並べる
- 作業領域は `Navigator` とし、初期ルートは `HomeScreen` とする。一覧画面から開く登録・変更画面は、この `Navigator` に `push` する(左メニューは作業領域の外にあるため、表示したままになる)
- 項目の選択時の処理
  1. 選択中の項目をその項目に更新する(`setState`)
  2. 作業領域の `Navigator` で `pushAndRemoveUntil(<その項目の一覧画面>, (_) => false)` を呼び、登録・変更画面を含むそれまでの画面をすべて取り除く
- 作業領域の幅が 1024px より狭い場合は、作業領域の中身を幅 1024px で描画し、横スクロールで表示する(`LayoutBuilder` で幅を判定する)

## 4. `SideMenu`

- 引数: `entries`(`menuEntries`)、`selected`(選択中の項目)、`onSelect`
- 上から、アプリ名「Fasse」、グループ見出し、項目の順に縦に並べる。項目が多くなった場合は縦にスクロールする
- 項目は `ListTile` で描画し、`selected` と一致する項目は `selected: true` で強調表示する
- グループ見出しは小さめの文字で表示し、選択できないようにする

## 5. `HomeScreen`

- 作業領域の中央に「左のメニューから業務を選択してください」と表示する
- `Scaffold` / `AppBar` は使わない(作業領域の中で表示するため)

## 6. テストのための設計

- `AppShell` は、コンストラクタ引数 `entries`(省略時は `menuEntries`)でメニューの定義を受け取る。テストでは API を呼ばない仮の画面を `builder` に指定して、メニューの動作だけを検証する
