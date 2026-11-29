import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/async_value_builder.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../../shared/widgets/data_grid.dart';
import '../../shared/widgets/snackbar.dart';
import 'supplier.dart';
import 'supplier_form_screen.dart';
import 'suppliers_api.dart';

/// 仕入先マスタの一覧画面。
/// docs/specs/master-data/design.md「1. 一覧画面・登録変更画面の作り方」「2. 各マスタの画面」参照。
class SuppliersListScreen extends StatefulWidget {
  const SuppliersListScreen({super.key, this.api});

  /// テストで差し替えるための引数。省略時は [SuppliersApi]。
  final SuppliersApi? api;

  @override
  State<SuppliersListScreen> createState() => _SuppliersListScreenState();
}

class _SuppliersListScreenState extends State<SuppliersListScreen> {
  late final SuppliersApi _api = widget.api ?? SuppliersApi();
  late Future<List<Supplier>> _future;
  Supplier? _selected;

  static final List<DataGridColumn<Supplier>> _columns = [
    DataGridColumn(label: '仕入先名', cell: (s) => s.supplierName),
    DataGridColumn(label: '郵便番号', cell: (s) => s.postalCode ?? ''),
    DataGridColumn(label: '住所', cell: (s) => s.address ?? ''),
    DataGridColumn(label: '電話番号', cell: (s) => s.phoneNumber ?? ''),
    DataGridColumn(label: 'メールアドレス', cell: (s) => s.email ?? ''),
    DataGridColumn(label: '状態', cell: (s) => s.isActive ? '有効' : '廃止'),
  ];

  @override
  void initState() {
    super.initState();
    _future = _api.list();
  }

  /// 一覧を取り直し、行の選択を解除する。
  void _search() {
    setState(() {
      _future = _api.list();
      _selected = null;
    });
  }

  Future<void> _openForm({Supplier? supplier}) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => SupplierFormScreen(supplier: supplier, api: _api),
      ),
    );
    if (changed == true) _search();
  }

  Future<void> _delete(Supplier supplier) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '仕入先の削除',
      message: '「${supplier.supplierName}」を削除しますか？',
    );
    if (!confirmed) return;
    try {
      await _api.delete(supplier.id!);
      _search();
    } catch (e, stackTrace) {
      if (mounted) {
        showErrorSnackBarFor(
          context,
          e,
          fallback: '仕入先の削除に失敗しました',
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
          child: Text('仕入先', style: Theme.of(context).textTheme.titleLarge),
        ),
        // 検索条件エリア(条件の項目は無く、[検索] のみ)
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
                  FilledButton.icon(
                    onPressed: _search,
                    icon: const Icon(Icons.search),
                    label: const Text('検索'),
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
                    : () => _openForm(supplier: selected),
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
          child: AsyncValueBuilder<List<Supplier>>(
            future: _future,
            onRetry: _search,
            builder: (context, suppliers) => DataGrid<Supplier>(
              columns: _columns,
              rows: suppliers,
              selected: _selected,
              onSelect: (supplier) => setState(() => _selected = supplier),
              onOpen: (supplier) => _openForm(supplier: supplier),
            ),
          ),
        ),
      ],
    );
  }
}
