import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/async_value_builder.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../../shared/widgets/data_grid.dart';
import '../../shared/widgets/snackbar.dart';
import 'item.dart';
import 'item_form_screen.dart';
import 'items_api.dart';

/// 品目マスタの一覧画面。
/// docs/specs/master-data/design.md「1. 一覧画面・登録変更画面の作り方」「2. 各マスタの画面」参照。
class ItemsListScreen extends StatefulWidget {
  const ItemsListScreen({super.key, this.api});

  /// テストで差し替えるための引数。省略時は [ItemsApi]。
  final ItemsApi? api;

  @override
  State<ItemsListScreen> createState() => _ItemsListScreenState();
}

class _ItemsListScreenState extends State<ItemsListScreen> {
  late final ItemsApi _api = widget.api ?? ItemsApi();
  late Future<List<Item>> _future;
  Item? _selected;

  static final List<DataGridColumn<Item>> _columns = [
    DataGridColumn(label: '品目名', cell: (i) => i.itemName),
    DataGridColumn(label: '単位', cell: (i) => i.unit),
    DataGridColumn(
      label: '標準単価(税抜)',
      cell: (i) => i.standardPrice?.toString() ?? '',
      numeric: true,
    ),
    DataGridColumn(label: '税区分', cell: (i) => i.taxCategory.label),
    DataGridColumn(label: '状態', cell: (i) => i.isActive ? '有効' : '廃止'),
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

  Future<void> _openForm({Item? item}) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ItemFormScreen(item: item, api: _api),
      ),
    );
    if (changed == true) _search();
  }

  Future<void> _delete(Item item) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '品目の削除',
      message: '「${item.itemName}」を削除しますか？',
    );
    if (!confirmed) return;
    try {
      await _api.delete(item.id!);
      _search();
    } catch (e, stackTrace) {
      if (mounted) {
        showErrorSnackBarFor(
          context,
          e,
          fallback: '品目の削除に失敗しました',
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
          child: Text('品目', style: Theme.of(context).textTheme.titleLarge),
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
                    : () => _openForm(item: selected),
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
          child: AsyncValueBuilder<List<Item>>(
            future: _future,
            onRetry: _search,
            builder: (context, items) => DataGrid<Item>(
              columns: _columns,
              rows: items,
              selected: _selected,
              onSelect: (item) => setState(() => _selected = item),
              onOpen: (item) => _openForm(item: item),
            ),
          ),
        ),
      ],
    );
  }
}
