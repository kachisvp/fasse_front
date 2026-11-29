import 'package:material_ui/material_ui.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'features/auth/auth_gate.dart';
import 'shared/layout/app_shell.dart';
import 'shared/logging/app_logger.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _setUpGlobalErrorHandlers();
  try {
    await dotenv.load(fileName: '.env');
  } catch (e) {
    // .env が無い環境（CI・dart-define運用のみの環境等）ではそのまま続行する
    appLogger.i('.envの読み込みをスキップしました: $e');
  }
  runApp(const MyApp());
}

/// 画面やAPI呼び出しで捕捉されなかった例外を、ERRORレベルでログに出力する。
/// docs/steering/tech.md「4. 技術方針」参照。
void _setUpGlobalErrorHandlers() {
  // ウィジェットのビルド・描画中に発生した例外
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    appLogger.e(
      '画面の処理中に予期しない例外が発生しました',
      error: details.exception,
      stackTrace: details.stack,
    );
  };
  // 非同期処理など、Flutterのフレームワーク外で発生した例外
  WidgetsBinding.instance.platformDispatcher.onError = (error, stackTrace) {
    appLogger.e('予期しない例外が発生しました', error: error, stackTrace: stackTrace);
    return true;
  };
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fasse',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const AuthGate(child: AppShell()),
      debugShowCheckedModeBanner: false,
    );
  }
}
