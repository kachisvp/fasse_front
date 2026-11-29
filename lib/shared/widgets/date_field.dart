import 'package:material_ui/material_ui.dart';

/// 押すと日付選択(または期間選択)を開く、読み取り専用の入力欄。
/// [validator] を指定すると [Form] の検証に参加する。
class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.label,
    required this.text,
    required this.onTap,
    this.enabled = true,
    this.validator,
  });

  final String label;

  /// 欄に表示する文字列(未選択時は「未選択」等)。
  final String text;
  final VoidCallback onTap;
  final bool enabled;
  final FormFieldValidator<void>? validator;

  @override
  Widget build(BuildContext context) {
    return FormField<void>(
      validator: validator,
      builder: (field) => InkWell(
        onTap: enabled ? onTap : null,
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            enabled: enabled,
            errorText: field.errorText,
            suffixIcon: const Icon(Icons.calendar_today),
          ),
          child: Text(text),
        ),
      ),
    );
  }
}
