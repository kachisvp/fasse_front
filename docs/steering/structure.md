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
│   │   ├── home/                 # home screen shown in the work area after login
│   │   ├── items/  suppliers/  menus/  tax_rates/   # master screens
│   │   └── purchases/  sales/    # slip screens (header + details)
│   └── shared/
│       ├── api/                  # ApiClient, ApiException, response parsing
│       ├── layout/               # AppShell (side menu + work area), menu definition
│       ├── logging/              # appLogger
│       ├── models/               # models shared across features (TaxCategory, ...)
│       ├── tax/                  # tax rate resolution, tax amount calculation
│       ├── utils/                # formatting helpers
│       └── widgets/              # shared widgets (DataGrid, FormPage, ErrorView, ConfirmDialog, ...)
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

## 3. 画面の実装パターン

画面の方針(見た目・操作)は [product.md](./product.md) の「7. 画面の方針」に従う。実装は次の共通部品で揃える。

| 部品 | 置き場所 | 役割 |
|---|---|---|
| `AppShell` | `lib/shared/layout/app_shell.dart` | 左メニューと作業領域を並べる。作業領域は専用の `Navigator` を持ち、メニュー選択時はその `Navigator` を選んだ一覧画面だけの状態にする |
| `SideMenu` / `menuEntries` | `lib/shared/layout/side_menu.dart` / `menu_entries.dart` | 左メニューの描画と、グループ・項目・表示する一覧画面の定義(詳細は `docs/specs/side-menu/`) |
| `DataGrid<T>` | `lib/shared/widgets/data_grid.dart` | 列定義(見出し・セルの値)を受け取って表を表示する。1 行選択、ダブルクリック、データ 0 件時の表示を扱う |
| `FormPage` | `lib/shared/widgets/form_page.dart` | 登録・変更画面の枠。タイトル、入力欄のスクロール領域、下部の [登録]/[更新] と [キャンセル] を配置する |

- 一覧画面(`<Name>ListScreen`)は、画面内で定義した検索条件エリアとツールバー、`DataGrid<T>` を上から順に並べて作り、`Scaffold` / `AppBar` / `FloatingActionButton` は使わない。検索条件エリア(折りたたみの枠を含む)とツールバーのボタンは共通部品にせず、各画面で定義する(作り方のルールは `docs/specs/master-data/design.md`「1.1 検索条件エリア」「1.2 ツールバー」)
- 登録・変更画面(`<Name>FormScreen`)は `FormPage` で作り、作業領域の `Navigator` に `push` する。戻り値 `true` で一覧の再取得を指示する
- 新しい一覧画面を追加するときは、`menuEntries` に項目を追加する

## 4. ドキュメントの置き場所

| 種類 | 置き場所 |
|---|---|
| プロジェクト全体の前提(プロダクト・技術・構成) | `docs/steering/` |
| 機能ごとの仕様 | `docs/specs/<feature>/requirements.md` / `design.md` / `tasks.md` |
| WebAPI 仕様 | `fasse_infra/docs/specs/purchase-sales/openapi.yaml`(本リポジトリには置かない) |

- 新しい機能を追加するときは、`docs/specs/` 配下にケバブケースのフォルダを作る
- 他リポジトリの仕様を参照するときは、リポジトリ名から始まるパスで書く(例: `fasse_infra/docs/specs/authentication/`)

## 5. 命名規約

| 対象 | 規約 | 例 |
|---|---|---|
| ファイル名・フォルダ名 | スネークケース | `item_form_screen.dart` |
| クラス名 | パスカルケース | `ItemFormScreen` |
| 変数・関数名 | キャメルケース | `apiBaseUrl` |
| 画面クラス | `<Name>ListScreen` / `<Name>FormScreen` | `PurchasesListScreen` |
| API クラス | `<Names>Api` | `TaxRatesApi` |
| JSON のキー | API 仕様に合わせてスネークケース | `purchase_date` |
| `docs/specs/` のフォルダ名 | ケバブケース | `purchase-sales-frontend` |

## 6. コーディング規約

- 言語: 応答・ドキュメント・コードコメントは日本語、コード・識別子・ファイル名は英語
- import は `package:material_ui/material_ui.dart` を使う
- `flutter analyze` で警告が出ない状態を保つ
- null 安全を活かし、不要な `!`(null 許容の強制解除)を使わない
- コードコメントで仕様を参照するときは、`docs/specs/<feature>/design.md` の節名を併記する
- テストは `test/` 配下に `lib/` と同じ構成で置き、ファイル名は `<対象>_test.dart` とする
