
import 'package:flutter/foundation.dart';

class PaymentViewModel extends ChangeNotifier {
  bool _isLoading = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // TODO: Aktifkan setelah PaymentModel tersedia.
  // PaymentModel? _payment;
  // PaymentModel? get payment => _payment;

  String _selectedPaymentMethod = 'transfer_bank';

  String get selectedPaymentMethod =>
      _selectedPaymentMethod;

  final List<String> _paymentMethods = [
    'transfer_bank',
    'e_wallet',
    'cash',
  ];

  List<String> get paymentMethods =>
      List.unmodifiable(_paymentMethods);

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  void selectPaymentMethod(String method) {
    if (!_paymentMethods.contains(method)) {
      _setError('Metode pembayaran tidak valid');
      return;
    }

    _selectedPaymentMethod = method;
    _errorMessage = null;

    notifyListeners();
  }

  Future<bool> createPayment({
    required int rentalId,
    required String paymentMethod,
  }) async {
    _setError(null);

    if (rentalId <= 0) {
      _setError('ID penyewaan tidak valid');
      return false;
    }

    if (!_paymentMethods.contains(paymentMethod)) {
      _setError('Metode pembayaran tidak valid');
      return false;
    }

    _setLoading(true);

    try {
      // TODO: Integrasi PaymentRepository.
      // TODO: Ambil total biaya dari RentalRepository.
      // TODO: Membuat objek PaymentModel.
      // TODO: Simpan pembayaran ke SQLite.

      _setError('Repository belum tersedia');
      return false;
    } catch (e) {
      _setError('Gagal membuat pembayaran: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> confirmPayment(int paymentId) async {
    _setError(null);

    if (paymentId <= 0) {
      _setError('ID pembayaran tidak valid');
      return false;
    }

    _setLoading(true);

    try {
      // TODO: Simulasi konfirmasi pembayaran.
      // TODO: Update status payment.
      // TODO: Update status rental secara atomik.
      // TODO: Ambil kembali data pembayaran.

      _setError('Repository belum tersedia');
      return false;
    } catch (e) {
      _setError('Konfirmasi pembayaran gagal: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> loadPayment(int rentalId) async {
    _setError(null);

    if (rentalId <= 0) {
      _setError('ID penyewaan tidak valid');
      return;
    }

    _setLoading(true);

    try {
      // TODO:
      // repository.getPaymentByRentalId(rentalId);

      _setError('Repository belum tersedia');
    } catch (e) {
      _setError('Gagal mengambil pembayaran: $e');
    } finally {
      _setLoading(false);
    }
  }

  void resetPayment() {
    // TODO: _payment = null;

    _selectedPaymentMethod = 'transfer_bank';
    _errorMessage = null;

    notifyListeners();
  }

  void clearError() {
    _setError(null);
  }
}
