import '../logging/app_logger.dart';
import 'api_exception.dart';

/// 変換に失敗したときに画面へ表示するメッセージ。例外の詳細は含めない。
const String apiParseErrorMessage =
    'データの形式が想定と異なるため読み込めませんでした。既存データが現在の仕様と一致していない可能性があります';

/// APIレスポンスのJSONをモデルに変換する際、想定と異なるデータ形式（フィールド欠落・型不一致等）
/// による生のDart例外（TypeError等）を、ユーザー向けの分かりやすい [ApiException] に変換する。
/// 例外の詳細はログにだけ出力する（docs/specs/master-data/design.md「3. API レスポンスのエラー処理」参照）。
T parseApiResponse<T>(T Function() parse) {
  try {
    return parse();
  } on ApiException {
    rethrow;
  } catch (e, stackTrace) {
    appLogger.e('APIレスポンスの変換に失敗しました', error: e, stackTrace: stackTrace);
    throw ApiException(apiParseErrorMessage);
  }
}
