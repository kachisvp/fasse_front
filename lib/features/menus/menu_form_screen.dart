import 'package:material_ui/material_ui.dart';

import '../../shared/models/tax_category.dart';
import '../../shared/widgets/form_page.dart';
import '../../shared/widgets/snackbar.dart';
import 'menu.dart';
import 'menus_api.dart';

/// メニューの登録・変更画面。[menu] を渡した場合は変更画面になる。
/// docs/specs/master-data/requirements.md「4. 登録・変更画面」参照。
class MenuFormScreen extends StatefulWidget {
  const MenuFormScreen({super.key, this.menu, this.api});

  final Menu? menu;

  /// テストで差し替えるための引数。省略時は [MenusApi]。
  final MenusApi? api;

  @override
  State<MenuFormScreen> createState() => _MenuFormScreenState();
}

class _MenuFormScreenState extends State<MenuFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final MenusApi _api = widget.api ?? MenusApi();

  late final TextEditingController _menuNameController;
  late final TextEditingController _categoryController;
  late final TextEditingController _priceController;
  TaxCategory? _taxCategory;
  bool _isActive = true;
  bool _submitting = false;

  bool get _isEdit => widget.menu != null;

  @override
  void initState() {
    super.initState();
    final menu = widget.menu;
    _menuNameController = TextEditingController(text: menu?.menuName ?? '');
    _categoryController = TextEditingController(text: menu?.category ?? '');
    _priceController = TextEditingController(
      text: menu?.standardPrice.toString() ?? '',
    );
    _taxCategory = menu?.taxCategory;
    _isActive = menu?.isActive ?? true;
  }

  @override
  void dispose() {
    _menuNameController.dispose();
    _categoryController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    // バックエンドは必須項目を検証しないため、送信前にクライアント側で検証する
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);
    final menu = Menu(
      id: widget.menu?.id,
      menuName: _menuNameController.text.trim(),
      category: _categoryController.text.trim(),
      standardPrice: num.parse(_priceController.text.trim()),
      taxCategory: _taxCategory!,
      isActive: _isActive,
    );

    try {
      if (_isEdit) {
        await _api.update(widget.menu!.id!, menu);
      } else {
        await _api.create(menu);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e, stackTrace) {
      if (mounted) {
        showErrorSnackBarFor(
          context,
          e,
          fallback: 'メニューの${_isEdit ? '更新' : '登録'}に失敗しました',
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
      title: _isEdit ? 'メニューの変更' : 'メニューの追加',
      submitLabel: _isEdit ? '更新' : '登録',
      onSubmit: _submit,
      submitting: _submitting,
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _menuNameController,
              decoration: const InputDecoration(labelText: 'メニュー名 *'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'メニュー名を入力してください' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _categoryController,
              decoration: const InputDecoration(labelText: 'カテゴリ *'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'カテゴリを入力してください' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _priceController,
              decoration: const InputDecoration(labelText: '標準価格(税抜) *'),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (v) {
                final text = v?.trim() ?? '';
                if (text.isEmpty) return '標準価格を入力してください';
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
