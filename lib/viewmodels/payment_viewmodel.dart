
import 'package:flutter/foundation.dart';
import '../models/payment_model.dart';
import '../repositories/payment_repository.dart';
import '../repositories/rental_repository.dart';
import '../core/database/database_constants.dart';

class PaymentViewModel extends ChangeNotifier {
  final PaymentRepository _paymentRepository;
  final RentalRepository _rentalRepository;

  PaymentViewModel(
    this._paymentRepository,
    this._rentalRepository,
  );

  // STATE
  PaymentModel? _payment;

  bool _isLoading = false;
  String? _errorMessage;

  String _selectedPaymentMethod =
      PaymentMethod.transfer;

  final List<String> _paymentMethods = [
    PaymentMethod.transfer,
    PaymentMethod.qris,
    PaymentMethod.ewallet,
    PaymentMethod.cash,
  ];

  // GETTERS
  PaymentModel? get payment => _payment;

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  bool get isPaid => _payment?.isPaid ?? false;

  int get paymentAmount => _payment?.amount ?? 0;

  String get selectedPaymentMethod =>
      _selectedPaymentMethod;

  List<String> get paymentMethods =>
      List.unmodifiable(_paymentMethods);

  // STATE MANAGEMENT
  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  // SELECT PAYMENT METHOD
  void selectPaymentMethod(String method) {
    if (_isLoading) return;

    if (!_paymentMethods.contains(method)) {
      _setError('Metode pembayaran tidak valid');
      return;
    }

    if (_payment?.status == PaymentStatus.pending ||
        _payment?.status == PaymentStatus.unpaid) {
      _setError('Pembayaran sudah dibuat');
      return;
    }

    _selectedPaymentMethod = method;
    _errorMessage = null;

    notifyListeners();
  }

  // CREATE PAYMENT
  Future<bool> createPayment({
    required int userId,
    required int rentalId,
    required String paymentMethod,
  }) async {
    if (_isLoading) return false;

    if (userId <= 0 || rentalId <= 0) {
      _setError('Pengguna atau penyewaan tidak valid');
      return false;
    }

    if (!_paymentMethods.contains(paymentMethod)) {
      _setError('Metode pembayaran tidak valid');
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    _payment = null;

    notifyListeners();

    try {
      // Ambil data transaksi penyewaan.
      final rental =
          await _rentalRepository.getRentalDetail(
        rentalId,
      );

      if (rental == null) {
        _errorMessage = 'Penyewaan tidak ditemukan';
        return false;
      }

      if (rental.userId != userId) {
        _errorMessage = 'Penyewaan bukan milik pengguna';
        return false;
      }

      if (rental.status != RentalStatus.pending) {
        _errorMessage =
            'Penyewaan tidak dapat dibayar';
        return false;
      }

      if (rental.grandTotal <= 0) {
        _errorMessage = 'Nominal pembayaran tidak valid';
        return false;
      }

      // Periksa pembayaran sebelumnya.
      final existingPayments =
          await _paymentRepository.getPaymentsByRental(
        rentalId,
      );

      for (final existing in existingPayments) {
        if (existing.isPaid) {
          _payment = existing;
          _selectedPaymentMethod = existing.method;
          _errorMessage = 'Penyewaan sudah dibayar';
          return false;
        }
      }

      // Gunakan pembayaran pending yang sudah tersedia.
      for (final existing in existingPayments) {
        if (existing.status == PaymentStatus.pending ||
            existing.status == PaymentStatus.unpaid) {
          _payment = existing;
          _selectedPaymentMethod = existing.method;

          if (existing.method != paymentMethod) {
            _errorMessage =
                'Selesaikan pembayaran sebelumnya';
            return false;
          }

          return true;
        }
      }

      // Buat objek PaymentModel.
      final newPayment = PaymentModel(
        rentalId: rentalId,
        amount: rental.grandTotal,
        method: paymentMethod,
        status: PaymentStatus.pending,
        createdAt: DateTime.now(),
      );

      // Simpan pembayaran ke SQLite.
      final paymentId =
          await _paymentRepository.createPayment(
        newPayment,
      );

      // Simpan pembayaran ke state.
      _payment = newPayment.copyWith(id: paymentId);
      _selectedPaymentMethod = paymentMethod;

      return true;

    } on ArgumentError catch (e) {
      _errorMessage = e.message.toString();
      return false;

    } on StateError catch (e) {
      _errorMessage = e.message;
      return false;

    } catch (e) {
      _errorMessage = 'Gagal membuat pembayaran';
      return false;

    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // CONFIRM PAYMENT
  Future<bool> confirmPayment(
    int paymentId, {
    required int userId,
    String? transactionRef,
    String? proofImageUrl,
  }) async {
    if (_isLoading) return false;

    if (paymentId <= 0 || userId <= 0) {
      _setError('ID pembayaran atau pengguna tidak valid');
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    _payment = null;

    notifyListeners();

    try {
      final existingPayment =
          await _paymentRepository.getPaymentById(
        paymentId,
      );

      if (existingPayment == null) {
        _errorMessage = 'Pembayaran tidak ditemukan';
        return false;
      }

      final rental =
          await _rentalRepository.getRentalDetail(
        existingPayment.rentalId,
      );

      if (rental == null) {
        _errorMessage = 'Penyewaan tidak ditemukan';
        return false;
      }

      if (rental.userId != userId) {
        _errorMessage = 'Pembayaran bukan milik pengguna';
        return false;
      }

      _payment = existingPayment;
      _selectedPaymentMethod = existingPayment.method;

      if (existingPayment.isPaid) {
        _errorMessage = 'Pembayaran sudah dikonfirmasi';
        return false;
      }

      if (rental.status != RentalStatus.pending) {
        _errorMessage =
            'Status penyewaan tidak dapat dibayar';
        return false;
      }

      if (existingPayment.status != PaymentStatus.pending &&
          existingPayment.status != PaymentStatus.unpaid) {
        _errorMessage =
            'Status pembayaran tidak dapat dikonfirmasi';
        return false;
      }

      if (existingPayment.amount != rental.grandTotal) {
        _errorMessage =
            'Nominal pembayaran tidak sesuai tagihan';
        return false;
      }

      // Periksa kemungkinan pembayaran ganda.
      final payments =
          await _paymentRepository.getPaymentsByRental(
        existingPayment.rentalId,
      );

      if (payments.any((item) => item.isPaid)) {
        _errorMessage = 'Penyewaan sudah dibayar';
        return false;
      }

      // Buat referensi transaksi simulasi.
      final reference =
          transactionRef?.trim().isNotEmpty == true
              ? transactionRef!.trim()
              : 'PAY-${DateTime.now().millisecondsSinceEpoch}';

      // Konfirmasi pembayaran melalui Repository.
      final success =
          await _paymentRepository.confirmPayment(
        paymentId: paymentId,
        transactionRef: reference,
        proofImageUrl: proofImageUrl?.trim(),
      );

      if (!success) {
        _errorMessage = 'Konfirmasi pembayaran gagal';
        return false;
      }

      // Ambil kembali data pembayaran terbaru.
      try {
        _payment =
            await _paymentRepository.getPaymentById(
          paymentId,
        );

        if (_payment == null) {
          _errorMessage =
              'Pembayaran dikonfirmasi, muat ulang data';
        }
      } catch (e) {
        _payment = null;
        _errorMessage =
            'Pembayaran dikonfirmasi, tetapi gagal memuat ulang data';
      }

      return true;

    } catch (e) {
      _errorMessage =
          'Terjadi kesalahan saat konfirmasi pembayaran';
      return false;

    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // LOAD PAYMENT
  Future<void> loadPayment(
    int rentalId, {
    required int userId,
  }) async {
    if (_isLoading) return;

    if (rentalId <= 0 || userId <= 0) {
      _setError('ID penyewaan atau pengguna tidak valid');
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    _payment = null;
    _selectedPaymentMethod = PaymentMethod.transfer;

    notifyListeners();

    try {
      final rental =
          await _rentalRepository.getRentalDetail(
        rentalId,
      );

      if (rental == null) {
        _errorMessage = 'Penyewaan tidak ditemukan';
        return;
      }

      if (rental.userId != userId) {
        _errorMessage = 'Penyewaan bukan milik pengguna';
        return;
      }

      _payment =
          await _paymentRepository.getLatestPaymentByRental(
        rentalId,
      );

      if (_payment != null) {
        _selectedPaymentMethod = _payment!.method;
      }

    } catch (e) {
      _errorMessage = 'Gagal mengambil data pembayaran';

    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // RESET PAYMENT
  void resetPayment() {
    if (_isLoading) return;

    _payment = null;
    _selectedPaymentMethod = PaymentMethod.transfer;
    _errorMessage = null;

    notifyListeners();
  }

  // CLEAR ERROR
  void clearError() {
    _setError(null);
  }
}
