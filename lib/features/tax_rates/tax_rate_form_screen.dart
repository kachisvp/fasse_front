import 'package:material_ui/material_ui.dart';

import '../../shared/models/tax_category.dart';
import '../../shared/utils/date_format.dart';
import '../../shared/widgets/date_field.dart';
import '../../shared/widgets/form_page.dart';
import '../../shared/widgets/snackbar.dart';
import 'tax_rate.dart';
import 'tax_rates_api.dart';

/// 消費税率の登録・変更画面。[taxRate] を渡した場合は変更画面になる。
/// 税区分と適用開始日は API のキーのため、変更画面では変更できない。
/// docs/specs/master-data/requirements.md「4. 登録・変更画面」参照。
class TaxRateFormScreen extends StatefulWidget {
  const TaxRateFormScreen({super.key, this.taxRate, this.api});

  final TaxRate? taxRate;

  /// テストで差し替えるための引数。省略時は [TaxRatesApi]。
  final TaxRatesApi? api;

  @override
  State<TaxRateFormScreen> createState() => _TaxRateFormScreenState();
}

class _TaxRateFormScreenState extends State<TaxRateFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TaxRatesApi _api = widget.api ?? TaxRatesApi();

  late final TextEditingController _descriptionController;
  late final TextEditingController _rateController;
  TaxCategory? _taxCategory;
  DateTime? _validFrom;
  DateTime? _validTo;
  bool _submitting = false;

  bool get _isEdit => widget.taxRate != null;

  @override
  void initState() {
    super.initState();
    final taxRate = widget.taxRate;
    _descriptionController = TextEditingController(
      text: taxRate?.description ?? '',
    );
    _rateController = TextEditingController(
      text: taxRate?.rate.toString() ?? '',
    );
    _taxCategory = taxRate?.taxCategory;
    _validFrom = taxRate == null ? null : parseIsoDate(taxRate.validFrom);
    _validTo = taxRate?.validTo == null
        ? null
        : parseIsoDate(taxRate!.validTo!);
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _rateController.dispose();
    super.dispose();
  }

  Future<DateTime?> _pickDate(DateTime? initial) {
    return showDatePicker(
      context: context,
      initialDate: initial ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
  }

  Future<void> _submit() async {
    // バックエンドは必須項目を検証しないため、送信前にクライアント側で検証する
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);
    final taxRate = TaxRate(
      taxCategory: _taxCategory!,
      description: _descriptionController.text.trim(),
      rate: num.parse(_rateController.text.trim()),
      validFrom: formatIsoDate(_validFrom!),
      validTo: _validTo == null ? null : formatIsoDate(_validTo!),
    );

    try {
      if (_isEdit) {
        await _api.update(taxRate);
      } else {
        await _api.create(taxRate);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e, stackTrace) {
      if (mounted) {
        showErrorSnackBarFor(
          context,
          e,
          fallback: '消費税率の${_isEdit ? '更新' : '登録'}に失敗しました',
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
      title: _isEdit ? '消費税率の変更' : '消費税率の追加',
      submitLabel: _isEdit ? '更新' : '登録',
      onSubmit: _submit,
      submitting: _submitting,
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<TaxCategory>(
              initialValue: _taxCategory,
              decoration: const InputDecoration(labelText: '税区分 *'),
              items: TaxCategory.values
                  .map((c) => DropdownMenuItem(value: c, child: Text(c.label)))
                  .toList(),
              onChanged: _isEdit
                  ? null
                  : (v) => setState(() => _taxCategory = v),
              validator: (v) => v == null ? '税区分を選択してください' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(labelText: '説明 *'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? '説明を入力してください' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _rateController,
              decoration: const InputDecoration(labelText: '税率(例: 0.10) *'),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (v) {
                final text = v?.trim() ?? '';
                if (text.isEmpty) return '税率を入力してください';
                return num.tryParse(text) == null ? '数値で入力してください' : null;
              },
            ),
            const SizedBox(height: 12),
            DateField(
              label: '適用開始日 *',
              text: _validFrom == null ? '未選択' : formatIsoDate(_validFrom!),
              enabled: !_isEdit,
              onTap: () async {
                final picked = await _pickDate(_validFrom);
                if (picked != null) setState(() => _validFrom = picked);
              },
              validator: (_) => _validFrom == null ? '適用開始日を選択してください' : null,
            ),
            const SizedBox(height: 12),
            DateField(
              label: '適用終了日(未設定の場合は現在も有効)',
              text: _validTo == null ? '未選択' : formatIsoDate(_validTo!),
              onTap: () async {
                final picked = await _pickDate(_validTo);
                if (picked != null) setState(() => _validTo = picked);
              },
            ),
          ],
        ),
      ),
    );
  }
}
