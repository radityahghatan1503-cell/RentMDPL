import 'package:flutter_test/flutter_test.dart';
import 'package:rent_mdpl_main/models/category_model.dart';
import 'package:rent_mdpl_main/repositories/category_repository.dart';
import 'package:rent_mdpl_main/repositories/fake_category_repository.dart';

import 'fake_local_database.dart';

void main() {
  group('SqfliteCategoryRepository (dengan FakeLocalDatabase)', () {
    late FakeLocalDatabase db;
    late CategoryRepository repository;

    setUp(() {
      db = FakeLocalDatabase();
      repository = SqfliteCategoryRepository(database: db);
    });

    test('CRUD kategori berjalan lengkap dan terurut berdasarkan nama', () async {
      final now = DateTime.now();
      final id1 = await repository.createCategory(
        CategoryModel(name: 'Tenda', createdAt: now),
      );
      final id2 = await repository.createCategory(
        CategoryModel(name: 'Carrier', createdAt: now),
      );

      final all = await repository.getAllCategories();
      expect(all.map((c) => c.name).toList(), ['Carrier', 'Tenda']);

      final fetched = await repository.getCategoryById(id1);
      expect(fetched?.name, 'Tenda');

      final updated = await repository.updateCategory(
        fetched!.copyWith(name: 'Tenda & Shelter'),
      );
      expect(updated, isTrue);
      expect((await repository.getCategoryById(id1))?.name, 'Tenda & Shelter');

      final deleted = await repository.deleteCategory(id2);
      expect(deleted, isTrue);
      expect(await repository.getCategoryById(id2), isNull);
    });

    test('createCategory menolak nama kosong', () async {
      expect(
        () => repository.createCategory(
          CategoryModel(name: '   ', createdAt: DateTime.now()),
        ),
        throwsArgumentError,
      );
    });
  });

  group('FakeCategoryRepository', () {
    test('menyediakan seed default dan mendukung CRUD', () async {
      final fake = FakeCategoryRepository();
      final initial = await fake.getAllCategories();
      expect(initial.length, 5);

      final newId = await fake.createCategory(
        CategoryModel(name: 'Jaket Gunung', createdAt: DateTime.now()),
      );
      expect((await fake.getCategoryById(newId))?.name, 'Jaket Gunung');
    });
  });
}
