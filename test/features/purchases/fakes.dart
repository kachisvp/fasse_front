import 'package:fasse_front/features/items/item.dart';
import 'package:fasse_front/features/items/items_api.dart';
import 'package:fasse_front/features/purchases/purchase.dart';
import 'package:fasse_front/features/purchases/purchases_api.dart';
import 'package:fasse_front/features/suppliers/supplier.dart';
import 'package:fasse_front/features/suppliers/suppliers_api.dart';

/// 仕入伝票の画面テスト用の API。

class FakePurchasesApi implements PurchasesApi {
  FakePurchasesApi({this.purchases = const [], this.existing});

  List<Purchase> purchases;
  final Purchase? existing;
  final List<(DateTime, DateTime)> listCalls = [];
  final List<Purchase> created = [];
  final List<(String, Purchase)> updated = [];
  final List<String> deletedIds = [];

  @override
  Future<List<Purchase>> list({
    required DateTime from,
    required DateTime to,
  }) async {
    listCalls.add((from, to));
    return purchases;
  }

  @override
  Future<Purchase> get(String id) async => existing!;

  @override
  Future<Purchase> create(Purchase purchase) async {
    created.add(purchase);
    return purchase;
  }

  @override
  Future<Purchase> update(String id, Purchase purchase) async {
    updated.add((id, purchase));
    return purchase;
  }

  @override
  Future<void> delete(String id) async => deletedIds.add(id);
}

class FakeSuppliersApi implements SuppliersApi {
  FakeSuppliersApi(this.suppliers);

  final List<Supplier> suppliers;

  @override
  Future<List<Supplier>> list() async => suppliers;

  @override
  Future<Supplier> create(Supplier supplier) => throw UnimplementedError();

  @override
  Future<Supplier> update(int id, Supplier supplier) =>
      throw UnimplementedError();

  @override
  Future<void> delete(int id) => throw UnimplementedError();
}

class FakeItemsApi implements ItemsApi {
  FakeItemsApi(this.items);

  final List<Item> items;

  @override
  Future<List<Item>> list() async => items;

  @override
  Future<Item> create(Item item) => throw UnimplementedError();

  @override
  Future<Item> update(int id, Item item) => throw UnimplementedError();

  @override
  Future<void> delete(int id) => throw UnimplementedError();
}
