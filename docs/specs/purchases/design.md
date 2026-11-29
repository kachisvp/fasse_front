# 仕入伝票 設計

一覧画面・登録変更画面の共通部品は `docs/specs/master-data/design.md`「1. 一覧画面・登録変更画面の共通部品」を使う。左メニューと作業領域は `docs/specs/side-menu/` に従う。

## 1. 構成

| ファイル | 役割 |
|---|---|
| `lib/features/purchases/purchase.dart` | 仕入伝票ヘッダ(`Purchase`)。明細のリストを持つ |
| `lib/features/purchases/purchase_detail.dart` | 仕入明細(`PurchaseDetail`) |
| `lib/features/purchases/purchases_api.dart` | API 呼び出し |
| `lib/features/purchases/purchases_list_screen.dart` | 一覧画面 |
| `lib/features/purchases/purchase_form_screen.dart` | 登録・変更画面 |

## 2. API との対応

| 操作 | API |
|---|---|
| 一覧 | `GET /purchases?from=<yyyy-MM-dd>&to=<yyyy-MM-dd>` |
| 取得 | `GET /purchases/{id}` |
| 登録 | `POST /purchases`(ヘッダ+明細) |
| 更新 | `PUT /purchases/{id}`(ヘッダ+明細。明細は全件置き換え) |
| 削除 | `DELETE /purchases/{id}` |

- API の詳細は `fasse_infra/docs/specs/purchase-sales/openapi.yaml` を正とする
- ヘッダ単独・明細単独で登録する API は無い(バックエンドはヘッダと明細をまとめてアトミックに登録する)

## 3. 一覧画面

- 検索条件エリアとツールバーは `docs/specs/master-data/design.md`「1.1 検索条件エリア」「1.2 ツールバー」のルールで画面内に定義する
- 検索条件は期間(`DateTimeRange`)とする。入力欄には `yyyy-MM-dd 〜 yyyy-MM-dd` を表示し、押すと `showDateRangePicker` を開く
- 期間の初期値([クリア] で戻す値)は、`from` = 当日の 7 日前、`to` = 当日とする
- 検索条件エリアは折りたたみ式にしない(条件が 1 項目のため)
- 一覧 API には、検索中の条件の期間を `from` / `to` として渡す
- 一覧の取得時に `GET /purchases` と `GET /suppliers` を並行して呼び、`supplier_id` から仕入先名を解決する
- 列

| 見出し | 値 |
|---|---|
| 仕入番号 | `purchaseNo` |
| 仕入日 | `purchaseDate` |
| 仕入先 | 仕入先名(解決できない場合は「不明」) |
| 納品日 | `deliveryDate` |
| 小計 | `subtotal`(右寄せ、3 桁区切り) |
| 消費税 | `taxAmount`(右寄せ、3 桁区切り) |
| 合計 | `totalAmount`(右寄せ、3 桁区切り) |

- 並び順は `purchaseDate` の降順とする(画面側で並べ替える)

## 4. 登録・変更画面

- `FormPage` を使い、ヘッダ入力欄 → 明細の表 → 集計の順に縦に並べる。明細の表を置くため、`maxBodyWidth` は 960px とする
- ヘッダ: 仕入先(ドロップダウン)、仕入日(日付選択)、納品日(日付選択、任意)、備考
- 明細の表: 列は「品目(ドロップダウン)、数量、単価(税抜)、金額(読み取り専用)、税率(読み取り専用)、削除ボタン」とし、表の下に [明細行を追加] を置く
- 集計: 小計・消費税・合計を読み取り専用で表示する
- 変更画面の表示時は `GET /purchases/{id}` で伝票を取得し、ヘッダ・明細を入力欄に反映する

### 4.1 選択肢

- 仕入先・品目の選択肢は `is_active=true` のものだけとする
- 変更画面で、既存の明細が参照している品目が論理削除済みの場合は、その品目だけを選択肢に追加し、「<品目名>(取扱終了)」と表示する。仕入先も同様に「<仕入先名>(廃止)」と表示する

### 4.2 [登録] / [更新] を押したときの処理

1. クライアント側バリデーション: `supplier_id`、`purchase_date` が入力済み、明細が 1 件以上、各明細の品目・数量・単価が入力済み、全明細の税率が解決済み
2. `subtotal` / `tax_amount` / `total_amount` を `TaxAmountCalculator` で計算する(`docs/specs/tax-calculation/design.md` 参照)
3. ヘッダと明細の配列をまとめて `POST /purchases`(変更時は `PUT /purchases/{id}`)で送信する
4. 成功したら作業領域の `Navigator` を `pop(true)` し、一覧に戻る。失敗した場合は `showErrorSnackBar` でエラーを表示し、入力内容を保持する

### 4.3 税率の自動セット

- 明細の品目を選んだとき、および仕入日を変更したときに、`TaxRateResolver` で税率を解決する(基準日は仕入日)
- 解決できない場合は、その明細行にエラーを表示し、[登録] / [更新] を押してもバリデーションエラーとする
