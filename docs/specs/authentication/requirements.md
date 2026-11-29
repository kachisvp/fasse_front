# 認証 要件定義

認証基盤(JWT 発行 API・KMS 署名・Cognito)自体の仕様は `fasse_infra/docs/specs/authentication/` を正とする。本書では、フロントエンド(Flutter Web)が満たすべき要件を記載する。

## 1. 目的

WebAPI の呼び出しに必要な JWT を取得・保持し、すべての API リクエストに付与する。ローカル API サーバー(`fasse_back`)への接続時は、認証を行わずに利用できるようにする。

## 2. 起動時の JWT 取得

アプリの起動時に、次の順で JWT の取得を試みる。

1. 保存済みで有効期限内の JWT があれば、それを使う
2. `.env` に AccessKey が設定されていれば、`fasse_infra` のルート A(`POST /auth/token`)で JWT を取得する
3. 上記のどちらにも当たらない場合(AccessKey が未設定、またはルート A が失敗した場合)は、ログイン画面を表示する。ユーザーが [Cognito でログイン] を押すと Cognito Hosted UI でログインし、ルート B(`POST /auth/token/cognito`)で JWT を取得する

- JWT が取得できたら、`docs/steering/product.md`「7. 画面の方針」の画面(左メニューとホーム画面)を表示する
- 取得した JWT は暗号化ストレージ(`flutter_secure_storage`)に保存する

## 3. API リクエストへの付与と失効時の動作

- すべての API リクエストに `Authorization: Bearer <JWT>` ヘッダーを付ける
- API が 401 を返した場合は JWT が無効と判断し、AccessKey があればルート A で再取得して元のリクエストを 1 回だけ再送する
- 再取得に失敗した場合、または AccessKey が無い場合は、保存済みの JWT を破棄してログイン画面を表示する

## 4. AccessKey の扱い

- AccessKey は `.env` にだけ保持し、Git にはコミットしない(項目の雛形は `.env.dummy` で管理する)
- `.env` はビルド成果物に同梱されるため、stg 向けのビルドには実際の AccessKey を含めない

## 5. 認証無効モード(ローカル開発用)

ローカル API サーバー(`fasse_back`、`http://localhost:8080`)は認証不要で動作するため、認証を行わずにアプリを利用できるようにする。

- 起動時に `--dart-define=DISABLE_AUTH=true` を指定した場合に、認証無効モードで起動する
- 認証無効モードでは、次の処理を行わない
  - 起動時の JWT 取得(保存済み JWT の確認、ルート A の呼び出し、ログイン画面の表示)。起動後すぐに左メニューとホーム画面を表示する
  - API リクエストへの `Authorization` ヘッダーの付与
  - 401 応答時の JWT 再取得とログイン画面の表示(401 は他の API エラーと同様にエラー表示する)
- リリースビルド(`flutter build web` 等)では、指定の有無にかかわらず認証無効モードにしない。stg・本番向けの成果物で認証が外れないことを保証する
- 認証無効モードの指定は `--dart-define` でのみ受け付け、`.env` では受け付けない(`.env` はビルド成果物に同梱されるため)
- 認証無効モードで起動した場合は、その旨を WARN レベルでログに出力する

## 6. 対象外

- Cognito ユーザーの新規作成・招待・MFA 等の運用(`fasse_infra` で管理する)
- ログアウト操作

## 7. 受け入れ条件

- `.env` に AccessKey が設定されている場合、自動で JWT を取得し、左メニューとホーム画面が表示される
- AccessKey が未設定、または AccessKey での JWT 取得に失敗した場合、ログイン画面が表示される
- Cognito でのログインに成功すると、自動で JWT を取得し、左メニューとホーム画面が表示される
- 取得した JWT が、すべての API リクエストの `Authorization` ヘッダーに付与される
- API が 401 を返した場合、AccessKey での再取得、または Cognito での再ログインへの誘導が行われる
- `--dart-define=DISABLE_AUTH=true` を指定して起動した場合、ログイン画面を経由せずに左メニューとホーム画面が表示され、API リクエストに `Authorization` ヘッダーが付与されない
- `DISABLE_AUTH` を指定しない場合、およびリリースビルドの場合は、「2. 起動時の JWT 取得」のとおりに動作する

## 8. テスト

- `AuthSession`・`ApiClient`・`pkce.dart` に単体テストを用意する
- カバレッジの数値目標は設けない。`flutter test --coverage` で計測し、低下していないことを確認する
