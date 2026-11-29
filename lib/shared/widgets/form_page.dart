import 'package:material_ui/material_ui.dart';

/// 登録・変更画面の枠。上部にタイトル、中央に入力欄、左下に [登録]/[更新] と [キャンセル] を置く。
/// 作業領域の [Navigator] に push して使い、[キャンセル] では `false` を返して閉じる。
/// docs/specs/master-data/design.md「1.4 FormPage」参照。
class FormPage extends StatelessWidget {
  const FormPage({
    super.key,
    required this.title,
    required this.body,
    required this.submitLabel,
    required this.onSubmit,
    this.submitting = false,
    this.maxBodyWidth = defaultMaxBodyWidth,
  });

  /// 入力欄の最大幅の既定値。
  static const double defaultMaxBodyWidth = 720;

  final String title;

  /// 入力欄。
  final Widget body;

  /// 「登録」または「更新」。
  final String submitLabel;
  final VoidCallback onSubmit;

  /// `true` の間は [登録]/[更新] と [キャンセル] を無効にする(二重送信の防止)。
  final bool submitting;

  /// 入力欄の最大幅。伝票のように明細の表を置く画面では広げる。
  final double maxBodyWidth;

  @override
  Widget build(BuildContext context) {
    // 単独のルートとして push されるため、入力欄の描画に必要な Material を自身で持つ
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
          const Divider(height: 1),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Align(
                alignment: Alignment.topLeft,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxBodyWidth),
                  child: body,
                ),
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
            child: Row(
              children: [
                FilledButton(
                  onPressed: submitting ? null : onSubmit,
                  child: Text(submitLabel),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: submitting
                      ? null
                      : () => Navigator.of(context).pop(false),
                  child: const Text('キャンセル'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
