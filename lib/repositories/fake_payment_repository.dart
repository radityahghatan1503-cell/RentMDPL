import '../core/database/database_constants.dart';
import '../models/payment_model.dart';
import 'fake_rental_repository.dart';
import 'payment_repository.dart';

/// Implementasi palsu (in-memory) dari [PaymentRepository] untuk pengembangan paralel & unit test.
class FakePaymentRepository implements PaymentRepository {
  FakePaymentRepository({this.rentalRepository});

  final FakeRentalRepository? rentalRepository;
  final List<PaymentModel> _payments = [];
  int _nextId = 1;

  @override
  Future<int> createPayment(PaymentModel payment) async {
    if (payment.amount <= 0) {
      throw ArgumentError('Nominal pembayaran harus lebih dari 0.');
    }
    final id = _nextId++;
    _payments.add(payment.copyWith(id: id));
    return id;
  }

  @override
  Future<PaymentModel?> getPaymentById(int id) async {
    final index = _payments.indexWhere((p) => p.id == id);
    return index == -1 ? null : _payments[index];
  }

  @override
  Future<List<PaymentModel>> getPaymentsByRental(int rentalId) async {
    return _payments.where((p) => p.rentalId == rentalId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<PaymentModel?> getLatestPaymentByRental(int rentalId) async {
    final list = await getPaymentsByRental(rentalId);
    return list.isEmpty ? null : list.first;
  }

  @override
  Future<bool> confirmPayment({
    required int paymentId,
    String? transactionRef,
    String? proofImageUrl,
  }) async {
    final index = _payments.indexWhere((p) => p.id == paymentId);
    if (index == -1) {
      return false;
    }

    final current = _payments[index];
    _payments[index] = current.copyWith(
      status: PaymentStatus.paid,
      paidAt: DateTime.now(),
      transactionRef: transactionRef ?? current.transactionRef,
      proofImageUrl: proofImageUrl ?? current.proofImageUrl,
    );

    final rentalRepo = rentalRepository;
    if (rentalRepo != null) {
      final rental = await rentalRepo.getRentalDetail(current.rentalId);
      if (rental != null && rental.status == RentalStatus.pending) {
        await rentalRepo.updateRentalStatus(
          rentalId: current.rentalId,
          status: RentalStatus.confirmed,
        );
      }
    }

    return true;
  }

  @override
  Future<bool> updatePaymentStatus({
    required int paymentId,
    required String status,
    String? transactionRef,
    String? proofImageUrl,
  }) async {
    final index = _payments.indexWhere((p) => p.id == paymentId);
    if (index == -1) {
      return false;
    }

    final current = _payments[index];
    _payments[index] = current.copyWith(
      status: status,
      paidAt: status == PaymentStatus.paid ? DateTime.now() : current.paidAt,
      transactionRef: transactionRef ?? current.transactionRef,
      proofImageUrl: proofImageUrl ?? current.proofImageUrl,
    );
    return true;
  }
}
