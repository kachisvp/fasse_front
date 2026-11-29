import 'package:material_ui/material_ui.dart';

/// [DataGrid] の列定義。
class DataGridColumn<T> {
  const DataGridColumn({
    required this.label,
    required this.cell,
    this.numeric = false,
  });

  /// 列見出し。
  final String label;

  /// 行のデータからセルに表示する文字列を作る。
  final String Function(T row) cell;

  /// `true` の場合は右寄せで表示する(金額・数量等)。
  final bool numeric;
}

/// 列見出し付きの一覧表。1 行選択とダブルクリックに対応する。
/// 選択行の状態は呼び出し側(一覧画面)で保持する。
/// docs/specs/master-data/design.md「1.3 DataGrid」参照。
class DataGrid<T> extends StatelessWidget {
  const DataGrid({
    super.key,
    required this.columns,
    required this.rows,
    required this.selected,
    required this.onSelect,
    required this.onOpen,
    this.emptyMessage = 'データがありません',
  });

  final List<DataGridColumn<T>> columns;
  final List<T> rows;

  /// 選択中の行。未選択の場合は `null`。
  final T? selected;

  /// 行をクリックしたときに呼ばれる。
  final ValueChanged<T> onSelect;

  /// 行をダブルクリックしたときに呼ばれる([変更] と同じ動作)。
  final ValueChanged<T> onOpen;

  /// 行が 0 件のときに、列見出しの下に表示する文言。
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    final table = DataTable(
      showCheckboxColumn: false,
      columns: [
        for (final column in columns)
          DataColumn(label: Text(column.label), numeric: column.numeric),
      ],
      rows: [
        for (final row in rows)
          DataRow(
            selected: identical(row, selected),
            cells: [
              for (final column in columns)
                DataCell(
                  Text(column.cell(row)),
                  onTap: () => onSelect(row),
                  onDoubleTap: () => onOpen(row),
                ),
            ],
          ),
      ],
    );

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(scrollDirection: Axis.horizontal, child: table),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(emptyMessage),
            ),
        ],
      ),
    );
  }
}
