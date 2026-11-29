import 'package:material_ui/material_ui.dart';

import '../../shared/models/tax_category.dart';
import '../../shared/widgets/form_page.dart';
import '../../shared/widgets/snackbar.dart';
import 'item.dart';
import 'items_api.dart';

/// 品目の登録・変更画面。[item] を渡した場合は変更画面になる。
/// docs/specs/master-data/requirements.md「4. 登録・変更画面」参照。
class ItemFormScreen extends StatefulWidget {
  const ItemFormScreen({super.key, this.item, this.api});

  final Item? item;

  /// テストで差し替えるための引数。省略時は [ItemsApi]。
  final ItemsApi? api;

  @override
  State<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends State<ItemFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final ItemsApi _api = widget.api ?? ItemsApi();

  late final TextEditingController _itemNameController;
  late final TextEditingController _unitController;
  late final TextEditingController _priceController;
  TaxCategory? _taxCategory;
  bool _isActive = true;
  bool _submitting = false;

  bool get _isEdit => widget.item != null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _itemNameController = TextEditingController(text: item?.itemName ?? '');
    _unitController = TextEditingController(text: item?.unit ?? '');
    _priceController = TextEditingController(
      text: item?.standardPrice?.toString() ?? '',
    );
    _taxCategory = item?.taxCategory;
    _isActive = item?.isActive ?? true;
  }

  @override
  void dispose() {
    _itemNameController.dispose();
    _unitController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    // バックエンドは必須項目を検証しないため、送信前にクライアント側で検証する
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);
    final priceText = _priceController.text.trim();
    final item = Item(
      id: widget.item?.id,
      itemName: _itemNameController.text.trim(),
      unit: _unitController.text.trim(),
      standardPrice: priceText.isEmpty ? null : num.parse(priceText),
      taxCategory: _taxCategory!,
      isActive: _isActive,
    );

    try {
      if (_isEdit) {
        await _api.update(widget.item!.id!, item);
      } else {
        await _api.create(item);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e, stackTrace) {
      if (mounted) {
        showErrorSnackBarFor(
          context,
          e,
          fallback: '品目の${_isEdit ? '更新' : '登録'}に失敗しました',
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
      title: _isEdit ? '品目の変更' : '品目の追加',
      submitLabel: _isEdit ? '更新' : '登録',
      onSubmit: _submit,
      submitting: _submitting,
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _itemNameController,
              decoration: const InputDecoration(labelText: '品目名 *'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? '品目名を入力してください' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _unitController,
              decoration: const InputDecoration(labelText: '単位 *'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? '単位を入力してください' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _priceController,
              decoration: const InputDecoration(labelText: '標準単価(税抜)'),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (v) {
                final text = v?.trim() ?? '';
                if (text.isEmpty) return null;
                return num.tryParse(text) == null ? '数値で入力してください' : null;
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<TaxCategory>(
              initialValue: _taxCategory,
              decoration: const InputDecoration(labelText: '税区分 *'),
              items: TaxCategory.values
                  .map((c) => DropdownMenuItem(value: c, child: Text(c.label)))
                  .toList(),
              onChanged: (v) => setState(() => _taxCategory = v),
              validator: (v) => v == null ? '税区分を選択してください' : null,
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('有効'),
              value: _isActive,
              onChanged: (v) => setState(() => _isActive = v),
            ),
          ],
        ),
      ),
    );
  }
}
