# 売上伝票 実装タスク

`docs/specs/side-menu/tasks.md` と `docs/specs/master-data/tasks.md`「1. 一覧画面・登録変更画面の共通部品」の完了後に着手する。金額の書式関数は `docs/specs/purchases/tasks.md` で追加するものを使う。

## 1. 実装

- [x] `SalesOrder` / `SalesDetail` モデル、`PaymentMethod`、`SalesApi`
- [x] 登録・変更画面(ヘッダ+明細の 1 画面入力、明細の税率自動セット、支払方法の固定リスト、値引き額、論理削除済みメニューの扱い、クライアント側の必須チェック)
- [x] 一覧画面の直近 7 日の初期表示と期間選択
- [ ] 一覧画面を、画面内で定義した検索条件エリア(期間。`docs/specs/master-data/design.md`「1.1」)・ツールバー(同「1.2」)と `DataGrid` で作り直す
- [ ] 登録・変更画面を `FormPage` で作り直し、明細を表形式にする

## 2. テスト

- [ ] `test/features/sales/sales_order_test.dart`: `SalesOrder` / `SalesDetail` の `fromJson` / `toJson`(`discount_amount`・`customer_count` 未設定時の既定値を含む)
- [ ] `test/features/sales/sales_list_screen_test.dart`: ツールバーのボタンの有効・無効と動作、期間を変えて [検索] で再取得される(変えただけでは再取得されない)、[クリア] で直近 7 日に戻る、列の表示、営業日の降順、0 件時の表示
- [ ] `test/features/sales/sales_form_screen_test.dart`: 明細行の追加・削除、明細 0 件・必須項目未入力で送信されない、支払方法が固定リストから選べる、値引き額が合計に反映される、[登録] でヘッダと明細が 1 回のリクエストで送信される
- [ ] API クラスと `TaxRateResolver` をコンストラクタ引数で差し替えられるようにする(テスト用)

## 3. 確認

- [ ] `flutter analyze` / `flutter test` を通す
- [ ] ローカル(`fasse_back`)で、一覧・登録・変更・削除ができることを確認する
- [ ] stg で、一覧・登録・変更・削除ができることを確認する
