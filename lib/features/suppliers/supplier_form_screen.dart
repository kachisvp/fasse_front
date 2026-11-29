import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/form_page.dart';
import '../../shared/widgets/snackbar.dart';
import 'supplier.dart';
import 'suppliers_api.dart';

/// 仕入先の登録・変更画面。[supplier] を渡した場合は変更画面になる。
/// docs/specs/master-data/requirements.md「4. 登録・変更画面」参照。
class SupplierFormScreen extends StatefulWidget {
  const SupplierFormScreen({super.key, this.supplier, this.api});

  final Supplier? supplier;

  /// テストで差し替えるための引数。省略時は [SuppliersApi]。
  final SuppliersApi? api;

  @override
  State<SupplierFormScreen> createState() => _SupplierFormScreenState();
}

class _SupplierFormScreenState extends State<SupplierFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final SuppliersApi _api = widget.api ?? SuppliersApi();

  late final TextEditingController _nameController;
  late final TextEditingController _postalCodeController;
  late final TextEditingController _addressController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  bool _isActive = true;
  bool _submitting = false;

  bool get _isEdit => widget.supplier != null;

  @override
  void initState() {
    super.initState();
    final supplier = widget.supplier;
    _nameController = TextEditingController(text: supplier?.supplierName ?? '');
    _postalCodeController = TextEditingController(
      text: supplier?.postalCode ?? '',
    );
    _addressController = TextEditingController(text: supplier?.address ?? '');
    _phoneController = TextEditingController(text: supplier?.phoneNumber ?? '');
    _emailController = TextEditingController(text: supplier?.email ?? '');
    _isActive = supplier?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _postalCodeController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  /// 未入力の任意項目は `null` として送信する。
  String? _optional(TextEditingController controller) {
    final text = controller.text.trim();
    return text.isEmpty ? null : text;
  }

  Future<void> _submit() async {
    // バックエンドは必須項目を検証しないため、送信前にクライアント側で検証する
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);
    final supplier = Supplier(
      id: widget.supplier?.id,
      supplierName: _nameController.text.trim(),
      postalCode: _optional(_postalCodeController),
      address: _optional(_addressController),
      phoneNumber: _optional(_phoneController),
      email: _optional(_emailController),
      isActive: _isActive,
    );

    try {
      if (_isEdit) {
        await _api.update(widget.supplier!.id!, supplier);
      } else {
        await _api.create(supplier);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e, stackTrace) {
      if (mounted) {
        showErrorSnackBarFor(
          context,
          e,
          fallback: '仕入先の${_isEdit ? '更新' : '登録'}に失敗しました',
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
      title: _isEdit ? '仕入先の変更' : '仕入先の追加',
      submitLabel: _isEdit ? '更新' : '登録',
      onSubmit: _submit,
      submitting: _submitting,
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: '仕入先名 *'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? '仕入先名を入力してください' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _postalCodeController,
              decoration: const InputDecoration(labelText: '郵便番号'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _addressController,
              decoration: const InputDecoration(labelText: '住所'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneController,
              decoration: const InputDecoration(labelText: '電話番号'),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emailController,
              decoration: const InputDecoration(labelText: 'メールアドレス'),
              keyboardType: TextInputType.emailAddress,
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
