# 消費税計算 実装タスク

## 1. 実装

- [x] `TaxCategory`
- [x] `TaxRateResolver`(税区分ごとのキャッシュを含む)
- [x] `TaxAmountCalculator`

## 2. テスト

- [x] `test/shared/tax/tax_amount_calculator_test.dart`
  - 同じ税率の複数明細を合計してから切り捨てる(明細ごとに切り捨てた場合と結果が異なるケースで検証する)
  - 税率が混在する場合、税率ごとに切り捨ててから合計する
  - `discountAmount` が合計から差し引かれる/省略時は 0
  - 明細 0 件で 0 になる
- [x] `test/shared/tax/tax_rate_resolver_test.dart`(`TaxRatesApi` をテスト用に差し替える)
  - 基準日以前で最も新しい `valid_from` の税率が選ばれる
  - 基準日と `valid_from` が同じ日の税率が選ばれる
  - 該当が無い場合に `TaxRateNotFoundException` が送出される
  - 同じ税区分の 2 回目以降は API を呼ばない
- [x] `test/shared/models/tax_category_test.dart`: `fromApiValue` の変換と、未知の値で例外になること
- [x] `flutter test --coverage` で `lib/shared/tax/` の行カバレッジが 100% であることを確認する
