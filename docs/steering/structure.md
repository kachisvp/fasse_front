# structure.md — ディレクトリ構成・コーディング規約

## 1. ディレクトリ構成

```
fasse_front/
├── lib/
│   ├── main.dart                 # entry point; loads .env and wraps HomeScreen with AuthGate
│   ├── config/
│   │   └── app_config.dart       # settings from --dart-define / .env
│   ├── features/                 # one folder per feature (feature-first)
│   │   ├── auth/                 # JWT acquisition, Cognito login, PKCE, AuthGate
│   │   ├── home/                 # initial screen (main menu)
│   │   ├── master_maintenance/   # master menu
│   │   ├── items/  suppliers/  menus/  tax_rates/   # master screens
│   │   └── purchases/  sales/    # slip screens (header + details)
│   └── shared/
│       ├── api/                  # ApiClient, ApiException, response parsing
│       ├── logging/              # appLogger
│       ├── models/               # models shared across features (TaxCategory, ...)
│       ├── tax/                  # tax rate resolution, tax amount calculation
│       ├── utils/                # formatting helpers
│       └── widgets/              # shared widgets (ErrorView, ConfirmDialog, ...)
├── test/                         # mirrors lib/ (e.g. test/shared/api/api_client_test.dart)
├── web/                          # index.html, auth_callback.html (Cognito redirect target)
├── assets/
├── .vscode/launch.json           # launch configs (local / stg)
├── .env.dummy                    # template of .env (.env itself is not committed)
└── docs/
    ├── steering/                 # project-wide context (this directory)
    └── specs/<feature>/          # requirements.md / design.md / tasks.md per feature
```

## 2. feature フォルダの構成

各マスタ・伝票の feature フォルダは、次のファイルで構成する(例: `items`)。

| ファイル | 役割 |
|---|---|
| `item.dart` | モデル。`fromJson` / `toJson` を持つ |
| `items_api.dart` | API 呼び出し。`ApiClient` を使い、レスポンスをモデルに変換する |
| `items_list_screen.dart` | 一覧画面 |
| `item_form_screen.dart` | 登録・変更画面 |

- 複数の feature で使うモデル・ロジック・ウィジェットは `lib/shared/` に置く
- 画面に依存しない計算ロジック(消費税計算等)は `lib/shared/` に切り出し、単体テストの対象にする

## 3. ドキュメントの置き場所

| 種類 | 置き場所 |
|---|---|
| プロジェクト全体の前提(プロダクト・技術・構成) | `docs/steering/` |
| 機能ごとの仕様 | `docs/specs/<feature>/requirements.md` / `design.md` / `tasks.md` |
| WebAPI 仕様 | `fasse_infra/docs/specs/purchase-sales/openapi.yaml`(本リポジトリには置かない) |

- 新しい機能を追加するときは、`docs/specs/` 配下にケバブケースのフォルダを作る
- 他リポジトリの仕様を参照するときは、リポジトリ名から始まるパスで書く(例: `fasse_infra/docs/specs/authentication/`)

## 4. 命名規約

| 対象 | 規約 | 例 |
|---|---|---|
| ファイル名・フォルダ名 | スネークケース | `item_form_screen.dart` |
| クラス名 | パスカルケース | `ItemFormScreen` |
| 変数・関数名 | キャメルケース | `apiBaseUrl` |
| 画面クラス | `<Name>ListScreen` / `<Name>FormScreen` | `PurchasesListScreen` |
| API クラス | `<Names>Api` | `TaxRatesApi` |
| JSON のキー | API 仕様に合わせてスネークケース | `purchase_date` |
| `docs/specs/` のフォルダ名 | ケバブケース | `purchase-sales-frontend` |

## 5. コーディング規約

- 言語: 応答・ドキュメント・コードコメントは日本語、コード・識別子・ファイル名は英語
- import は `package:material_ui/material_ui.dart` を使う
- `flutter analyze` で警告が出ない状態を保つ
- null 安全を活かし、不要な `!`(null 許容の強制解除)を使わない
- コードコメントで仕様を参照するときは、`docs/specs/<feature>/design.md` の節名を併記する
- テストは `test/` 配下に `lib/` と同じ構成で置き、ファイル名は `<対象>_test.dart` とする
