import 'package:material_ui/material_ui.dart';

import '../../features/items/items_list_screen.dart';
import '../../features/menus/menus_list_screen.dart';
import '../../features/purchases/purchases_list_screen.dart';
import '../../features/sales/sales_list_screen.dart';
import '../../features/suppliers/suppliers_list_screen.dart';
import '../../features/tax_rates/tax_rates_list_screen.dart';

/// 左メニューのグループ。
/// docs/specs/side-menu/design.md「2. メニューの定義」参照。
enum MenuGroup {
  slips('伝票'),
  masters('マスタ');

  const MenuGroup(this.label);

  final String label;
}

/// 左メニューの 1 項目。選択時に [builder] の画面を作業領域に表示する。
class MenuEntry {
  const MenuEntry({
    required this.group,
    required this.label,
    required this.builder,
  });

  final MenuGroup group;
  final String label;
  final WidgetBuilder builder;
}

/// 左メニューの項目の定義。この順に表示する。
final List<MenuEntry> menuEntries = [
  MenuEntry(
    group: MenuGroup.slips,
    label: '仕入伝票',
    builder: (_) => const PurchasesListScreen(),
  ),
  MenuEntry(
    group: MenuGroup.slips,
    label: '売上伝票',
    builder: (_) => const SalesListScreen(),
  ),
  MenuEntry(
    group: MenuGroup.masters,
    label: '品目',
    builder: (_) => const ItemsListScreen(),
  ),
  MenuEntry(
    group: MenuGroup.masters,
    label: '仕入先',
    builder: (_) => const SuppliersListScreen(),
  ),
  MenuEntry(
    group: MenuGroup.masters,
    label: 'メニュー',
    builder: (_) => const MenusListScreen(),
  ),
  MenuEntry(
    group: MenuGroup.masters,
    label: '消費税率',
    builder: (_) => const TaxRatesListScreen(),
  ),
];
