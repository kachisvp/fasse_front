import 'package:fasse_front/features/auth/auth_gate.dart';
import 'package:fasse_front/features/auth/auth_session.dart';
import 'package:fasse_front/features/auth/login_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 状態を外から切り替えられる [AuthSession]。bootstrap では何もしない。
class _FakeAuthSession extends ChangeNotifier implements AuthSession {
  _FakeAuthSession(this.status);

  @override
  AuthStatus status;

  int bootstrapCount = 0;

  @override
  Future<void> bootstrap() async => bootstrapCount++;

  void change(AuthStatus next) {
    status = next;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _pump(WidgetTester tester, AuthSession session) =>
    tester.pumpWidget(
      MaterialApp(
        home: AuthGate(session: session, child: const Text('アプリ本体')),
      ),
    );

/// docs/specs/authentication/design.md「2. 起動時のフロー」
void main() {
  testWidgets('起動時にbootstrapを呼ぶ', (tester) async {
    final session = _FakeAuthSession(AuthStatus.loading);
    await _pump(tester, session);

    expect(session.bootstrapCount, 1);
  });

  testWidgets('loadingの間はローディング表示', (tester) async {
    await _pump(tester, _FakeAuthSession(AuthStatus.loading));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('アプリ本体'), findsNothing);
  });

  testWidgets('needsLoginではログイン画面', (tester) async {
    await _pump(tester, _FakeAuthSession(AuthStatus.needsLogin));

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('アプリ本体'), findsNothing);
  });

  testWidgets('authenticatedではアプリ本体を表示し、状態の変化に追従する', (tester) async {
    final session = _FakeAuthSession(AuthStatus.authenticated);
    await _pump(tester, session);
    expect(find.text('アプリ本体'), findsOneWidget);

    session.change(AuthStatus.needsLogin);
    await tester.pump();

    expect(find.byType(LoginScreen), findsOneWidget);
  });
}
