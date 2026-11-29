# 認証 設計

認証基盤(JWT 発行 API・KMS 署名・Cognito との連携)自体の設計は `fasse_infra/docs/specs/authentication/` を正とする。本書では Flutter Web 側の設計を記載する。

## 1. 構成

| ファイル | 役割 |
|---|---|
| `lib/features/auth/auth_gate.dart` | 認証状態に応じて、ローディング表示・ログイン画面・アプリ本体(`AppShell`)を切り替える(`AuthGate`) |
| `lib/features/auth/auth_session.dart` | 認証状態の管理、起動時の判定、401 時の処理(`AuthSession`、トップレベルの単一インスタンス `authSession`) |
| `lib/features/auth/auth_repository.dart` | ルート A・ルート B・Cognito Token Endpoint の呼び出し(`AuthRepository`) |
| `lib/features/auth/jwt_store.dart` | JWT の保存・読み込み・破棄(`flutter_secure_storage`) |
| `lib/features/auth/pkce.dart` | PKCE の `code_verifier` / `code_challenge`、`state` の生成 |
| `lib/features/auth/login_screen.dart` | ログイン画面 |
| `web/auth_callback.html` | Cognito からのリダイレクトを受ける静的ページ |
| `lib/shared/api/api_client.dart` | JWT の付与と 401 時の再取得(`ApiClient`) |
| `lib/config/app_config.dart` | AccessKey・Cognito 設定・認証無効モードの判定値(`AppConfig`) |

## 2. 起動時のフロー(`AuthSession.bootstrap`)

`MyApp` の `home` は `AuthGate(child: AppShell())` とし、`AuthGate` は `authSession.status` に応じて表示を切り替える。

| `AuthStatus` | 表示 |
|---|---|
| `loading` | ローディング表示 |
| `needsLogin` | `LoginScreen` |
| `authenticated` | `AppShell`(左メニューとホーム画面) |

`bootstrap()` は次の順に判定する。

0. 認証無効モード(`authDisabled == true`)であれば、WARN ログを出力し、すぐに `authenticated` にする。`JwtStore`・`AuthRepository` は呼ばない
1. `JwtStore` に有効期限内(`exp` 未経過)の JWT があれば、`authenticated` にする
2. `AppConfig.accessKey` があれば、ルート A を呼ぶ。成功したら JWT を保存して `authenticated` にする。失敗(401・通信エラー)したら 3 に進む
3. `needsLogin` にする

- この判定はビルドフレーバーではなく、実行時の状態(AccessKey の有無と成否)で行う。`.env` に AccessKey を含めない stg 向けビルドでは 2 が常にスキップされ、`fasse_infra` 側の要件(ローカルは AccessKey、それ以外は Cognito)と同じ動作になる

## 3. Cognito Hosted UI との連携(Authorization Code Grant + PKCE)

- `flutter_web_auth_2` の `FlutterWebAuth2.authenticate` で、Cognito Hosted UI を別ウィンドウ(ポップアップ)で開く。アプリ本体はリロードされないため、PKCE の `code_verifier` はメモリ上に保持するだけでよく、起動時に `Uri.base` から callback を検知する処理は不要とする
- 認可 URL のパラメータ: `response_type=code`、`client_id`、`redirect_uri`、`scope=openid email`、`code_challenge`(S256)、`code_challenge_method=S256`、`state`
- `redirect_uri` は `<起動中のオリジン>/auth_callback.html` とする。Flutter のルーティングとは独立した静的ページにすることで、配信側に SPA 用のパスのフォールバック設定を追加しなくて済む
- 認証後に得た `code` を、Cognito の `/oauth2/token` に `grant_type=authorization_code`・`code_verifier` とともに送り、ID Token を取得する。クライアントシークレットを持たない public クライアントとする(`fasse_infra` 側の Cognito App Client の設定が前提)
- 取得した ID Token でルート B を呼び、JWT を取得する
- `COGNITO_DOMAIN` / `COGNITO_CLIENT_ID` が未設定の場合は、[Cognito でログイン] を押すとエラーを表示する

## 4. PKCE

- `code_verifier`: 暗号論的に安全な乱数から生成した URL セーフな文字列(43〜128 文字)
- `code_challenge`: `code_verifier` の SHA-256 ハッシュを Base64URL エンコード(パディングなし)した値
- `state`: CSRF 対策用の乱数。callback で受け取った値と一致しない場合はエラーとする

## 5. JWT の付与と 401 時の動作(`ApiClient`)

- `attachAuth: true`(既定)の場合、`JwtStore` の JWT を `Authorization: Bearer <JWT>` に付ける。ルート A・ルート B の呼び出し(`AuthRepository` 内部)は `attachAuth: false` とする
- 401 を受けた場合は `authSession.handleUnauthorized()` を呼ぶ
  - AccessKey があれば、ルート A で再取得し、元のリクエストを 1 回だけ再送する
  - 再取得に失敗した場合、または AccessKey が無い場合は、`JwtStore` の JWT を破棄して `needsLogin` にする。`AuthGate` がログイン画面に切り替える
- 再送後も 401 の場合は、`ApiException` を送出する

## 6. 認証無効モード

- 判定値は `AppConfig.authDisabled` = `bool.fromEnvironment('DISABLE_AUTH') && !kReleaseMode` とする。コンパイル時定数であり、`.env` からは読み込まない
- `AuthSession`・`ApiClient` は、コンストラクタ引数 `authDisabled`(省略時は `AppConfig.authDisabled`)で判定値を受け取る。単体テストで両方のモードを検証するため
- 同じ理由で、`ApiClient` はコンストラクタ引数 `session`(省略時は `authSession`)、`httpClient` を受け取る。`AuthGate` もコンストラクタ引数 `session`(省略時は `authSession`)を受け取る
- 認証無効モードでの動作
  - `AuthSession.bootstrap()`: 「2. 起動時のフロー」の 0 のとおり
  - `AuthSession.handleUnauthorized()`: 呼ばれない前提とするが、呼ばれた場合も状態を変えずに `false` を返す
  - `ApiClient`: `Authorization` ヘッダーを付けず、401 時の `handleUnauthorized()` 呼び出しと再送をしない。401 は `ApiException` として送出する

## 7. 設定値

| キー | 注入方法 | 用途 |
|---|---|---|
| `ACCESS_KEY` | `.env` のみ | ルート A。ビルドコマンドの引数に残さないため `--dart-define` では受け付けない |
| `COGNITO_DOMAIN` | `--dart-define` > `.env` | Hosted UI のドメイン |
| `COGNITO_CLIENT_ID` | `--dart-define` > `.env` | public クライアントの App Client ID。機密情報ではない |
| `DISABLE_AUTH` | `--dart-define` のみ | 認証無効モード。リリースビルドでは無効 |

- VS Code の起動構成「fasse_back 接続 (localhost:8080)」に `--dart-define=DISABLE_AUTH=true` を設定している

## 8. ログイン画面

- 画面の中央に「ログインが必要です」と [Cognito でログイン] ボタンを置く
- ログインに失敗した場合は、`AuthSession.errorMessage` をボタンの上に表示する。`ApiException` 以外の例外では「ログインに失敗しました」と表示し、例外の詳細は表示しない
