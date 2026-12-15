import 'package:flutter_test/flutter_test.dart';
import 'package:rent_mdpl_main/models/category_model.dart';
import 'package:rent_mdpl_main/models/product_model.dart';
import 'package:rent_mdpl_main/repositories/category_repository.dart';
import 'package:rent_mdpl_main/repositories/fake_product_repository.dart';
import 'package:rent_mdpl_main/repositories/product_repository.dart';

import 'fake_local_database.dart';

void main() {
  group('SqfliteProductRepository (dengan FakeLocalDatabase)', () {
    late FakeLocalDatabase db;
    late CategoryRepository categoryRepo;
    late ProductRepository productRepo;
    late int tendaCatId;
    late int tasCatId;

    setUp(() async {
      db = FakeLocalDatabase();
      categoryRepo = SqfliteCategoryRepository(database: db);
      productRepo = SqfliteProductRepository(database: db);

      final now = DateTime.now();
      tendaCatId = await categoryRepo.createCategory(
        CategoryModel(name: 'Tenda', createdAt: now),
      );
      tasCatId = await categoryRepo.createCategory(
        CategoryModel(name: 'Carrier', createdAt: now),
      );
    });

    test('create, getAll, filter kategori, dan search produk berfungsi', () async {
      final now = DateTime.now();
      await productRepo.createProduct(
        ProductModel(
          categoryId: tendaCatId,
          name: 'Tenda Dome 4P',
          description: 'Tenda tahan badai',
          pricePerDay: 55000,
          stock: 4,
          createdAt: now,
        ),
      );
      await productRepo.createProduct(
        ProductModel(
          categoryId: tasCatId,
          name: 'Carrier 60L',
          description: 'Tas gunung',
          pricePerDay: 35000,
          stock: 0,
          isAvailable: false,
          createdAt: now,
        ),
      );

      final all = await productRepo.getAllProducts();
      expect(all.length, 2);

      final availableOnly = await productRepo.getAllProducts(onlyAvailable: true);
      expect(availableOnly.length, 1);
      expect(availableOnly.first.categoryName, 'Tenda');

      final byCat = await productRepo.getProductsByCategory(tasCatId);
      expect(byCat.length, 1);
      expect(byCat.first.name, 'Carrier 60L');

      final searched = await productRepo.searchProducts('dome');
      expect(searched.length, 1);
      expect(searched.first.name, 'Tenda Dome 4P');
    });

    test('updateStock mengubah stok dan status ketersediaan', () async {
      final id = await productRepo.createProduct(
        ProductModel(
          categoryId: tendaCatId,
          name: 'Headlamp LED',
          pricePerDay: 15000,
          stock: 5,
          createdAt: DateTime.now(),
        ),
      );

      await productRepo.updateStock(id, 0);
      final outOfStock = await productRepo.getProductById(id);
      expect(outOfStock?.stock, 0);
      expect(outOfStock?.isAvailable, isFalse);

      expect(() => productRepo.updateStock(id, -1), throwsArgumentError);
    });
  });

  group('FakeProductRepository', () {
    test('pencarian dan filter kategori berjalan konsisten', () async {
      final fake = FakeProductRepository();
      final results = await fake.searchProducts('Carrier');
      expect(results.length, 1);
      expect(results.first.name, contains('Carrier'));
    });
  });
}
