import 'package:material_ui/material_ui.dart';

import '../../features/home/home_screen.dart';
import 'menu_entries.dart';
import 'side_menu.dart';

/// 左メニューと作業領域を並べる、ログイン後の画面全体の枠。
/// 作業領域は専用の [Navigator] を持ち、登録・変更画面も作業領域の中に表示する。
/// docs/specs/side-menu/design.md「3. AppShell」参照。
class AppShell extends StatefulWidget {
  const AppShell({super.key, this.entries});

  /// メニューの定義。省略時は [menuEntries]。テストで差し替えるための引数。
  final List<MenuEntry>? entries;

  /// 左メニューの幅。
  static const double sideMenuWidth = 220;

  /// 作業領域の最小幅。これより狭い場合は横スクロールで表示する。
  static const double minWorkAreaWidth = 1024;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  /// 横スクロールの有無で作業領域の親が変わっても、画面の状態を保つためのキー。
  final GlobalKey<NavigatorState> _workAreaKey = GlobalKey<NavigatorState>();

  MenuEntry? _selected;

  void _select(MenuEntry entry) {
    setState(() => _selected = entry);
    // 登録・変更画面を含め、それまでの画面をすべて取り除いて一覧画面だけにする
    _workAreaKey.currentState!.pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: entry.builder),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final workArea = Navigator(
      key: _workAreaKey,
      onGenerateRoute: (_) =>
          MaterialPageRoute<void>(builder: (_) => const HomeScreen()),
    );

    return Scaffold(
      body: Row(
        children: [
          SizedBox(
            width: AppShell.sideMenuWidth,
            child: SideMenu(
              entries: widget.entries ?? menuEntries,
              selected: _selected,
              onSelect: _select,
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth >= AppShell.minWorkAreaWidth) {
                  return workArea;
                }
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: AppShell.minWorkAreaWidth,
                    height: constraints.maxHeight,
                    child: workArea,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
