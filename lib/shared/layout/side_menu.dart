import 'package:material_ui/material_ui.dart';

import 'menu_entries.dart';

/// 画面左側に常に表示するメニュー。
/// docs/specs/side-menu/design.md「4. SideMenu」参照。
class SideMenu extends StatelessWidget {
  const SideMenu({
    super.key,
    required this.entries,
    required this.selected,
    required this.onSelect,
  });

  final List<MenuEntry> entries;

  /// 選択中の項目。ホーム画面を表示している間は `null`。
  final MenuEntry? selected;
  final ValueChanged<MenuEntry> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final children = <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
        child: Text('Fasse', style: theme.textTheme.titleLarge),
      ),
    ];

    MenuGroup? currentGroup;
    for (final entry in entries) {
      if (entry.group != currentGroup) {
        currentGroup = entry.group;
        children.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(
              entry.group.label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        );
      }
      children.add(
        ListTile(
          dense: true,
          contentPadding: const EdgeInsets.only(left: 28, right: 16),
          title: Text(entry.label),
          selected: identical(entry, selected),
          selectedTileColor: theme.colorScheme.secondaryContainer,
          onTap: () => onSelect(entry),
        ),
      );
    }

    return ListView(children: children);
  }
}
