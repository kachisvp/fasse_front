# マスタ管理 設計

一覧画面・登録変更画面の共通部品(`DataGrid<T>`、`FormPage`)の役割は `docs/steering/structure.md`「3. 画面の実装パターン」に従う。本書では、共通部品の詳細設計、一覧画面の検索条件エリアとツールバーの作り方、各マスタ画面の設計を記載する。左メニューと作業領域(`AppShell`)は `docs/specs/side-menu/` に従う。

## 1. 一覧画面・登録変更画面の作り方

一覧画面は、上から検索条件エリア → ツールバー → `DataGrid<T>` を `Column` で並べる。検索条件エリアとツールバーは共通部品にせず、各一覧画面の中でそれぞれ定義する。画面ごとにばらつかないよう、1.1・1.2 のルールに従う。

### 1.1 検索条件エリア(共通部品にしない)

- `Card` の中に、見出し「検索条件」、条件の入力欄、左下寄せの [検索] [クリア](この順)を置く。条件の項目が無い画面では、入力欄と [クリア] を置かず、[検索] だけを置く
- 一覧画面の状態として、入力中の条件と、検索中の条件(最後に [検索] を押した時点の条件)を分けて持つ。一覧の取得には検索中の条件を使う
- [検索]: 入力中の条件を検索中の条件にコピーし、一覧を取り直して行の選択を解除する
- [クリア]: 入力中の条件を画面ごとの初期値に戻す。一覧は取り直さない
- 画面を開いたときは、初期値の条件で一覧を取得する
- 折りたたみ式にする画面では、`ExpansionTile` で検索条件エリアを開閉できるようにし、閉じているときは見出しの横に検索中の条件の要約(例: `期間: 2026-11-22 〜 2026-11-29`)を表示する。どの画面を折りたたみ式にするかは、各画面の設計で決める
- ボタンは [検索] を `FilledButton.icon`(`Icons.search`)、[クリア] を `TextButton` とする

### 1.2 ツールバー(共通部品にしない)

- 検索条件エリアの下に `Row` で [追加] [変更] [削除] をこの順に並べる
- ボタンは `OutlinedButton.icon` とし、アイコンは [追加] `Icons.add`、[変更] `Icons.edit`、[削除] `Icons.delete` とする
- [削除] は、文字・アイコン・枠線の色を `Theme.of(context).colorScheme.error` にする
- 行が選択されていないときは、[変更] [削除] を無効(`onPressed: null`)にする

### 1.3 `DataGrid<T>`(`lib/shared/widgets/data_grid.dart`)

- 引数: `columns`(`DataGridColumn<T>(label, cell, numeric)` のリスト)、`rows`、`selected`、`onSelect`、`onOpen`
- Material の `DataTable` で描画し、縦横にスクロールできるようにする
- 行のクリックで `onSelect(row)`、ダブルクリックで `onOpen(row)` を呼ぶ。選択行は `selected` で受け取り、強調表示する(状態は一覧画面側で保持する)
- `numeric: true` の列は右寄せにする
- `rows` が空のときは、列見出しの下に「データがありません」と表示する

### 1.4 `FormPage`(`lib/shared/widgets/form_page.dart`)

- 引数: `title`、`body`(入力欄)、`submitLabel`(「登録」または「更新」)、`onSubmit`、`submitting`、`maxBodyWidth`(省略時 720px)
- 上部にタイトル、中央に入力欄(縦スクロール、最大幅 `maxBodyWidth`)、下部左寄せに `submitLabel` のボタンと [キャンセル] をこの順に置く(入力欄の左端と揃える)
- [キャンセル] は作業領域の `Navigator` を `pop(false)` する
- `submitting == true` の間は両ボタンを無効にする

### 1.5 一覧画面の共通の振る舞い

- 状態として、取得結果の `Future`、選択行、入力中の条件、検索中の条件を持つ
- 一覧の取得は `AsyncValueBuilder` で行い、エラー時は `ErrorView`(メッセージと [再試行])を表示する
- [検索]・登録/変更画面からの `true` での復帰・削除成功のときは、検索中の条件で一覧を再取得し、選択を解除する
- [削除] は `showConfirmDialog` で確認し、API の失敗は `showErrorSnackBar` で表示する

## 2. 各マスタの画面

### 2.1 検索条件エリア

- 4 マスタとも条件の項目は無く、検索条件エリアには [検索] だけを置く(「1.1 検索条件エリア」)。折りたたみ式にはしない
- 画面を開いたときと [検索] を押したときに、一覧 API を条件なしで呼ぶ

### 2.2 一覧の列

| マスタ | 列(見出し: 値) |
|---|---|
| 品目 | 品目名: `itemName` / 単位: `unit` / 標準単価: `standardPrice`(右寄せ、未設定は空欄) / 税区分: `taxCategory.label` / 状態: `isActive` |
| 仕入先 | 仕入先名: `supplierName` / 郵便番号: `postalCode` / 住所: `address` / 電話番号: `phoneNumber` / メールアドレス: `email` / 状態: `isActive` |
| メニュー | メニュー名: `menuName` / カテゴリ: `category` / 標準価格: `standardPrice`(右寄せ) / 税区分: `taxCategory.label` / 状態: `isActive` |
| 消費税率 | 税区分: `taxCategory.label` / 説明: `description` / 税率: `rate`(百分率、右寄せ) / 適用開始日: `validFrom` / 適用終了日: `validTo` |

- 並び順は API の返却順のまま表示する

### 2.3 API との対応

| 操作 | 品目 | 仕入先 | メニュー | 消費税率 |
|---|---|---|---|---|
| 一覧 | `GET /items` | `GET /suppliers` | `GET /menus` | `GET /tax-rates` |
| 登録 | `POST /items` | `POST /suppliers` | `POST /menus` | `POST /tax-rates` |
| 更新 | `PUT /items/{id}` | `PUT /suppliers/{id}` | `PUT /menus/{id}` | `PUT /tax-rates/{taxCategory}/{validFrom}` |
| 削除 | `DELETE /items/{id}` | `DELETE /suppliers/{id}` | `DELETE /menus/{id}` | `DELETE /tax-rates/{taxCategory}/{validFrom}` |

- API の詳細は `fasse_infra/docs/specs/purchase-sales/openapi.yaml` を正とする
- 消費税率の更新では、`description`・`rate`・`valid_to` のみを送信する(`TaxRate.toUpdateJson`)

### 2.4 クライアント側バリデーション

| マスタ | 未入力の場合に送信をブロックする項目 |
|---|---|
| 品目 | `item_name`、`unit`、`tax_category` |
| 仕入先 | `supplier_name` |
| メニュー | `menu_name`、`category`、`standard_price`、`tax_category` |
| 消費税率 | `tax_category`、`description`、`rate`、`valid_from` |

## 3. API レスポンスのエラー処理

- HTTP ステータスが 200 番台以外の場合は、`ApiClient` が `ApiException` を送出する
- レスポンスの JSON をモデルに変換する処理(各 `*Api` の `fromJson` 呼び出し)は `parseApiResponse` で包む。フィールドの欠落・型の不一致による例外は、内部の詳細を ERROR ログに出力したうえで、「データの形式が想定と異なるため読み込めませんでした。既存データが現在の仕様と一致していない可能性があります」という `ApiException` に変換する。画面に表示するメッセージには例外の詳細を含めない
- 予期しない例外は、`main.dart` の `FlutterError.onError` と `PlatformDispatcher.instance.onError` で捕捉し、ERROR ログに出力する
