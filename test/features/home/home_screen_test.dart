import 'package:fasse_front/features/home/home_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('案内文だけが表示される', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: HomeScreen())),
    );

    expect(find.text('左のメニューから業務を選択してください'), findsOneWidget);
    expect(find.byType(ButtonStyleButton), findsNothing);
  });
}
