# tech.md — 技術スタック・技術方針

## 1. 技術スタック

| 分類           | 技術                                                        | 備考                                                                                               |
| -------------- | ----------------------------------------------------------- | -------------------------------------------------------------------------------------------------- |
| フレームワーク | Flutter 3.47 以上 / Dart 3.13 以上                          | 主なターゲットは Web。`pubspec.yaml` の `environment` で下限を指定する                             |
| UI             | `material_ui`(Material 3)                                   | `package:flutter/material.dart` は非推奨のため使わない                                             |
| HTTP 通信      | `http`                                                      | 共通クライアントは `lib/shared/api/api_client.dart`                                                |
| 設定値         | `--dart-define` / `flutter_dotenv`(`.env`)                  | 「3. 設定値」参照                                                                                  |
| 認証           | `flutter_web_auth_2`(Cognito Hosted UI)、`crypto`(PKCE)     | Authorization Code Grant + PKCE                                                                    |
| 機密情報の保存 | `flutter_secure_storage`                                    | JWT を保存する                                                                                     |
| ログ           | `logger`                                                    | 共通ロガーは `lib/shared/logging/app_logger.dart` の `appLogger`                                   |
| 日付・数値書式 | `intl`                                                      |                                                                                                    |
| 状態管理       | `setState`                                                  | 画面遷移は作業領域の `Navigator` で `push` / `pop` する(structure.md「3. 画面の実装パターン」参照) |
| 静的解析       | `flutter_lints`                                             | 設定は `analysis_options.yaml`                                                                     |
| テスト         | `flutter_test`、`package:http/testing.dart` の `MockClient` |                                                                                                    |

## 2. 環境

| 環境  | 接続先 API                            | 認証                                             |
| ----- | ------------------------------------- | ------------------------------------------------ |
| local | `fasse_back`(`http://localhost:8080`) | 認証無効モード(`DISABLE_AUTH=true`)              |
| stg   | `fasse_infra` の stg API Gateway      | AccessKey(ローカル実行時)/ Cognito(AWS ホスト時) |
| prod  | 未構築                                | -                                                |

- VS Code の起動構成(`.vscode/launch.json`)に「fasse_back 接続 (localhost:8080)」と「stg 接続」を用意している
- ローカル実行時は `http://localhost:5050` で起動する。Cognito の `redirect_uri` は起動中のオリジン(`<origin>/auth_callback.html`)から組み立てるため、Cognito App Client に登録した Callback URL とオリジンを一致させる

## 3. 設定値

| キー                | 注入方法                 | 優先順位・既定値                                   |
| ------------------- | ------------------------ | -------------------------------------------------- |
| `API_BASE_URL`      | `--dart-define` / `.env` | `--dart-define` > `.env` > `http://localhost:8080` |
| `COGNITO_DOMAIN`    | `--dart-define` / `.env` | `--dart-define` > `.env`                           |
| `COGNITO_CLIENT_ID` | `--dart-define` / `.env` | `--dart-define` > `.env`                           |
| `ACCESS_KEY`        | `.env` のみ              | 未設定の場合は Cognito ログインへ進む              |
| `DISABLE_AUTH`      | `--dart-define` のみ     | リリースビルドでは指定しても常に無効               |

- 設定値の読み込みは `lib/config/app_config.dart`(`AppConfig`)に集約する
- `API_BASE_URL` は末尾に `/` を付けずに指定する(API のパスは `/items` のように `/` から始まり、そのまま連結するため)
- `.env` は Git 管理外とし、項目の雛形は `.env.dummy` で管理する
- `.env` は `pubspec.yaml` の `assets` に含まれ、ビルド成果物に同梱される。そのため、stg 向けにビルドするときは `.env` に実際の AccessKey を含めない
- 認証の有効・無効のように、成果物の安全性に関わる設定は `--dart-define`(コンパイル時定数)でのみ受け付け、`.env` からは読み込まない

## 4. 技術方針

- 認証情報(AccessKey、JWT 等)はソースコードに直書きしない。JWT は `flutter_secure_storage` に保存し、`SharedPreferences` 等に平文で保存しない
- 通信は HTTPS を使う。ただしローカル API サーバー(`localhost`)への接続は例外とする
- API エラー(200 番台以外のステータス、レスポンス形式の不一致)は `ApiException` に変換し、画面には分かりやすいメッセージと再試行ボタン(`ErrorView`)を表示する。生の例外メッセージは画面に出さない
- 例外の内部詳細(Dart の例外メッセージ、スタックトレース)はログにだけ出力し、`ApiException` のメッセージや画面には含めない
- 予期しない例外は `main.dart` で `FlutterError.onError` と `PlatformDispatcher.instance.onError` を設定して捕捉し、ERROR レベルでログに出力する
- ログは `appLogger` で出力し、`print` / `debugPrint` を使わない。ログに AccessKey・JWT 等の機密情報を含めない
- 単体テストで設定値を切り替えられるよう、依存(`AuthSession`、`http.Client`、認証無効モードの判定値等)はコンストラクタ引数で受け取り、省略時は既定のインスタンスを使う
- セキュリティ、ログ、例外処理、テストのルールは、ルートおよび本リポジトリの `CLAUDE.md` に従う

## 5. よく使うコマンド

```bash
flutter pub get
flutter analyze
flutter test
flutter test --coverage

# local (fasse_back に接続、認証なし)
flutter run -d web-server --web-port=5050 \
  --dart-define=API_BASE_URL=http://localhost:8080 \
  --dart-define=DISABLE_AUTH=true

# stg に接続
flutter run -d web-server --web-port=5050 \
  --dart-define=API_BASE_URL=https://<api-id>.execute-api.<region>.amazonaws.com/stg

# stg 向けビルド
flutter build web --dart-define=API_BASE_URL=...
```

## 6. 開発プロセス

- 仕様駆動開発: 機能ごとに `docs/specs/<feature>/` に `requirements.md` / `design.md` / `tasks.md` を作成し、承認を得てから実装する
- 実装が仕様と食い違う場合は、先に仕様を更新してから実装を直す
- `flutter analyze` と `flutter test` が通ることを完了の条件とする
- CI は未整備である。整備するまでは、コミット前に上記 2 コマンドを手元で実行する
