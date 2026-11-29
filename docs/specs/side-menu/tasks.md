# サイドメニュー 実装タスク

`docs/specs/master-data/`・`docs/specs/purchases/`・`docs/specs/sales/` の一覧画面は、作業領域に表示されることを前提にする。本タスクを先に完了させる。

## 1. 実装

- [x] `lib/shared/layout/menu_entries.dart`: `MenuGroup`・`MenuEntry`・`menuEntries` を追加する
- [x] `lib/shared/layout/side_menu.dart`: `SideMenu` を追加する
- [x] `lib/shared/layout/app_shell.dart`: `AppShell`(作業領域の `Navigator`、項目選択時の切り替え、横スクロール)を追加する
- [x] `lib/features/home/home_screen.dart`: 案内文だけのホーム画面に変更する
- [x] `lib/main.dart`: `home` を `AuthGate(child: AppShell())` に変更する
- [x] 不要になった `lib/features/master_maintenance/` と `lib/shared/widgets/primary_menu_button.dart` を削除する(`LoginScreen` のボタンは `ElevatedButton` に置き換える)

## 2. テスト

- [x] `test/shared/layout/app_shell_test.dart`
  - 起動時にホーム画面の案内文が表示され、どの項目も強調表示されていない
  - 「伝票」「マスタ」の見出しと 6 項目が定義順に表示される
  - 項目を選ぶと作業領域にその画面が表示され、その項目が強調表示される
  - 作業領域で別の画面を `push` した状態で項目を選ぶと、選んだ項目の画面だけの状態になる
  - 作業領域で別の画面を `push` した状態でも、左メニューが表示されている
- [x] `test/features/home/home_screen_test.dart`: 案内文が表示される
- [x] `test/widget_test.dart`: 旧ホーム画面(3 つの大きなボタン)・マスタメンテナンス画面のテストを削除する

## 3. 確認

- [x] `flutter analyze` / `flutter test` を通す
- [ ] ローカル(`fasse_back`)で、左メニューから 6 画面すべてを表示でき、登録・変更画面の表示中も左メニューが残ることを確認する
