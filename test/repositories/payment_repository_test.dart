import 'package:flutter_test/flutter_test.dart';
import 'package:rent_mdpl_main/core/database/database_constants.dart';
import 'package:rent_mdpl_main/models/category_model.dart';
import 'package:rent_mdpl_main/models/payment_model.dart';
import 'package:rent_mdpl_main/models/product_model.dart';
import 'package:rent_mdpl_main/repositories/auth_repository.dart';
import 'package:rent_mdpl_main/repositories/category_repository.dart';
import 'package:rent_mdpl_main/repositories/fake_payment_repository.dart';
import 'package:rent_mdpl_main/repositories/fake_product_repository.dart';
import 'package:rent_mdpl_main/repositories/fake_rental_repository.dart';
import 'package:rent_mdpl_main/repositories/payment_repository.dart';
import 'package:rent_mdpl_main/repositories/product_repository.dart';
import 'package:rent_mdpl_main/repositories/rental_repository.dart';

import 'fake_local_database.dart';

void main() {
  group('SqflitePaymentRepository (dengan FakeLocalDatabase)', () {
    late FakeLocalDatabase db;
    late RentalRepository rentalRepo;
    late PaymentRepository paymentRepo;
    late int rentalId;

    setUp(() async {
      db = FakeLocalDatabase();
      final authRepo = SqfliteAuthRepository(database: db);
      final categoryRepo = SqfliteCategoryRepository(database: db);
      final productRepo = SqfliteProductRepository(database: db);
      rentalRepo = SqfliteRentalRepository(database: db);
      paymentRepo = SqflitePaymentRepository(database: db);

      final user = await authRepo.register(
        fullName: 'Pendaki',
        email: 'bayar@test.com',
        phone: '08123',
        password: 'password123',
      );
      final catId = await categoryRepo.createCategory(
        CategoryModel(name: 'Tenda', createdAt: DateTime.now()),
      );
      final prodId = await productRepo.createProduct(
        ProductModel(
          categoryId: catId,
          name: 'Tenda 4P',
          pricePerDay: 50000,
          stock: 5,
          createdAt: DateTime.now(),
        ),
      );
      await rentalRepo.addToCart(
        userId: user.id!,
        productId: prodId,
        quantity: 1,
      );
      final rental = await rentalRepo.createRentalFromCart(
        userId: user.id!,
        startDate: DateTime(2026, 12, 20),
        endDate: DateTime(2026, 12, 22),
      );
      rentalId = rental.id!;
    });

    test('confirmPayment menandai lunas dan mengubah status rental pending -> confirmed', () async {
      final paymentId = await paymentRepo.createPayment(
        PaymentModel(
          rentalId: rentalId,
          amount: 100000,
          method: PaymentMethod.qris,
          createdAt: DateTime.now(),
        ),
      );

      final confirmed = await paymentRepo.confirmPayment(
        paymentId: paymentId,
        transactionRef: 'TRX-001',
      );
      expect(confirmed, isTrue);

      final payment = await paymentRepo.getPaymentById(paymentId);
      expect(payment?.status, PaymentStatus.paid);
      expect(payment?.paidAt, isNotNull);
      expect(payment?.transactionRef, 'TRX-001');

      final rental = await rentalRepo.getRentalDetail(rentalId);
      expect(rental?.status, RentalStatus.confirmed);
    });

    test('createPayment menolak nominal <= 0', () async {
      expect(
        () => paymentRepo.createPayment(
          PaymentModel(
            rentalId: rentalId,
            amount: 0,
            method: PaymentMethod.cash,
            createdAt: DateTime.now(),
          ),
        ),
        throwsArgumentError,
      );
    });
  });

  group('FakePaymentRepository', () {
    test('confirmPayment memperbarui status pembayaran dan sewa di memori', () async {
      final fakeProducts = FakeProductRepository();
      final fakeRentals = FakeRentalRepository(productRepository: fakeProducts);
      final fakePayments = FakePaymentRepository(rentalRepository: fakeRentals);

      await fakeRentals.addToCart(userId: 1, productId: 1, quantity: 1);
      final rental = await fakeRentals.createRentalFromCart(
        userId: 1,
        startDate: DateTime(2026, 12, 20),
        endDate: DateTime(2026, 12, 21),
      );

      final payId = await fakePayments.createPayment(
        PaymentModel(
          rentalId: rental.id!,
          amount: rental.totalPrice,
          method: PaymentMethod.transfer,
          createdAt: DateTime.now(),
        ),
      );

      await fakePayments.confirmPayment(paymentId: payId, transactionRef: 'REF-1');
      final latest = await fakePayments.getLatestPaymentByRental(rental.id!);
      expect(latest?.isPaid, isTrue);
      expect((await fakeRentals.getRentalDetail(rental.id!))?.status, RentalStatus.confirmed);
    });
  });
}
