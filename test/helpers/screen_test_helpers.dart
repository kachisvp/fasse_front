import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 一覧画面・登録画面のウィジェットテスト用の共通処理。

/// 横スクロールにならない PC 相当の幅で [child] を表示する。
Future<void> pumpScreen(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(1400, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
  await tester.pumpAndSettle();
}

/// [label] の文字を持つボタン。
ButtonStyleButton buttonOf(WidgetTester tester, String label) =>
    tester.widget<ButtonStyleButton>(
      find.ancestor(
        of: find.text(label),
        matching: find.bySubtype<ButtonStyleButton>(),
      ),
    );

/// [text] を含む行をクリックして選択する(ダブルクリック判定の待ち時間を経過させる)。
Future<void> selectRow(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pump(kDoubleTapTimeout);
}

/// ツールバーの [削除] を押し、確認ダイアログで確定する。
Future<void> confirmDelete(WidgetTester tester) async {
  await tester.tap(find.text('削除'));
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(of: find.byType(AlertDialog), matching: find.text('削除')),
  );
  await tester.pumpAndSettle();
}
