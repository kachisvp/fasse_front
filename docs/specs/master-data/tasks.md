# マスタ管理 実装タスク

`docs/specs/side-menu/tasks.md` の完了後に着手する。「1. 一覧画面・登録変更画面の共通部品」は、`docs/specs/purchases/` と `docs/specs/sales/` の画面も依存する。先に完了させる。

## 1. 一覧画面・登録変更画面の共通部品

- [x] `lib/shared/widgets/data_grid.dart`: 1 行選択・ダブルクリック・0 件表示に対応した表を追加する
- [x] `lib/shared/widgets/form_page.dart`: 登録・変更画面の枠を追加する
- [x] テスト: `test/shared/widgets/data_grid_test.dart`(列見出しとセルの表示/クリックで `onSelect`/ダブルクリックで `onOpen`/0 件時の表示)
- [x] テスト: `test/shared/widgets/form_page_test.dart`(ボタンの表示/[キャンセル] で `false` が返る/`submitting` 中はボタンが無効)

## 2. エラー処理

- [x] HTTP ステータスが 200 番台以外の場合に `ApiException` を送出する
- [x] 一覧画面・登録変更画面で、API エラー時に `ErrorView`(メッセージと [再試行])を表示する
- [x] `lib/shared/api/api_parse.dart`: 変換失敗時のメッセージから例外の詳細を除き、詳細は ERROR ログに出力する
- [x] `lib/main.dart`: `FlutterError.onError` と `PlatformDispatcher.instance.onError` で予期しない例外をログに出力する
- [x] テスト: `test/shared/api/api_parse_test.dart`(型不一致で `ApiException` が送出され、メッセージに例外の詳細が含まれない)

## 3. 各マスタの画面

- [x] 品目・仕入先・メニュー・消費税率の API クラスとモデル
- [x] 登録・変更画面(税区分の選択、クライアント側の必須チェックを含む)
- [x] 一覧画面を、画面ごとに定義した検索条件エリア([検索] のみ。design.md「1.1」「2.1」)・ツールバー(design.md「1.2」)と `DataGrid` で作り直す(品目・仕入先・メニュー・消費税率)
- [x] 登録・変更画面を `FormPage` で作り直す(品目・仕入先・メニュー・消費税率)
- [x] テスト: 各モデルの `fromJson` / `toJson`(`test/features/master_models_test.dart`)
- [x] テスト: 各一覧画面(`test/features/<feature>/<feature>_screens_test.dart`。列の表示/行が未選択のとき [変更] [削除] が無効で、選択すると有効になる/[追加] で登録画面、[変更] で変更画面が開く/[検索] で一覧 API が再度呼ばれ、選択が解除される/選択して [削除] で確認ダイアログが表示され、確定で削除 API が呼ばれる)。API クラスはコンストラクタ引数で差し替えられるようにする
- [x] テスト: 各登録画面(必須項目が未入力の場合に送信されない)

## 4. 確認

- [x] `flutter analyze` / `flutter test` を通す
- [ ] ローカル(`fasse_back`)で、4 マスタの一覧・登録・変更・削除ができることを確認する
- [ ] stg で、4 マスタの一覧・登録・変更・削除ができることを確認する
