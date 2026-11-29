import 'package:material_ui/material_ui.dart';

import '../../shared/utils/date_format.dart';
import '../../shared/utils/number_format.dart';
import '../../shared/widgets/async_value_builder.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../../shared/widgets/data_grid.dart';
import '../../shared/widgets/date_field.dart';
import '../../shared/widgets/snackbar.dart';
import '../menus/menus_api.dart';
import '../tax_rates/tax_rates_api.dart';
import 'sales_api.dart';
import 'sales_form_screen.dart';
import 'sales_order.dart';

/// 売上伝票の一覧画面。
/// docs/specs/sales/design.md「3. 一覧画面」参照。
class SalesListScreen extends StatefulWidget {
  const SalesListScreen({
    super.key,
    this.salesApi,
    this.menusApi,
    this.taxRatesApi,
    this.today,
  });

  /// テストで差し替えるための引数。省略時は既定の API クラス・当日を使う。
  final SalesApi? salesApi;
  final MenusApi? menusApi;
  final TaxRatesApi? taxRatesApi;
  final DateTime? today;

  @override
  State<SalesListScreen> createState() => _SalesListScreenState();
}

class _SalesListScreenState extends State<SalesListScreen> {
  late final SalesApi _api = widget.salesApi ?? SalesApi();

  /// 入力中の条件(期間)。
  late DateTimeRange _inputRange;

  /// 検索中の条件(最後に [検索] を押した時点の期間)。一覧の取得に使う。
  late DateTimeRange _searchRange;

  late Future<List<SalesOrder>> _future;
  SalesOrder? _selected;

  static final List<DataGridColumn<SalesOrder>> _columns = [
    DataGridColumn(label: '売上番号', cell: (s) => s.salesNo ?? ''),
    DataGridColumn(label: '営業日', cell: (s) => s.businessDate),
    DataGridColumn(
      label: '売上日時',
      cell: (s) => _displayDateTime(s.salesDatetime),
    ),
    DataGridColumn(label: '卓番', cell: (s) => s.tableNo ?? ''),
    DataGridColumn(
      label: '人数',
      cell: (s) => s.customerCount.toString(),
      numeric: true,
    ),
    DataGridColumn(label: '支払方法', cell: (s) => s.paymentMethod),
    DataGridColumn(
      label: '合計',
      cell: (s) => formatAmount(s.totalAmount),
      numeric: true,
    ),
  ];

  /// API の日時文字列を `yyyy-MM-dd HH:mm` で表示する。想定外の形式ならそのまま表示する。
  static String _displayDateTime(String value) {
    try {
      return formatDisplayDateTime(parseIsoDateTime(value));
    } on FormatException {
      return value;
    }
  }

  @override
  void initState() {
    super.initState();
    _inputRange = _initialRange();
    _searchRange = _inputRange;
    _future = _load();
  }

  /// 期間の初期値(直近 7 日)。[クリア] でもこの値に戻す。
  DateTimeRange _initialRange() {
    final now = widget.today ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return DateTimeRange(
      start: today.subtract(const Duration(days: 7)),
      end: today,
    );
  }

  Future<List<SalesOrder>> _load() async {
    final salesList = await _api.list(
      from: _searchRange.start,
      to: _searchRange.end,
    );
    // 営業日の新しい順(ISO8601 の日付文字列は文字列比較で日付順になる)
    return [...salesList]
      ..sort((a, b) => b.businessDate.compareTo(a.businessDate));
  }

  /// 入力中の条件で一覧を取り直し、行の選択を解除する。
  void _search() {
    setState(() {
      _searchRange = _inputRange;
      _future = _load();
      _selected = null;
    });
  }

  /// 検索中の条件のまま一覧を取り直す(登録・変更・削除の後)。
  void _reload() {
    setState(() {
      _future = _load();
      _selected = null;
    });
  }

  void _clear() {
    setState(() => _inputRange = _initialRange());
  }

  Future<void> _pickRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      initialDateRange: _inputRange,
    );
    if (picked != null) setState(() => _inputRange = picked);
  }

  Future<void> _openForm({SalesOrder? sales}) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => SalesFormScreen(
          salesId: sales?.id,
          salesApi: _api,
          menusApi: widget.menusApi,
          taxRatesApi: widget.taxRatesApi,
        ),
      ),
    );
    if (changed == true) _reload();
  }

  Future<void> _delete(SalesOrder sales) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '売上伝票の削除',
      message: '「${sales.salesNo ?? sales.businessDate}」を削除しますか？',
    );
    if (!confirmed) return;
    try {
      await _api.delete(sales.id!);
      _reload();
    } catch (e, stackTrace) {
      if (mounted) {
        showErrorSnackBarFor(
          context,
          e,
          fallback: '売上伝票の削除に失敗しました',
          stackTrace: stackTrace,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    final errorColor = Theme.of(context).colorScheme.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
          child: Text('売上伝票', style: Theme.of(context).textTheme.titleLarge),
        ),
        // 検索条件エリア(期間)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('検索条件', style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: 320,
                    child: DateField(
                      label: '期間(営業日)',
                      text:
                          '${formatIsoDate(_inputRange.start)} 〜 ${formatIsoDate(_inputRange.end)}',
                      onTap: _pickRange,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      FilledButton.icon(
                        onPressed: _search,
                        icon: const Icon(Icons.search),
                        label: const Text('検索'),
                      ),
                      const SizedBox(width: 8),
                      TextButton(onPressed: _clear, child: const Text('クリア')),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        // ツールバー
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              OutlinedButton.icon(
                onPressed: () => _openForm(),
                icon: const Icon(Icons.add),
                label: const Text('追加'),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: selected == null
                    ? null
                    : () => _openForm(sales: selected),
                icon: const Icon(Icons.edit),
                label: const Text('変更'),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: selected == null ? null : () => _delete(selected),
                style: OutlinedButton.styleFrom(
                  foregroundColor: errorColor,
                  side: BorderSide(color: errorColor),
                ),
                icon: const Icon(Icons.delete),
                label: const Text('削除'),
              ),
            ],
          ),
        ),
        Expanded(
          child: AsyncValueBuilder<List<SalesOrder>>(
            future: _future,
            onRetry: _reload,
            builder: (context, salesList) => DataGrid<SalesOrder>(
              columns: _columns,
              rows: salesList,
              selected: _selected,
              onSelect: (sales) => setState(() => _selected = sales),
              onOpen: (sales) => _openForm(sales: sales),
              emptyMessage: '該当する売上伝票がありません',
            ),
          ),
        ),
      ],
    );
  }
}
