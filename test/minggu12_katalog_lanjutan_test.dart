import 'package:flutter_test/flutter_test.dart';

import 'package:case_iphone_caca/data/repositories/impl/mock_product_repo.dart';
import 'package:case_iphone_caca/providers/product_provider.dart';

void main() {
  Future<ProductProvider> siap() async {
    final products = ProductProvider(MockProductRepository());
    await products.loadInitialData();
    return products;
  }

  test('filter rentang harga menyaring katalog', () async {
    final products = await siap();
    final semua = products.visibleCases.length;

    products.selectPriceRange('Di bawah 100rb');
    final murah = products.visibleCases;
    expect(murah, isNotEmpty);
    expect(murah.length, lessThan(semua));
    expect(murah.every((item) => item.price < 100000), isTrue);

    products.selectPriceRange('Di atas 200rb');
    expect(products.visibleCases.every((item) => item.price > 200000), isTrue);
  });

  test('urutan harga dan rating bekerja', () async {
    final products = await siap();

    products.selectSort('Harga terendah');
    final murah = products.visibleCases;
    for (var i = 1; i < murah.length; i++) {
      expect(murah[i].price >= murah[i - 1].price, isTrue);
    }

    products.selectSort('Harga tertinggi');
    final mahal = products.visibleCases;
    for (var i = 1; i < mahal.length; i++) {
      expect(mahal[i].price <= mahal[i - 1].price, isTrue);
    }

    products.selectSort('Rating tertinggi');
    final rating = products.visibleCases;
    for (var i = 1; i < rating.length; i++) {
      expect(rating[i].rating <= rating[i - 1].rating, isTrue);
    }
  });

  test('favorit bisa ditandai dan difilter', () async {
    final products = await siap();
    final id = products.allCases.first.id;

    products.toggleFavorite(id);
    expect(products.isFavorite(id), isTrue);

    products.toggleFavoritesOnly();
    expect(products.visibleCases.map((item) => item.id), <String>[id]);

    products.toggleFavorite(id);
    expect(products.visibleCases, isEmpty);

    products.resetFilters();
    expect(products.favoritesOnly, isFalse);
    expect(products.visibleCases.length, products.allCases.length);
  });

  test('pencarian juga cocok dengan fitur produk', () async {
    final products = await siap();
    products.setSearchQuery('MagSafe');
    final hasil = products.visibleCases;
    expect(hasil, isNotEmpty);
    expect(hasil.every((item) => item.features.contains('MagSafe')), isTrue);
  });
}
