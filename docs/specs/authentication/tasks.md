# 認証 実装タスク

## 1. JWT の取得・付与

- [x] `pubspec.yaml` に `flutter_secure_storage`・`flutter_web_auth_2`・`crypto` を追加する
- [x] `lib/features/auth/pkce.dart`: `code_verifier` / `code_challenge` / `state` の生成
- [x] `lib/features/auth/auth_repository.dart`: ルート A・ルート B・Cognito Token Endpoint の呼び出し
- [x] `lib/features/auth/jwt_store.dart`: JWT の保存・読み込み・破棄
- [x] `lib/features/auth/auth_session.dart`: 起動時の判定と 401 時の処理
- [x] `lib/features/auth/login_screen.dart`: ログイン画面
- [x] `lib/features/auth/auth_gate.dart`: 認証状態に応じた表示の切り替え
- [x] `web/auth_callback.html`: Cognito からのリダイレクトを受ける静的ページ
- [x] `lib/shared/api/api_client.dart`: `Authorization` ヘッダーの付与、401 時の再取得とログイン画面への誘導
- [x] `.env.dummy` に `ACCESS_KEY`・`COGNITO_DOMAIN`・`COGNITO_CLIENT_ID` の雛形を追加する

## 2. 認証無効モード

- [x] `lib/config/app_config.dart`: `authDisabled` を追加する
- [x] `AuthSession`・`ApiClient`: コンストラクタ引数 `authDisabled` を追加し、認証無効モードの動作を実装する
- [x] `.vscode/launch.json`: 「fasse_back 接続 (localhost:8080)」に `--dart-define=DISABLE_AUTH=true` を追加する

## 3. 仕様書の参照先の更新

- [x] コードコメント・`.vscode/launch.json`・`.env.dummy` にある `docs/specs/purchase-sales-frontend/design.md` への参照を、`docs/specs/authentication/design.md` の該当節に置き換える
- [x] `lib/features/auth/auth_repository.dart` の `../../../fasse_infra/docs/specs/authentication/` を `fasse_infra/docs/specs/authentication/` に直す(`docs/steering/structure.md` の表記ルール)

## 4. テスト

- [x] `test/features/auth/auth_session_test.dart`: 認証無効時に即 `authenticated` になり `JwtStore`・`AuthRepository` が呼ばれない/`handleUnauthorized()` が `false` を返す。認証有効時に保存済み JWT の再利用・AccessKey での取得・`needsLogin` への遷移が動作する
- [x] `test/shared/api/api_client_test.dart`: 認証無効時に `Authorization` ヘッダーが付かず 401 が `ApiException` になる/認証有効時にヘッダーが付く
- [x] `test/shared/api/api_client_test.dart`: 認証有効時の 401 で、再取得に成功すると 1 回だけ再送される/再取得に失敗すると `needsLogin` になる
- [x] `test/features/auth/pkce_test.dart`: `code_verifier` の長さと文字種、`code_challenge` が `code_verifier` の SHA-256 の Base64URL(パディングなし)と一致する
- [x] `test/features/auth/auth_gate_test.dart`: `AuthStatus` ごとに、ローディング表示・ログイン画面・`child` が表示される

## 5. 確認

- [x] `flutter analyze` / `flutter test` を通す
- [x] ローカル(`localhost:8080`)で、ログイン画面を経由せずに各画面の一覧を取得できることを確認する
- [ ] (`fasse_infra` 側の対応が前提)Cognito App Client(public クライアント、Authorization Code + PKCE)・Hosted UI ドメイン・Callback URL(`web/auth_callback.html` の URL)の設定を依頼する
- [ ] stg で、AccessKey での取得・Cognito でのログイン・401 時の再取得を確認する
