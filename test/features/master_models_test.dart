import 'package:fasse_front/features/items/item.dart';
import 'package:fasse_front/features/menus/menu.dart';
import 'package:fasse_front/features/suppliers/supplier.dart';
import 'package:fasse_front/features/tax_rates/tax_rate.dart';
import 'package:fasse_front/shared/models/tax_category.dart';
import 'package:flutter_test/flutter_test.dart';

/// マスタ 4 種のモデルの JSON 変換。
void main() {
  group('Item', () {
    test('fromJson / toJson', () {
      final item = Item.fromJson({
        'id': 1,
        'item_name': 'りんご',
        'unit': '個',
        'standard_price': 120,
        'tax_category': 'REDUCED',
        'is_active': false,
      });

      expect(item.id, 1);
      expect(item.taxCategory, TaxCategory.reduced);
      expect(item.isActive, isFalse);
      expect(item.toJson(), {
        'item_name': 'りんご',
        'unit': '個',
        'standard_price': 120,
        'tax_category': 'REDUCED',
        'is_active': false,
      });
    });

    test('is_activeが無い場合は有効とみなす', () {
      final item = Item.fromJson({
        'item_name': 'a',
        'unit': 'b',
        'tax_category': 'STANDARD',
      });

      expect(item.isActive, isTrue);
      expect(item.standardPrice, isNull);
    });
  });

  group('Supplier', () {
    test('fromJson / toJson', () {
      final supplier = Supplier.fromJson({
        'id': 2,
        'supplier_name': '山田商店',
        'postal_code': '100-0001',
        'address': null,
        'phone_number': '03-0000-0000',
        'email': 'a@example.com',
      });

      expect(supplier.isActive, isTrue);
      expect(supplier.toJson(), {
        'supplier_name': '山田商店',
        'postal_code': '100-0001',
        'address': null,
        'phone_number': '03-0000-0000',
        'email': 'a@example.com',
        'is_active': true,
      });
    });
  });

  group('Menu', () {
    test('fromJson / toJson', () {
      final menu = Menu.fromJson({
        'id': 3,
        'menu_name': 'ラーメン',
        'category': '麺類',
        'standard_price': 800,
        'tax_category': 'STANDARD',
        'is_active': true,
      });

      expect(menu.toJson(), {
        'menu_name': 'ラーメン',
        'category': '麺類',
        'standard_price': 800,
        'tax_category': 'STANDARD',
        'is_active': true,
      });
    });
  });

  group('TaxRate', () {
    final taxRate = TaxRate.fromJson({
      'tax_category': 'EXEMPT',
      'description': '非課税',
      'rate': 0,
      'valid_from': '2019-10-01',
      'valid_to': null,
    });

    test('登録用のJSONにはキーを含む全項目を入れる', () {
      expect(taxRate.toCreateJson(), {
        'tax_category': 'EXEMPT',
        'description': '非課税',
        'rate': 0,
        'valid_from': '2019-10-01',
        'valid_to': null,
      });
    });

    test('更新用のJSONにはキー(税区分・適用開始日)を含めない', () {
      expect(taxRate.toUpdateJson(), {
        'description': '非課税',
        'rate': 0,
        'valid_to': null,
      });
    });
  });
}
