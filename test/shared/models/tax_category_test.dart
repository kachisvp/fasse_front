import 'package:fasse_front/shared/models/tax_category.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('APIの値から税区分に変換する', () {
    expect(TaxCategory.fromApiValue('STANDARD'), TaxCategory.standard);
    expect(TaxCategory.fromApiValue('REDUCED'), TaxCategory.reduced);
    expect(TaxCategory.fromApiValue('EXEMPT'), TaxCategory.exempt);
  });

  test('未知の値の場合はArgumentErrorを送出する', () {
    expect(() => TaxCategory.fromApiValue('UNKNOWN'), throwsArgumentError);
  });

  test('表示名', () {
    expect(TaxCategory.values.map((c) => c.label), ['標準税率', '軽減税率', '非課税']);
  });
}
