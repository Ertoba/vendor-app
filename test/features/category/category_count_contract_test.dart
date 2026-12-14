import 'package:flutter_test/flutter_test.dart';
import 'package:sixam_mart_store/features/category/domain/models/category_model.dart';

void main() {
  test('vendor category rollups use the current API keys', () {
    final phoneAccessories = CategoryModel.fromJson({
      'id': 1,
      'name': 'ტელეფონის აქსესუარები',
      'childs_count': 4,
      'products_count': '18',
      'childes_count': 0,
      'items_count': 0,
    });
    expect(phoneAccessories.childesCount, 4);
    expect(phoneAccessories.productsCount, 18);
  });

  test('legacy and custom category counts remain compatible', () {
    final old = CategoryModel.fromJson({'items_count': 2, 'childes_count': '1'});
    expect(old.productsCount, 2);
    expect(old.childesCount, 1);
    final roundTrip = CategoryModel.fromJson(old.toJson());
    expect(roundTrip.productsCount, 2);
    expect(roundTrip.childesCount, 1);
  });

  test('missing or malformed is not mistaken for an explicit zero', () {
    final missing = CategoryModel.fromJson({'products_count': 'bad'});
    expect(missing.productsCount, isNull);
    expect(missing.childesCount, isNull);
    final empty = CategoryModel.fromJson({'products_count': 0, 'childs_count': 0});
    expect(empty.productsCount, 0);
    expect(empty.childesCount, 0);
  });
}
