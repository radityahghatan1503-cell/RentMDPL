import 'package:flutter_test/flutter_test.dart';
import 'package:rent_mdpl_main/core/database/database_constants.dart';
import 'package:rent_mdpl_main/models/category_model.dart';
import 'package:rent_mdpl_main/models/product_model.dart';
import 'package:rent_mdpl_main/repositories/auth_repository.dart';
import 'package:rent_mdpl_main/repositories/category_repository.dart';
import 'package:rent_mdpl_main/repositories/fake_product_repository.dart';
import 'package:rent_mdpl_main/repositories/fake_rental_repository.dart';
import 'package:rent_mdpl_main/repositories/product_repository.dart';
import 'package:rent_mdpl_main/repositories/rental_repository.dart';

import 'fake_local_database.dart';

void main() {
  group('SqfliteRentalRepository (dengan FakeLocalDatabase)', () {
    late FakeLocalDatabase db;
    late AuthRepository authRepo;
    late CategoryRepository categoryRepo;
    late ProductRepository productRepo;
    late RentalRepository rentalRepo;
    late int userId;
    late int productId;

    setUp(() async {
      db = FakeLocalDatabase();
      authRepo = SqfliteAuthRepository(database: db);
      categoryRepo = SqfliteCategoryRepository(database: db);
      productRepo = SqfliteProductRepository(database: db);
      rentalRepo = SqfliteRentalRepository(database: db);

      final user = await authRepo.register(
        fullName: 'Pendaki',
        email: 'pendaki@test.com',
        phone: '08123',
        password: 'password123',
      );
      userId = user.id!;

      final catId = await categoryRepo.createCategory(
        CategoryModel(name: 'Tenda', createdAt: DateTime.now()),
      );
      productId = await productRepo.createProduct(
        ProductModel(
          categoryId: catId,
          name: 'Tenda 4P',
          pricePerDay: 50000,
          stock: 5,
          createdAt: DateTime.now(),
        ),
      );
    });

    test('addToCart menggabungkan item yang sama dan menolak melebihi stok', () async {
      await rentalRepo.addToCart(userId: userId, productId: productId, quantity: 2);
      await rentalRepo.addToCart(userId: userId, productId: productId, quantity: 2);

      final cart = await rentalRepo.getCartItems(userId);
      expect(cart.length, 1);
      expect(cart.first.quantity, 4);

      expect(
        () => rentalRepo.addToCart(
          userId: userId,
          productId: productId,
          quantity: 2,
        ),
        throwsStateError,
      );
    });

    test('createRentalFromCart menghitung total, mengurangi stok, dan mengosongkan keranjang', () async {
      await rentalRepo.addToCart(userId: userId, productId: productId, quantity: 2);

      final start = DateTime(2026, 12, 20);
      final end = DateTime(2026, 12, 23); // 3 hari
      final rental = await rentalRepo.createRentalFromCart(
        userId: userId,
        startDate: start,
        endDate: end,
        notes: 'Ambil pagi',
      );

      expect(rental.id, isNotNull);
      expect(rental.totalPrice, 50000 * 2 * 3);
      expect(rental.items.length, 1);
      expect(await rentalRepo.getCartItems(userId), isEmpty);

      final updatedProduct = await productRepo.getProductById(productId);
      expect(updatedProduct?.stock, 3);
    });

    test('updateRentalStatus ke returned mengembalikan stok produk', () async {
      await rentalRepo.addToCart(userId: userId, productId: productId, quantity: 2);
      final rental = await rentalRepo.createRentalFromCart(
        userId: userId,
        startDate: DateTime(2026, 12, 20),
        endDate: DateTime(2026, 12, 21),
      );

      expect((await productRepo.getProductById(productId))?.stock, 3);

      final ok = await rentalRepo.updateRentalStatus(
        rentalId: rental.id!,
        status: RentalStatus.returned,
      );
      expect(ok, isTrue);

      final detail = await rentalRepo.getRentalDetail(rental.id!);
      expect(detail?.status, RentalStatus.returned);
      expect(detail?.returnedAt, isNotNull);
      expect((await productRepo.getProductById(productId))?.stock, 5);
    });
  });

  group('FakeRentalRepository', () {
    test('checkout dan pengembalian stok sinkron dengan FakeProductRepository', () async {
      final fakeProducts = FakeProductRepository();
      final fakeRentals = FakeRentalRepository(productRepository: fakeProducts);

      await fakeRentals.addToCart(userId: 1, productId: 1, quantity: 2);
      final rental = await fakeRentals.createRentalFromCart(
        userId: 1,
        startDate: DateTime(2026, 12, 20),
        endDate: DateTime(2026, 12, 22),
      );

      expect((await fakeProducts.getProductById(1))?.stock, 6);

      await fakeRentals.updateRentalStatus(
        rentalId: rental.id!,
        status: RentalStatus.cancelled,
      );
      expect((await fakeProducts.getProductById(1))?.stock, 8);
    });
  });
}
