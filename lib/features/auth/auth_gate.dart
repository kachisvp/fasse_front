import 'package:material_ui/material_ui.dart';

import 'auth_session.dart';
import 'login_screen.dart';

/// アプリ起動時のJWT取得判定を行い、状態に応じて[child]・[LoginScreen]・ローディング表示を切り替える。
/// docs/specs/authentication/design.md「2. 起動時のフロー」参照。
class AuthGate extends StatefulWidget {
  const AuthGate({super.key, required this.child, this.session});

  final Widget child;

  /// テストで差し替えるための引数。省略時は [authSession]。
  final AuthSession? session;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final AuthSession _session = widget.session ?? authSession;

  @override
  void initState() {
    super.initState();
    _session.bootstrap();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _session,
      builder: (context, _) {
        switch (_session.status) {
          case AuthStatus.loading:
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          case AuthStatus.needsLogin:
            return const LoginScreen();
          case AuthStatus.authenticated:
            return widget.child;
        }
      },
    );
  }
}
