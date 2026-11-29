import 'package:fasse_front/shared/widgets/data_grid.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Row {
  const _Row(this.name, this.price);

  final String name;
  final int price;
}

const _rows = [_Row('りんご', 100), _Row('みかん', 80)];

final _columns = [
  DataGridColumn<_Row>(label: '名称', cell: (r) => r.name),
  DataGridColumn<_Row>(label: '価格', cell: (r) => '${r.price}', numeric: true),
];

Future<void> _pump(
  WidgetTester tester, {
  List<_Row> rows = _rows,
  _Row? selected,
  ValueChanged<_Row>? onSelect,
  ValueChanged<_Row>? onOpen,
}) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: DataGrid<_Row>(
          columns: _columns,
          rows: rows,
          selected: selected,
          onSelect: onSelect ?? (_) {},
          onOpen: onOpen ?? (_) {},
          emptyMessage: '該当なし',
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('列見出しとセルの値が表示される', (tester) async {
    await _pump(tester);

    expect(find.text('名称'), findsOneWidget);
    expect(find.text('価格'), findsOneWidget);
    expect(find.text('りんご'), findsOneWidget);
    expect(find.text('80'), findsOneWidget);
    expect(find.text('該当なし'), findsNothing);
  });

  testWidgets('数値の列は右寄せの列として定義される', (tester) async {
    await _pump(tester);

    final table = tester.widget<DataTable>(find.byType(DataTable));
    expect(table.columns[0].numeric, isFalse);
    expect(table.columns[1].numeric, isTrue);
  });

  testWidgets('行をクリックするとonSelectが呼ばれる', (tester) async {
    _Row? selected;
    await _pump(tester, onSelect: (r) => selected = r);

    await tester.tap(find.text('みかん'));
    await tester.pump(kDoubleTapTimeout);

    expect(selected, same(_rows[1]));
  });

  testWidgets('行をダブルクリックするとonOpenが呼ばれる', (tester) async {
    _Row? opened;
    await _pump(tester, onOpen: (r) => opened = r);

    await tester.tap(find.text('りんご'));
    await tester.pump(kDoubleTapMinTime);
    await tester.tap(find.text('りんご'));
    await tester.pumpAndSettle();

    expect(opened, same(_rows[0]));
  });

  testWidgets('選択中の行が選択状態で表示される', (tester) async {
    await _pump(tester, selected: _rows[1]);

    final table = tester.widget<DataTable>(find.byType(DataTable));
    expect(table.rows[0].selected, isFalse);
    expect(table.rows[1].selected, isTrue);
  });

  testWidgets('0件のときは列見出しの下に文言が表示される', (tester) async {
    await _pump(tester, rows: const []);

    expect(find.text('名称'), findsOneWidget);
    expect(find.text('該当なし'), findsOneWidget);
  });
}
