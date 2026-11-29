import 'package:fasse_front/shared/widgets/form_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// [FormPage] を push し、閉じたときの戻り値を [onResult] で受け取る。
Future<void> _pumpAndOpen(
  WidgetTester tester, {
  required VoidCallback onSubmit,
  bool submitting = false,
  ValueChanged<bool?>? onResult,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              final result = await Navigator.of(context).push<bool>(
                MaterialPageRoute(
                  builder: (_) => Scaffold(
                    body: FormPage(
                      title: '品目の追加',
                      body: const Text('入力欄'),
                      submitLabel: '登録',
                      onSubmit: onSubmit,
                      submitting: submitting,
                    ),
                  ),
                ),
              );
              onResult?.call(result);
            },
            child: const Text('開く'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('開く'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('タイトル・入力欄・ボタンが表示され、ボタンは登録・キャンセルの順に左下に並ぶ', (tester) async {
    await _pumpAndOpen(tester, onSubmit: () {});

    expect(find.text('品目の追加'), findsOneWidget);
    expect(find.text('入力欄'), findsOneWidget);
    final submitX = tester.getTopLeft(find.text('登録')).dx;
    final cancelX = tester.getTopLeft(find.text('キャンセル')).dx;
    expect(submitX, lessThan(cancelX));
    expect(submitX, lessThan(tester.view.physicalSize.width / 2));
  });

  testWidgets('登録を押すとonSubmitが呼ばれる', (tester) async {
    var submitted = false;
    await _pumpAndOpen(tester, onSubmit: () => submitted = true);

    await tester.tap(find.text('登録'));
    await tester.pump();

    expect(submitted, isTrue);
  });

  testWidgets('キャンセルを押すとfalseを返して閉じる', (tester) async {
    bool? result;
    await _pumpAndOpen(tester, onSubmit: () {}, onResult: (r) => result = r);

    await tester.tap(find.text('キャンセル'));
    await tester.pumpAndSettle();

    expect(result, isFalse);
    expect(find.text('品目の追加'), findsNothing);
  });

  testWidgets('送信中は登録とキャンセルが無効になる', (tester) async {
    await _pumpAndOpen(tester, onSubmit: () {}, submitting: true);

    final submit = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, '登録'),
    );
    final cancel = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, 'キャンセル'),
    );
    expect(submit.onPressed, isNull);
    expect(cancel.onPressed, isNull);
  });
}
