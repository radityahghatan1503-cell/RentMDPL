import '../core/database/app_database.dart';
import '../core/database/database_constants.dart';
import '../models/payment_model.dart';

/// Kontrak abstrak untuk pencatatan dan verifikasi pembayaran sewa.
abstract class PaymentRepository {
  Future<int> createPayment(PaymentModel payment);

  Future<PaymentModel?> getPaymentById(int id);

  Future<List<PaymentModel>> getPaymentsByRental(int rentalId);

  Future<PaymentModel?> getLatestPaymentByRental(int rentalId);

  Future<bool> confirmPayment({
    required int paymentId,
    String? transactionRef,
    String? proofImageUrl,
  });

  Future<bool> updatePaymentStatus({
    required int paymentId,
    required String status,
    String? transactionRef,
    String? proofImageUrl,
  });
}

/// Implementasi [PaymentRepository] berbasis SQLite (`sqflite`).
class SqflitePaymentRepository implements PaymentRepository {
  SqflitePaymentRepository({LocalDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final LocalDatabase _database;

  @override
  Future<int> createPayment(PaymentModel payment) async {
    if (payment.amount <= 0) {
      throw ArgumentError('Nominal pembayaran harus lebih dari 0.');
    }

    return _database.insert(
      TableNames.payments,
      payment.toMap(includeId: false),
    );
  }

  @override
  Future<PaymentModel?> getPaymentById(int id) async {
    final rows = await _database.query(
      TableNames.payments,
      where: '${PaymentColumns.id} = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return PaymentModel.fromMap(rows.first);
  }

  @override
  Future<List<PaymentModel>> getPaymentsByRental(int rentalId) async {
    final rows = await _database.query(
      TableNames.payments,
      where: '${PaymentColumns.rentalId} = ?',
      whereArgs: [rentalId],
      orderBy: '${PaymentColumns.createdAt} DESC',
    );
    return rows.map(PaymentModel.fromMap).toList();
  }

  @override
  Future<PaymentModel?> getLatestPaymentByRental(int rentalId) async {
    final rows = await _database.query(
      TableNames.payments,
      where: '${PaymentColumns.rentalId} = ?',
      whereArgs: [rentalId],
      orderBy: '${PaymentColumns.createdAt} DESC',
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return PaymentModel.fromMap(rows.first);
  }

  @override
  Future<bool> confirmPayment({
    required int paymentId,
    String? transactionRef,
    String? proofImageUrl,
  }) async {
    return _database.transaction((txn) async {
      final rows = await txn.query(
        TableNames.payments,
        where: '${PaymentColumns.id} = ?',
        whereArgs: [paymentId],
        limit: 1,
      );
      if (rows.isEmpty) {
        return false;
      }

      final payment = PaymentModel.fromMap(rows.first);
      final now = DateTime.now().toIso8601String();

      final updatedRows = await txn.update(
        TableNames.payments,
        {
          PaymentColumns.status: PaymentStatus.paid,
          PaymentColumns.paidAt: now,
          PaymentColumns.transactionRef: ?transactionRef,
          PaymentColumns.proofImageUrl: ?proofImageUrl,
        },
        where: '${PaymentColumns.id} = ?',
        whereArgs: [paymentId],
      );

      if (updatedRows == 0) {
        return false;
      }

      await txn.update(
        TableNames.rentals,
        {
          RentalColumns.status: RentalStatus.confirmed,
          RentalColumns.updatedAt: now,
        },
        where: '${RentalColumns.id} = ? AND ${RentalColumns.status} = ?',
        whereArgs: [payment.rentalId, RentalStatus.pending],
      );

      return true;
    });
  }

  @override
  Future<bool> updatePaymentStatus({
    required int paymentId,
    required String status,
    String? transactionRef,
    String? proofImageUrl,
  }) async {
    final updateValues = <String, Object?>{
      PaymentColumns.status: status,
      if (status == PaymentStatus.paid)
        PaymentColumns.paidAt: DateTime.now().toIso8601String(),
      PaymentColumns.transactionRef: ?transactionRef,
      PaymentColumns.proofImageUrl: ?proofImageUrl,
    };

    final count = await _database.update(
      TableNames.payments,
      updateValues,
      where: '${PaymentColumns.id} = ?',
      whereArgs: [paymentId],
    );
    return count > 0;
  }
}
