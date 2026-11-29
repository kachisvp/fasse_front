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
import '../menus/menu.dart';
import '../menus/menus_api.dart';
import '../tax_rates/tax_rates_api.dart';
import 'payment_method.dart';
import 'sales_api.dart';
import 'sales_detail.dart';
import 'sales_order.dart';

class _SalesFormData {
  _SalesFormData(this.menus, this.existing);

  final List<Menu> menus;
  final SalesOrder? existing;
}

/// 画面上の明細行(未送信のローカル状態)。
class _DetailRow {
  _DetailRow({this.menu, String quantity = '', String unitPrice = ''})
    : quantityController = TextEditingController(text: quantity),
      unitPriceController = TextEditingController(text: unitPrice);

  Menu? menu;
  final TextEditingController quantityController;
  final TextEditingController unitPriceController;
  num? resolvedTaxRate;
  bool resolvingTaxRate = false;

  /// 税率が解決できなかった理由(ユーザー向けの文言)。
  String? taxRateError;

  int get quantity => int.tryParse(quantityController.text.trim()) ?? 0;
  num get unitPrice => num.tryParse(unitPriceController.text.trim()) ?? 0;
  num get amount => quantity * unitPrice;

  void dispose() {
    quantityController.dispose();
    unitPriceController.dispose();
  }
}

/// 売上伝票の登録・変更画面。ヘッダと明細を 1 画面で入力し、1 回のリクエストで送信する。
/// [salesId] を渡した場合は変更画面になる。
/// docs/specs/sales/design.md「4. 登録・変更画面」参照。
class SalesFormScreen extends StatefulWidget {
  const SalesFormScreen({
    super.key,
    this.salesId,
    this.salesApi,
    this.menusApi,
    this.taxRatesApi,
  });

  final String? salesId;

  /// テストで差し替えるための引数。省略時は既定の API クラスを使う。
  final SalesApi? salesApi;
  final MenusApi? menusApi;
  final TaxRatesApi? taxRatesApi;

  @override
  State<SalesFormScreen> createState() => _SalesFormScreenState();
}

class _SalesFormScreenState extends State<SalesFormScreen> {
  late final SalesApi _salesApi = widget.salesApi ?? SalesApi();
  late final TaxRateResolver _taxRateResolver = TaxRateResolver(
    api: widget.taxRatesApi,
  );
  final _remarksController = TextEditingController();
  final _tableNoController = TextEditingController();
  final _customerCountController = TextEditingController(text: '1');
  final _discountController = TextEditingController(text: '0');

  late Future<_SalesFormData> _loadFuture;
  List<Menu> _menus = [];

  DateTime _salesDatetime = DateTime.now();
  DateTime _businessDate = DateTime.now();
  String? _paymentMethod;
  final List<_DetailRow> _rows = [];
  bool _submitting = false;
  bool _initialized = false;

  bool get _isEdit => widget.salesId != null;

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
    _tableNoController.dispose();
    _customerCountController.dispose();
    _discountController.dispose();
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  Future<_SalesFormData> _load() async {
    final results = await Future.wait([
      (widget.menusApi ?? MenusApi()).list(),
      widget.salesId == null
          ? Future<SalesOrder?>.value()
          : _salesApi.get(widget.salesId!),
    ]);
    return _SalesFormData(results[0] as List<Menu>, results[1] as SalesOrder?);
  }

  void _initializeFromData(_SalesFormData data) {
    if (_initialized) return;
    _initialized = true;
    _menus = data.menus;

    final existing = data.existing;
    if (existing == null) return;
    _salesDatetime = parseIsoDateTime(existing.salesDatetime);
    _businessDate = parseIsoDate(existing.businessDate);
    _tableNoController.text = existing.tableNo ?? '';
    _customerCountController.text = existing.customerCount.toString();
    _discountController.text = formatInputNumber(existing.discountAmount);
    _paymentMethod = existing.paymentMethod;
    _remarksController.text = existing.remarks ?? '';
    for (final detail in existing.details) {
      final row = _DetailRow(
        menu: _menus.where((m) => m.id == detail.menuId).firstOrNull,
        quantity: detail.quantity.toString(),
        unitPrice: formatInputNumber(detail.unitPrice),
      );
      // 登録済みの明細は、登録時点の税率をそのまま使う
      row.resolvedTaxRate = detail.taxRate;
      _rows.add(row);
    }
  }

  /// 支払方法の選択肢。固定リストに無い値が登録済みの場合も、選択済みとして残す。
  List<String> _paymentMethodOptions() {
    final current = _paymentMethod;
    if (current != null && !PaymentMethod.values.contains(current)) {
      return [...PaymentMethod.values, current];
    }
    return PaymentMethod.values;
  }

  /// メニューの選択肢。論理削除済みは除くが、その行で選択済みのものは残す。
  List<Menu> _menuOptions(_DetailRow row) {
    final active = _menus.where((m) => m.isActive).toList();
    final current = row.menu;
    if (current != null && !active.any((m) => m.id == current.id)) {
      return [...active, current];
    }
    return active;
  }

  void _addRow() => setState(() => _rows.add(_DetailRow()));

  void _removeRow(_DetailRow row) {
    setState(() => _rows.remove(row));
    row.dispose();
  }

  Future<void> _onMenuSelected(_DetailRow row, Menu? menu) async {
    setState(() {
      row.menu = menu;
      if (menu != null && row.unitPriceController.text.trim().isEmpty) {
        row.unitPriceController.text = formatInputNumber(menu.standardPrice);
      }
    });
    await _resolveRowTaxRate(row);
  }

  /// メニューの税区分と営業日から、明細の税率を解決する。
  /// docs/specs/tax-calculation/design.md「2. 税率の決定」参照。
  Future<void> _resolveRowTaxRate(_DetailRow row) async {
    final menu = row.menu;
    if (menu == null) return;
    setState(() {
      row.resolvingTaxRate = true;
      row.taxRateError = null;
    });
    try {
      final rate = await _taxRateResolver.resolveRate(
        menu.taxCategory,
        _businessDate,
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

  Future<void> _pickSalesDatetime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _salesDatetime,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_salesDatetime),
    );
    if (time == null) return;
    setState(() {
      _salesDatetime = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _pickBusinessDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _businessDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() => _businessDate = picked);
    // 基準日が変わったため、入力済みの全明細の税率を解決し直す
    for (final row in _rows) {
      _resolveRowTaxRate(row);
    }
  }

  List<TaxableLine> _taxableLines() => [
    for (final r in _rows)
      if (r.menu != null && r.resolvedTaxRate != null)
        TaxableLine(amount: r.amount, taxRate: r.resolvedTaxRate!),
  ];

  /// 値引き額。未入力の場合は 0 とする。
  num get _discountAmount => num.tryParse(_discountController.text.trim()) ?? 0;

  /// クライアント側バリデーション。エラーが無ければ `null`。
  String? _validate() {
    if (_paymentMethod == null) return '支払方法を選択してください';
    final discount = _discountController.text.trim();
    if (discount.isNotEmpty && num.tryParse(discount) == null) {
      return '値引き額を数値で入力してください';
    }
    if (_rows.isEmpty) return '明細行を1件以上追加してください';
    for (final row in _rows) {
      if (row.menu == null) return '明細行のメニューを選択してください';
      if (int.tryParse(row.quantityController.text.trim()) == null) {
        return '明細行の数量を整数で入力してください';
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
    final tableNo = _tableNoController.text.trim();
    final remarks = _remarksController.text.trim();
    final sales = SalesOrder(
      id: widget.salesId,
      salesDatetime: formatIsoDateTime(_salesDatetime),
      businessDate: formatIsoDate(_businessDate),
      tableNo: tableNo.isEmpty ? null : tableNo,
      customerCount: int.tryParse(_customerCountController.text.trim()) ?? 1,
      subtotal: TaxAmountCalculator.subtotal(lines),
      taxAmount: TaxAmountCalculator.taxAmount(lines),
      discountAmount: _discountAmount,
      totalAmount: TaxAmountCalculator.totalAmount(
        lines,
        discountAmount: _discountAmount,
      ),
      paymentMethod: _paymentMethod!,
      remarks: remarks.isEmpty ? null : remarks,
      details: [
        for (final r in _rows)
          SalesDetail(
            menuId: r.menu!.id!,
            quantity: r.quantity,
            unitPrice: r.unitPrice,
            amount: r.amount,
            taxRate: r.resolvedTaxRate!,
          ),
      ],
    );

    try {
      if (_isEdit) {
        await _salesApi.update(widget.salesId!, sales);
      } else {
        await _salesApi.create(sales);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e, stackTrace) {
      if (mounted) {
        showErrorSnackBarFor(
          context,
          e,
          fallback: '売上伝票の${_isEdit ? '更新' : '登録'}に失敗しました',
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
      title: _isEdit ? '売上伝票の変更' : '売上伝票の追加',
      submitLabel: _isEdit ? '更新' : '登録',
      onSubmit: _submit,
      submitting: _submitting,
      maxBodyWidth: 960,
      body: AsyncValueBuilder<_SalesFormData>(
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
              width: 200,
              child: DateField(
                label: '営業日 *',
                text: formatIsoDate(_businessDate),
                onTap: _pickBusinessDate,
              ),
            ),
            SizedBox(
              width: 220,
              child: DateField(
                label: '売上日時 *',
                text: formatDisplayDateTime(_salesDatetime),
                onTap: _pickSalesDatetime,
              ),
            ),
            SizedBox(
              width: 120,
              child: TextFormField(
                controller: _tableNoController,
                decoration: const InputDecoration(labelText: '卓番'),
              ),
            ),
            SizedBox(
              width: 100,
              child: TextFormField(
                controller: _customerCountController,
                decoration: const InputDecoration(labelText: '人数'),
                keyboardType: TextInputType.number,
              ),
            ),
            SizedBox(
              width: 180,
              child: DropdownButtonFormField<String>(
                initialValue: _paymentMethod,
                isExpanded: true,
                decoration: const InputDecoration(labelText: '支払方法 *'),
                items: [
                  for (final m in _paymentMethodOptions())
                    DropdownMenuItem(value: m, child: Text(m)),
                ],
                onChanged: (v) => setState(() => _paymentMethod = v),
              ),
            ),
            SizedBox(
              width: 140,
              child: TextFormField(
                controller: _discountController,
                decoration: const InputDecoration(labelText: '値引き額'),
                textAlign: TextAlign.right,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => setState(() {}),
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
            header('メニュー *'),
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
                DropdownButtonFormField<Menu>(
                  initialValue: row.menu,
                  isExpanded: true,
                  hint: const Text('メニューを選択'),
                  items: [
                    for (final m in _menuOptions(row))
                      DropdownMenuItem(
                        value: m,
                        child: Text(
                          m.isActive ? m.menuName : '${m.menuName}(取扱終了)',
                        ),
                      ),
                  ],
                  onChanged: (menu) => _onMenuSelected(row, menu),
                ),
              ),
              cell(
                TextFormField(
                  controller: row.quantityController,
                  textAlign: TextAlign.right,
                  keyboardType: TextInputType.number,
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
        line('値引き額', _discountAmount),
        line(
          '合計',
          TaxAmountCalculator.totalAmount(
            lines,
            discountAmount: _discountAmount,
          ),
          emphasize: true,
        ),
      ],
    );
  }
}
