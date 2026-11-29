# 売上伝票 設計

一覧画面・登録変更画面の共通部品は `docs/specs/master-data/design.md`「1. 一覧画面・登録変更画面の共通部品」を使う。左メニューと作業領域は `docs/specs/side-menu/` に従う。一覧画面と登録・変更画面の作りは `docs/specs/purchases/design.md` と同じとし、本書では違いを中心に記載する。

## 1. 構成

| ファイル | 役割 |
|---|---|
| `lib/features/sales/sales_order.dart` | 売上伝票ヘッダ(`SalesOrder`。Dart 標準の名前との衝突を避けるため `Sales` にしない)。明細のリストを持つ |
| `lib/features/sales/sales_detail.dart` | 売上明細(`SalesDetail`) |
| `lib/features/sales/payment_method.dart` | 支払方法の固定リスト(`PaymentMethod.values`) |
| `lib/features/sales/sales_api.dart` | API 呼び出し |
| `lib/features/sales/sales_list_screen.dart` | 一覧画面 |
| `lib/features/sales/sales_form_screen.dart` | 登録・変更画面 |

## 2. API との対応

| 操作 | API |
|---|---|
| 一覧 | `GET /sales?from=<yyyy-MM-dd>&to=<yyyy-MM-dd>` |
| 取得 | `GET /sales/{id}` |
| 登録 | `POST /sales`(ヘッダ+明細) |
| 更新 | `PUT /sales/{id}`(ヘッダ+明細。明細は全件置き換え) |
| 削除 | `DELETE /sales/{id}` |

- API の詳細は `fasse_infra/docs/specs/purchase-sales/openapi.yaml` を正とする

## 3. 一覧画面

- 検索条件エリア(期間)とツールバーは仕入伝票と同じとする。期間は営業日(`business_date`)に対する条件として、一覧 API の `from` / `to` に渡す
- 列

| 見出し | 値 |
|---|---|
| 売上番号 | `salesNo` |
| 営業日 | `businessDate` |
| 売上日時 | `salesDatetime`(`yyyy-MM-dd HH:mm` で表示) |
| 卓番 | `tableNo` |
| 人数 | `customerCount`(右寄せ) |
| 支払方法 | `paymentMethod` |
| 合計 | `totalAmount`(右寄せ、3 桁区切り) |

- 並び順は `businessDate` の降順とする(画面側で並べ替える)

## 4. 登録・変更画面

- ヘッダ: 営業日(日付選択)、売上日時(日付・時刻選択)、卓番、人数、支払方法(ドロップダウン、`PaymentMethod.values`)、値引き額(数値)、備考
- 明細の表: 列は「メニュー(ドロップダウン)、数量、単価(税抜)、金額(読み取り専用)、税率(読み取り専用)、削除ボタン」
- 集計: 小計・消費税・値引き額・合計を読み取り専用で表示する
- `payment_method` は API 上は自由文字列だが、画面では固定リストから選んだ文字列をそのまま送信する
- 変更画面で、登録済みの `payment_method` が固定リストに無い値の場合は、その値も選択肢に加えて選択済みのまま表示する(別経路で登録されたデータを開けなくしないため)
- `discount_amount` は未入力の場合 0 として送信する

### 4.1 [登録] / [更新] を押したときの処理

1. クライアント側バリデーション: `sales_datetime`、`business_date`、`payment_method` が入力済み、明細が 1 件以上、各明細のメニュー・数量・単価が入力済み、全明細の税率が解決済み
2. `subtotal` / `tax_amount` / `total_amount` を `TaxAmountCalculator` で計算する(`total_amount` は値引き額を差し引く)
3. ヘッダと明細の配列をまとめて `POST /sales`(変更時は `PUT /sales/{id}`)で送信する
4. 成功・失敗時の動作は仕入伝票と同じとする

### 4.2 税率の自動セット

- 明細のメニューを選んだとき、および営業日を変更したときに、`TaxRateResolver` で税率を解決する(基準日は営業日)
- 論理削除済みメニューの扱いは、仕入伝票の品目と同じとする
