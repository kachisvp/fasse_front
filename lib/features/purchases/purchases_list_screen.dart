import 'package:material_ui/material_ui.dart';

import '../../shared/utils/date_format.dart';
import '../../shared/utils/number_format.dart';
import '../../shared/widgets/async_value_builder.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../../shared/widgets/data_grid.dart';
import '../../shared/widgets/date_field.dart';
import '../../shared/widgets/snackbar.dart';
import '../items/items_api.dart';
import '../suppliers/supplier.dart';
import '../suppliers/suppliers_api.dart';
import '../tax_rates/tax_rates_api.dart';
import 'purchase.dart';
import 'purchase_form_screen.dart';
import 'purchases_api.dart';

/// 一覧の 1 行(仕入伝票と、解決した仕入先名)。
class _PurchaseRow {
  _PurchaseRow(this.purchase, this.supplierName);

  final Purchase purchase;
  final String supplierName;
}

/// 仕入伝票の一覧画面。
/// docs/specs/purchases/design.md「3. 一覧画面」参照。
class PurchasesListScreen extends StatefulWidget {
  const PurchasesListScreen({
    super.key,
    this.purchasesApi,
    this.suppliersApi,
    this.itemsApi,
    this.taxRatesApi,
    this.today,
  });

  /// テストで差し替えるための引数。省略時は既定の API クラス・当日を使う。
  final PurchasesApi? purchasesApi;
  final SuppliersApi? suppliersApi;
  final ItemsApi? itemsApi;
  final TaxRatesApi? taxRatesApi;
  final DateTime? today;

  @override
  State<PurchasesListScreen> createState() => _PurchasesListScreenState();
}

class _PurchasesListScreenState extends State<PurchasesListScreen> {
  late final PurchasesApi _api = widget.purchasesApi ?? PurchasesApi();
  late final SuppliersApi _suppliersApi = widget.suppliersApi ?? SuppliersApi();

  /// 入力中の条件(期間)。
  late DateTimeRange _inputRange;

  /// 検索中の条件(最後に [検索] を押した時点の期間)。一覧の取得に使う。
  late DateTimeRange _searchRange;

  late Future<List<_PurchaseRow>> _future;
  _PurchaseRow? _selected;

  static final List<DataGridColumn<_PurchaseRow>> _columns = [
    DataGridColumn(label: '仕入番号', cell: (r) => r.purchase.purchaseNo ?? ''),
    DataGridColumn(label: '仕入日', cell: (r) => r.purchase.purchaseDate),
    DataGridColumn(label: '仕入先', cell: (r) => r.supplierName),
    DataGridColumn(label: '納品日', cell: (r) => r.purchase.deliveryDate ?? ''),
    DataGridColumn(
      label: '小計',
      cell: (r) => formatAmount(r.purchase.subtotal),
      numeric: true,
    ),
    DataGridColumn(
      label: '消費税',
      cell: (r) => formatAmount(r.purchase.taxAmount),
      numeric: true,
    ),
    DataGridColumn(
      label: '合計',
      cell: (r) => formatAmount(r.purchase.totalAmount),
      numeric: true,
    ),
  ];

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

  Future<List<_PurchaseRow>> _load() async {
    final results = await Future.wait([
      _api.list(from: _searchRange.start, to: _searchRange.end),
      _suppliersApi.list(),
    ]);
    final purchases = results[0] as List<Purchase>;
    final suppliers = results[1] as List<Supplier>;
    final names = {for (final s in suppliers) s.id: s.supplierName};
    final rows = [
      for (final p in purchases) _PurchaseRow(p, names[p.supplierId] ?? '不明'),
    ];
    // 仕入日の新しい順(ISO8601 の日付文字列は文字列比較で日付順になる)
    rows.sort(
      (a, b) => b.purchase.purchaseDate.compareTo(a.purchase.purchaseDate),
    );
    return rows;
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

  Future<void> _openForm({Purchase? purchase}) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PurchaseFormScreen(
          purchaseId: purchase?.id,
          purchasesApi: _api,
          suppliersApi: _suppliersApi,
          itemsApi: widget.itemsApi,
          taxRatesApi: widget.taxRatesApi,
        ),
      ),
    );
    if (changed == true) _reload();
  }

  Future<void> _delete(Purchase purchase) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '仕入伝票の削除',
      message: '「${purchase.purchaseNo ?? purchase.purchaseDate}」を削除しますか？',
    );
    if (!confirmed) return;
    try {
      await _api.delete(purchase.id!);
      _reload();
    } catch (e, stackTrace) {
      if (mounted) {
        showErrorSnackBarFor(
          context,
          e,
          fallback: '仕入伝票の削除に失敗しました',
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
          child: Text('仕入伝票', style: Theme.of(context).textTheme.titleLarge),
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
                      label: '期間(仕入日)',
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
                    : () => _openForm(purchase: selected.purchase),
                icon: const Icon(Icons.edit),
                label: const Text('変更'),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: selected == null
                    ? null
                    : () => _delete(selected.purchase),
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
          child: AsyncValueBuilder<List<_PurchaseRow>>(
            future: _future,
            onRetry: _reload,
            builder: (context, rows) => DataGrid<_PurchaseRow>(
              columns: _columns,
              rows: rows,
              selected: _selected,
              onSelect: (row) => setState(() => _selected = row),
              onOpen: (row) => _openForm(purchase: row.purchase),
              emptyMessage: '該当する仕入伝票がありません',
            ),
          ),
        ),
      ],
    );
  }
}
