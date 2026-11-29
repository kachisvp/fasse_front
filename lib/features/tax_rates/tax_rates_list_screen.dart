import 'package:material_ui/material_ui.dart';

import '../../shared/utils/number_format.dart';
import '../../shared/widgets/async_value_builder.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../../shared/widgets/data_grid.dart';
import '../../shared/widgets/snackbar.dart';
import 'tax_rate.dart';
import 'tax_rate_form_screen.dart';
import 'tax_rates_api.dart';

/// 消費税率マスタの一覧画面。
/// docs/specs/master-data/design.md「1. 一覧画面・登録変更画面の作り方」「2. 各マスタの画面」参照。
class TaxRatesListScreen extends StatefulWidget {
  const TaxRatesListScreen({super.key, this.api});

  /// テストで差し替えるための引数。省略時は [TaxRatesApi]。
  final TaxRatesApi? api;

  @override
  State<TaxRatesListScreen> createState() => _TaxRatesListScreenState();
}

class _TaxRatesListScreenState extends State<TaxRatesListScreen> {
  late final TaxRatesApi _api = widget.api ?? TaxRatesApi();
  late Future<List<TaxRate>> _future;
  TaxRate? _selected;

  static final List<DataGridColumn<TaxRate>> _columns = [
    DataGridColumn(label: '税区分', cell: (t) => t.taxCategory.label),
    DataGridColumn(label: '説明', cell: (t) => t.description),
    DataGridColumn(label: '税率', cell: (t) => formatRate(t.rate), numeric: true),
    DataGridColumn(label: '適用開始日', cell: (t) => t.validFrom),
    DataGridColumn(label: '適用終了日', cell: (t) => t.validTo ?? ''),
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

  Future<void> _openForm({TaxRate? taxRate}) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => TaxRateFormScreen(taxRate: taxRate, api: _api),
      ),
    );
    if (changed == true) _search();
  }

  Future<void> _delete(TaxRate taxRate) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '消費税率の削除',
      message:
          '「${taxRate.taxCategory.label}（適用開始 ${taxRate.validFrom}）」を削除しますか？',
    );
    if (!confirmed) return;
    try {
      await _api.delete(taxRate.taxCategory, taxRate.validFrom);
      _search();
    } catch (e, stackTrace) {
      if (mounted) {
        showErrorSnackBarFor(
          context,
          e,
          fallback: '消費税率の削除に失敗しました',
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
          child: Text('消費税率', style: Theme.of(context).textTheme.titleLarge),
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
                    : () => _openForm(taxRate: selected),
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
          child: AsyncValueBuilder<List<TaxRate>>(
            future: _future,
            onRetry: _search,
            builder: (context, taxRates) => DataGrid<TaxRate>(
              columns: _columns,
              rows: taxRates,
              selected: _selected,
              onSelect: (taxRate) => setState(() => _selected = taxRate),
              onOpen: (taxRate) => _openForm(taxRate: taxRate),
            ),
          ),
        ),
      ],
    );
  }
}
