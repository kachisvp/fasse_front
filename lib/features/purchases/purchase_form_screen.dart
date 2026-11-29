import 'package:material_ui/material_ui.dart';

import '../../shared/api/api_exception.dart';
import '../../shared/logging/app_logger.dart';
import '../../shared/tax/tax_amount_calculator.dart';
import '../../shared/tax/tax_rate_resolver.dart';
import '../../shared/tax/taxable_line.dart';
import '../../shared/utils/date_format.dart';
import '../../shared/utils/number_format.dart';
import '../../shared/widgets/async_value_builder.dart';
import '../../shared/widgets/date_field.dart';
import '../../shared/widgets/form_page.dart';
import '../../shared/widgets/snackbar.dart';
import '../items/item.dart';
import '../items/items_api.dart';
import '../suppliers/supplier.dart';
import '../suppliers/suppliers_api.dart';
import '../tax_rates/tax_rates_api.dart';
import 'purchase.dart';
import 'purchase_detail.dart';
import 'purchases_api.dart';

class _PurchaseFormData {
  _PurchaseFormData(this.suppliers, this.items, this.existing);

  final List<Supplier> suppliers;
  final List<Item> items;
  final Purchase? existing;
}

/// 画面上の明細行(未送信のローカル状態)。
class _DetailRow {
  _DetailRow({this.item, String quantity = '', String unitPrice = ''})
    : quantityController = TextEditingController(text: quantity),
      unitPriceController = TextEditingController(text: unitPrice);

  Item? item;
  final TextEditingController quantityController;
  final TextEditingController unitPriceController;
  num? resolvedTaxRate;
  bool resolvingTaxRate = false;

  /// 税率が解決できなかった理由(ユーザー向けの文言)。
  String? taxRateError;

  num get quantity => num.tryParse(quantityController.text.trim()) ?? 0;
  num get unitPrice => num.tryParse(unitPriceController.text.trim()) ?? 0;
  num get amount => quantity * unitPrice;

  void dispose() {
    quantityController.dispose();
    unitPriceController.dispose();
  }
}

/// 仕入伝票の登録・変更画面。ヘッダと明細を 1 画面で入力し、1 回のリクエストで送信する。
/// [purchaseId] を渡した場合は変更画面になる。
/// docs/specs/purchases/design.md「4. 登録・変更画面」参照。
class PurchaseFormScreen extends StatefulWidget {
  const PurchaseFormScreen({
    super.key,
    this.purchaseId,
    this.purchasesApi,
    this.suppliersApi,
    this.itemsApi,
    this.taxRatesApi,
  });

  final String? purchaseId;

  /// テストで差し替えるための引数。省略時は既定の API クラスを使う。
  final PurchasesApi? purchasesApi;
  final SuppliersApi? suppliersApi;
  final ItemsApi? itemsApi;
  final TaxRatesApi? taxRatesApi;

  @override
  State<PurchaseFormScreen> createState() => _PurchaseFormScreenState();
}

class _PurchaseFormScreenState extends State<PurchaseFormScreen> {
  late final PurchasesApi _purchasesApi = widget.purchasesApi ?? PurchasesApi();
  late final TaxRateResolver _taxRateResolver = TaxRateResolver(
    api: widget.taxRatesApi,
  );
  final _remarksController = TextEditingController();

  late Future<_PurchaseFormData> _loadFuture;
  List<Supplier> _suppliers = [];
  List<Item> _items = [];

  int? _supplierId;
  DateTime _purchaseDate = DateTime.now();
  DateTime? _deliveryDate;
  final List<_DetailRow> _rows = [];
  bool _submitting = false;
  bool _initialized = false;

  bool get _isEdit => widget.purchaseId != null;

  @override
  void initState() {
    super.initState();
    _loadFuture = _load();
  }

  void _retryLoad() {
    setState(() {
      _initialized = false;
      _loadFuture = _load();
    });
  }

  @override
  void dispose() {
    _remarksController.dispose();
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  Future<_PurchaseFormData> _load() async {
    final results = await Future.wait([
      (widget.suppliersApi ?? SuppliersApi()).list(),
      (widget.itemsApi ?? ItemsApi()).list(),
      widget.purchaseId == null
          ? Future<Purchase?>.value()
          : _purchasesApi.get(widget.purchaseId!),
    ]);
    return _PurchaseFormData(
      results[0] as List<Supplier>,
      results[1] as List<Item>,
      results[2] as Purchase?,
    );
  }

  void _initializeFromData(_PurchaseFormData data) {
    if (_initialized) return;
    _initialized = true;
    _suppliers = data.suppliers;
    _items = data.items;

    final existing = data.existing;
    if (existing == null) return;
    _supplierId = existing.supplierId;
    _purchaseDate = parseIsoDate(existing.purchaseDate);
    _deliveryDate = existing.deliveryDate == null
        ? null
        : parseIsoDate(existing.deliveryDate!);
    _remarksController.text = existing.remarks ?? '';
    for (final detail in existing.details) {
      final row = _DetailRow(
        item: _items.where((i) => i.id == detail.itemId).firstOrNull,
        quantity: formatInputNumber(detail.quantity),
        unitPrice: formatInputNumber(detail.unitPrice),
      );
      // 登録済みの明細は、登録時点の税率をそのまま使う
      row.resolvedTaxRate = detail.taxRate;
      _rows.add(row);
    }
  }

  /// 仕入先の選択肢。論理削除済みは除くが、変更画面で選択済みのものは残す。
  List<Supplier> _supplierOptions() {
    final active = _suppliers.where((s) => s.isActive).toList();
    if (_supplierId != null && !active.any((s) => s.id == _supplierId)) {
      final current = _suppliers.where((s) => s.id == _supplierId).firstOrNull;
      if (current != null) return [...active, current];
    }
    return active;
  }

  /// 品目の選択肢。論理削除済みは除くが、その行で選択済みのものは残す。
  List<Item> _itemOptions(_DetailRow row) {
    final active = _items.where((i) => i.isActive).toList();
    final current = row.item;
    if (current != null && !active.any((i) => i.id == current.id)) {
      return [...active, current];
    }
    return active;
  }

  void _addRow() => setState(() => _rows.add(_DetailRow()));

  void _removeRow(_DetailRow row) {
    setState(() => _rows.remove(row));
    row.dispose();
  }

  Future<void> _onItemSelected(_DetailRow row, Item? item) async {
    setState(() {
      row.item = item;
      if (item?.standardPrice != null &&
          row.unitPriceController.text.trim().isEmpty) {
        row.unitPriceController.text = formatInputNumber(item!.standardPrice!);
      }
    });
    await _resolveRowTaxRate(row);
  }

  /// 品目の税区分と仕入日から、明細の税率を解決する。
  /// docs/specs/tax-calculation/design.md「2. 税率の決定」参照。
  Future<void> _resolveRowTaxRate(_DetailRow row) async {
    final item = row.item;
    if (item == null) return;
    setState(() {
      row.resolvingTaxRate = true;
      row.taxRateError = null;
    });
    try {
      final rate = await _taxRateResolver.resolveRate(
        item.taxCategory,
        _purchaseDate,
      );
      if (!mounted) return;
      setState(() => row.resolvedTaxRate = rate);
    } catch (e, stackTrace) {
      if (!mounted) return;
      final String message;
      if (e is TaxRateNotFoundException) {
        message = e.toString();
      } else if (e is ApiException) {
        message = e.message;
      } else {
        appLogger.e('税率の取得に失敗しました', error: e, stackTrace: stackTrace);
        message = '税率を取得できませんでした';
      }
      setState(() {
        row.resolvedTaxRate = null;
        row.taxRateError = message;
      });
    } finally {
      if (mounted) setState(() => row.resolvingTaxRate = false);
    }
  }

  Future<void> _pickPurchaseDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _purchaseDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() => _purchaseDate = picked);
    // 基準日が変わったため、入力済みの全明細の税率を解決し直す
    for (final row in _rows) {
      _resolveRowTaxRate(row);
    }
  }

  Future<void> _pickDeliveryDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _deliveryDate ?? _purchaseDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _deliveryDate = picked);
  }

  List<TaxableLine> _taxableLines() => [
    for (final r in _rows)
      if (r.item != null && r.resolvedTaxRate != null)
        TaxableLine(amount: r.amount, taxRate: r.resolvedTaxRate!),
  ];

  /// クライアント側バリデーション。エラーが無ければ `null`。
  String? _validate() {
    if (_supplierId == null) return '仕入先を選択してください';
    if (_rows.isEmpty) return '明細行を1件以上追加してください';
    for (final row in _rows) {
      if (row.item == null) return '明細行の品目を選択してください';
      if (num.tryParse(row.quantityController.text.trim()) == null) {
        return '明細行の数量を数値で入力してください';
      }
      if (num.tryParse(row.unitPriceController.text.trim()) == null) {
        return '明細行の単価を数値で入力してください';
      }
      if (row.taxRateError != null) return '税率が解決できない明細行があります';
      if (row.resolvedTaxRate == null) return '明細行の税率が解決されていません';
    }
    return null;
  }

  Future<void> _submit() async {
    final error = _validate();
    if (error != null) {
      showErrorSnackBar(context, error);
      return;
    }

    setState(() => _submitting = true);
    final lines = _taxableLines();
    final remarks = _remarksController.text.trim();
    final purchase = Purchase(
      id: widget.purchaseId,
      supplierId: _supplierId!,
      purchaseDate: formatIsoDate(_purchaseDate),
      deliveryDate: _deliveryDate == null
          ? null
          : formatIsoDate(_deliveryDate!),
      subtotal: TaxAmountCalculator.subtotal(lines),
      taxAmount: TaxAmountCalculator.taxAmount(lines),
      totalAmount: TaxAmountCalculator.totalAmount(lines),
      remarks: remarks.isEmpty ? null : remarks,
      details: [
        for (final r in _rows)
          PurchaseDetail(
            itemId: r.item!.id!,
            quantity: r.quantity,
            unitPrice: r.unitPrice,
            amount: r.amount,
            taxRate: r.resolvedTaxRate!,
          ),
      ],
    );

    try {
      if (_isEdit) {
        await _purchasesApi.update(widget.purchaseId!, purchase);
      } else {
        await _purchasesApi.create(purchase);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e, stackTrace) {
      if (mounted) {
        showErrorSnackBarFor(
          context,
          e,
          fallback: '仕入伝票の${_isEdit ? '更新' : '登録'}に失敗しました',
          stackTrace: stackTrace,
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FormPage(
      title: _isEdit ? '仕入伝票の変更' : '仕入伝票の追加',
      submitLabel: _isEdit ? '更新' : '登録',
      onSubmit: _submit,
      submitting: _submitting,
      maxBodyWidth: 960,
      body: AsyncValueBuilder<_PurchaseFormData>(
        future: _loadFuture,
        onRetry: _retryLoad,
        builder: (context, data) {
          _initializeFromData(data);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(),
              const SizedBox(height: 24),
              Text('明細', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              _buildDetailTable(),
              ..._buildTaxRateErrors(),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: _addRow,
                  icon: const Icon(Icons.add),
                  label: const Text('明細行を追加'),
                ),
              ),
              const SizedBox(height: 16),
              _buildSummary(),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 12,
          children: [
            SizedBox(
              width: 300,
              child: DropdownButtonFormField<int>(
                initialValue: _supplierId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: '仕入先 *'),
                items: [
                  for (final s in _supplierOptions())
                    DropdownMenuItem(
                      value: s.id,
                      child: Text(
                        s.isActive ? s.supplierName : '${s.supplierName}(廃止)',
                      ),
                    ),
                ],
                onChanged: (v) => setState(() => _supplierId = v),
              ),
            ),
            SizedBox(
              width: 200,
              child: DateField(
                label: '仕入日 *',
                text: formatIsoDate(_purchaseDate),
                onTap: _pickPurchaseDate,
              ),
            ),
            SizedBox(
              width: 200,
              child: DateField(
                label: '納品日',
                text: _deliveryDate == null
                    ? '未選択'
                    : formatIsoDate(_deliveryDate!),
                onTap: _pickDeliveryDate,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _remarksController,
          decoration: const InputDecoration(labelText: '備考'),
          maxLines: 2,
        ),
      ],
    );
  }

  Widget _buildDetailTable() {
    final headerStyle = Theme.of(context).textTheme.labelLarge;
    Widget header(String text, {bool numeric = false}) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Text(
        text,
        style: headerStyle,
        textAlign: numeric ? TextAlign.right : TextAlign.left,
      ),
    );
    Widget cell(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: child,
    );

    return Table(
      columnWidths: const {
        0: FlexColumnWidth(),
        1: FixedColumnWidth(100),
        2: FixedColumnWidth(130),
        3: FixedColumnWidth(130),
        4: FixedColumnWidth(80),
        5: FixedColumnWidth(48),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      border: TableBorder(
        horizontalInside: BorderSide(color: Theme.of(context).dividerColor),
      ),
      children: [
        TableRow(
          children: [
            header('品目 *'),
            header('数量 *', numeric: true),
            header('単価(税抜) *', numeric: true),
            header('金額', numeric: true),
            header('税率', numeric: true),
            const SizedBox.shrink(),
          ],
        ),
        for (final row in _rows)
          TableRow(
            key: ObjectKey(row),
            children: [
              cell(
                DropdownButtonFormField<Item>(
                  initialValue: row.item,
                  isExpanded: true,
                  hint: const Text('品目を選択'),
                  items: [
                    for (final i in _itemOptions(row))
                      DropdownMenuItem(
                        value: i,
                        child: Text(
                          i.isActive ? i.itemName : '${i.itemName}(取扱終了)',
                        ),
                      ),
                  ],
                  onChanged: (item) => _onItemSelected(row, item),
                ),
              ),
              cell(
                TextFormField(
                  controller: row.quantityController,
                  textAlign: TextAlign.right,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              cell(
                TextFormField(
                  controller: row.unitPriceController,
                  textAlign: TextAlign.right,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              cell(Text(formatAmount(row.amount), textAlign: TextAlign.right)),
              cell(_buildTaxRateCell(row)),
              IconButton(
                tooltip: '明細行を削除',
                icon: const Icon(Icons.close),
                onPressed: () => _removeRow(row),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildTaxRateCell(_DetailRow row) {
    if (row.resolvingTaxRate) {
      return const Text('解決中…', textAlign: TextAlign.right);
    }
    if (row.taxRateError != null) {
      return Text(
        'エラー',
        textAlign: TextAlign.right,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      );
    }
    final rate = row.resolvedTaxRate;
    return Text(
      rate == null ? '-' : formatRate(rate),
      textAlign: TextAlign.right,
    );
  }

  /// 税率が解決できなかった明細行の理由を、表の下に行番号付きで表示する。
  List<Widget> _buildTaxRateErrors() {
    final errorStyle = TextStyle(color: Theme.of(context).colorScheme.error);
    return [
      for (var i = 0; i < _rows.length; i++)
        if (_rows[i].taxRateError != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '${i + 1}行目: ${_rows[i].taxRateError}',
              style: errorStyle,
            ),
          ),
    ];
  }

  Widget _buildSummary() {
    final lines = _taxableLines();
    final textTheme = Theme.of(context).textTheme;
    Widget line(String label, num value, {bool emphasize = false}) {
      final style = emphasize
          ? textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)
          : textTheme.bodyMedium;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            SizedBox(width: 100, child: Text(label, style: style)),
            SizedBox(
              width: 140,
              child: Text(
                formatAmount(value),
                style: style,
                textAlign: TextAlign.right,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        line('小計', TaxAmountCalculator.subtotal(lines)),
        line('消費税', TaxAmountCalculator.taxAmount(lines)),
        line('合計', TaxAmountCalculator.totalAmount(lines), emphasize: true),
      ],
    );
  }
}
