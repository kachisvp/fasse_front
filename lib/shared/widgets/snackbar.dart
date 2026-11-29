import 'package:material_ui/material_ui.dart';

import '../api/api_exception.dart';
import '../logging/app_logger.dart';

void showErrorSnackBar(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
  );
}

/// 例外をユーザー向けのメッセージにして表示する。
/// [ApiException] はそのメッセージを、それ以外の例外は [fallback] を表示し、例外の詳細はログにだけ出力する。
void showErrorSnackBarFor(
  BuildContext context,
  Object error, {
  required String fallback,
  StackTrace? stackTrace,
}) {
  if (error is ApiException) {
    showErrorSnackBar(context, error.message);
    return;
  }
  appLogger.e(fallback, error: error, stackTrace: stackTrace);
  showErrorSnackBar(context, fallback);
}
