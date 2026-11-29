import 'package:material_ui/material_ui.dart';

/// ログイン後に作業領域へ最初に表示するホーム画面。
/// docs/specs/side-menu/design.md「5. HomeScreen」参照。
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const String guideText = '左のメニューから業務を選択してください';

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(guideText, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}
