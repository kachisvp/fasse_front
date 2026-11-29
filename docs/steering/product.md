# product.md — プロダクト概要

本ファイルは本リポジトリ(`fasse_front`)に共通する前提(ステアリング)を定める。記載内容は常に「現時点の仕様」であり、経緯は持たない(経緯は Git 履歴で追う)。機能単位の要求・設計・タスクは `docs/specs/<feature>/` 配下の `requirements.md` / `design.md` / `tasks.md` に記載する。

## 1. プロダクト

**Fasse**: 飲食店(テーブル会計)向けの仕入管理・売上管理システム。

- フロントエンド(Flutter)から WebAPI を経由して DB の値を取得・更新する
- 対象業務
  - 仕入管理: 仕入先マスタ、品目マスタ、仕入伝票(ヘッダ+明細)
  - 売上管理: メニューマスタ、売上伝票(ヘッダ+明細)
  - 消費税管理: 消費税率マスタ(標準/軽減/非課税、適用期間)
- 利用者は店舗の運営メンバー。セルフサインアップは提供しない

## 2. 本リポジトリの役割

`fasse_front` は Fasse の **フロントエンド(Flutter Web)** である。

- 各マスタ・伝票の一覧表示・登録・変更・削除を画面から行う
- WebAPI で実装済みの機能は、すべてフロントエンドから利用できるようにする
- 業務ルールのうち、バックエンドが検証しないもの(必須項目チェック)と、伝票入力時の計算(税率の自動解決、消費税額の計算)はフロントエンドで担う

## 3. 接続先と認証

| 接続先 | WebAPI | 認証 |
|---|---|---|
| ローカル API サーバー | `fasse_back`(`http://localhost:8080`) | なし(認証無効モード) |
| stg | `fasse_infra` の API Gateway + Lambda + DynamoDB | JWT(AccessKey または Cognito で取得) |
| prod | 未構築 | - |

- JWT の発行は `fasse_infra` の JWT 発行基盤が担う。フロントエンドは JWT を取得して保持し、API リクエストに付与する
  - ローカル実行のフロントエンド: メンバーごとに発行された AccessKey で取得する
  - AWS でホストしたフロントエンド: Cognito の事前登録ユーザーでログインして取得する
- WebAPI の置き換え(`fasse_infra` の Lambda から `fasse_back` へ)の前後で API 仕様は変わらないため、フロントエンドは接続先 URL の切り替えのみで対応する

## 4. 全体構成

```
現在:     Flutter(Web) → API Gateway → Lambda → DynamoDB                (fasse_infra)
置き換え後: Flutter(Web) → Spring Boot(Fargate) → Aurora MySQL Serverless (fasse_back)
```

- stg の Flutter Web は S3 + CloudFront で配信する(配信基盤は `fasse_infra` が管理する)

## 5. リポジトリ構成

| リポジトリ | 役割 |
|---|---|
| `fasse_front`(本リポジトリ) | Flutter(Web)フロントエンド |
| `fasse_infra` | AWS CDK によるインフラ、WebAPI 受口(Lambda)、JWT 発行基盤 |
| `fasse_back` | WebAPI 受口(Spring Boot)。`fasse_infra` の Lambda を同一 API 仕様で置き換える |

## 6. 仕様の正本

| 対象 | 正本 |
|---|---|
| WebAPI 仕様 | `fasse_infra/docs/specs/purchase-sales/openapi.yaml` |
| データモデル | `fasse_infra/docs/specs/purchase-sales/design.md` |
| 認証基盤(JWT / KMS / Cognito) | `fasse_infra/docs/specs/authentication/` |
| フロントエンドの機能仕様 | 本リポジトリの `docs/specs/<feature>/` |

本リポジトリの機能仕様

- `docs/specs/purchase-sales-frontend/`: 画面・マスタ管理・伝票入力・消費税計算・認証(フロントエンド側)
