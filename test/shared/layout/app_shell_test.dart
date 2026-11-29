import 'package:fasse_front/features/home/home_screen.dart';
import 'package:fasse_front/shared/layout/app_shell.dart';
import 'package:fasse_front/shared/layout/menu_entries.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// API を呼ばない仮の一覧画面。[ボタン] で別画面(登録・変更画面の代わり)を push できる。
class _FakeListScreen extends StatelessWidget {
  const _FakeListScreen(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text('$name一覧'),
        TextButton(
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => Text('$nameフォーム'))),
          child: Text('$nameを開く'),
        ),
      ],
    );
  }
}

MenuEntry _entry(MenuGroup group, String label) => MenuEntry(
  group: group,
  label: label,
  builder: (_) => _FakeListScreen(label),
);

final List<MenuEntry> _entries = [
  _entry(MenuGroup.slips, '仕入伝票'),
  _entry(MenuGroup.slips, '売上伝票'),
  _entry(MenuGroup.masters, '品目'),
  _entry(MenuGroup.masters, '仕入先'),
  _entry(MenuGroup.masters, 'メニュー'),
  _entry(MenuGroup.masters, '消費税率'),
];

const List<String> _labels = ['仕入伝票', '売上伝票', '品目', '仕入先', 'メニュー', '消費税率'];

Future<void> _pumpShell(WidgetTester tester) async {
  // 横スクロールにならない幅で表示する
  tester.view.physicalSize = const Size(1400, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: AppShell(entries: _entries)));
  await tester.pumpAndSettle();
}

ListTile _tile(WidgetTester tester, String label) => tester.widget<ListTile>(
  find.ancestor(of: find.text(label), matching: find.byType(ListTile)),
);

void main() {
  testWidgets('起動時にホーム画面が表示され、どの項目も強調表示されていない', (tester) async {
    await _pumpShell(tester);

    expect(find.text(HomeScreen.guideText), findsOneWidget);
    for (final label in _labels) {
      expect(_tile(tester, label).selected, isFalse, reason: label);
    }
  });

  testWidgets('グループの見出しと6項目が定義順に表示される', (tester) async {
    await _pumpShell(tester);

    final order = ['伝票', ..._labels.take(2), 'マスタ', ..._labels.skip(2)];
    final dy = order
        .map((text) => tester.getTopLeft(find.text(text)).dy)
        .toList();
    for (var i = 1; i < dy.length; i++) {
      expect(dy[i], greaterThan(dy[i - 1]), reason: '${order[i]} の位置');
    }
  });

  testWidgets('項目を選ぶと作業領域にその画面が表示され、その項目が強調表示される', (tester) async {
    await _pumpShell(tester);

    await tester.tap(find.text('品目'));
    await tester.pumpAndSettle();

    expect(find.text('品目一覧'), findsOneWidget);
    expect(find.text(HomeScreen.guideText), findsNothing);
    expect(_tile(tester, '品目').selected, isTrue);
    expect(_tile(tester, '仕入伝票').selected, isFalse);
  });

  testWidgets('別の画面を開いた状態でも左メニューが表示されている', (tester) async {
    await _pumpShell(tester);
    await tester.tap(find.text('品目'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('品目を開く'));
    await tester.pumpAndSettle();

    expect(find.text('品目フォーム'), findsOneWidget);
    for (final label in _labels) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
  });

  testWidgets('別の画面を開いた状態で項目を選ぶと、選んだ項目の画面だけになる', (tester) async {
    await _pumpShell(tester);
    await tester.tap(find.text('品目'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('品目を開く'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('仕入先'));
    await tester.pumpAndSettle();

    expect(find.text('仕入先一覧'), findsOneWidget);
    expect(find.text('品目フォーム'), findsNothing);
    expect(find.text('品目一覧'), findsNothing);
    expect(_tile(tester, '仕入先').selected, isTrue);
    // 前の画面へ戻れない(選んだ項目の画面だけの状態)
    final navigator = tester.state<NavigatorState>(
      find
          .ancestor(of: find.text('仕入先一覧'), matching: find.byType(Navigator))
          .first,
    );
    expect(navigator.canPop(), isFalse);
  });

  testWidgets('作業領域が最小幅より狭い場合は横スクロールで表示する', (tester) async {
    tester.view.physicalSize = const Size(900, 700);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: AppShell(entries: _entries)));
    await tester.pumpAndSettle();

    final scrollView = find.byWidgetPredicate(
      (w) => w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
    );
    expect(scrollView, findsOneWidget);
    expect(find.text(HomeScreen.guideText), findsOneWidget);
  });
}
