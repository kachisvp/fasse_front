# 消費税計算 設計

## 1. 構成

| ファイル | 役割 |
|---|---|
| `lib/shared/models/tax_category.dart` | 税区分(`TaxCategory`: `STANDARD` / `REDUCED` / `EXEMPT`)。API の値と表示名を持つ |
| `lib/shared/tax/tax_rate_resolver.dart` | 税区分と基準日から有効な税率を決める(`TaxRateResolver`) |
| `lib/shared/tax/taxable_line.dart` | 計算対象の明細(`TaxableLine`: 金額と税率)。仕入明細・売上明細で共通 |
| `lib/shared/tax/tax_amount_calculator.dart` | 小計・消費税額・合計の計算(`TaxAmountCalculator`) |

## 2. 税率の決定(`TaxRateResolver.resolveRate`)

1. 税区分ごとに `GET /tax-rates?tax_category=<税区分>` で税率の一覧を取得する
2. `valid_from` が基準日以前のものに絞り、`valid_from` の降順で先頭のものの `rate` を返す(バックエンドの選定ロジック: `valid_from <= 対象日`、降順、1 件と同じ)
3. 該当するものが無い場合は `TaxRateNotFoundException` を送出する。メッセージは「<税区分>の<基準日>時点で有効な消費税率が見つかりません。消費税率マスタを確認してください」とする

- 税区分ごとの取得結果は `TaxRateResolver` のインスタンス内にキャッシュし、明細行ごとに API を呼ばない
- `TaxRateResolver` は伝票の登録・変更画面ごとに生成する(画面を開き直すと最新の消費税率マスタを取得する)
- テストで API を差し替えられるよう、`TaxRatesApi` をコンストラクタ引数で受け取る

## 3. 消費税額の計算(`TaxAmountCalculator`)

1. 明細ごとに `amount × tax_rate` を端数処理せずに求める
2. 同じ `tax_rate` の明細ごとに合計する(まだ端数処理しない)
3. 税率ごとの合計を切り捨てる
4. 切り捨て後の値を合計し、伝票の `tax_amount` とする

- `subtotal` = 明細の `amount` の合計
- `total_amount` = `subtotal` + `tax_amount` − `discount_amount`(`discountAmount` の既定値は 0)
- 明細ごとに切り捨ててから合計する実装にはしない(明細が多いほど誤差が積み重なり、インボイス制度の要件にも反するため)
