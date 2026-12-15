
import 'package:flutter/foundation.dart';

class RentalViewModel extends ChangeNotifier {
  bool _isLoading = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // TODO: Aktifkan setelah RentalModel tersedia.
  // List<RentalModel> _rentals = [];
  // RentalModel? _selectedRental;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  int calculateRentalDays(
    DateTime startDate,
    DateTime endDate,
  ) {
    final start = DateTime.utc(
      startDate.year,
      startDate.month,
      startDate.day,
    );

    final end = DateTime.utc(
      endDate.year,
      endDate.month,
      endDate.day,
    );

    return end.difference(start).inDays;
  }

  bool validateRentalDates(
    DateTime startDate,
    DateTime endDate,
  ) {
    _setError(null);

    final now = DateTime.now();

    final today = DateTime(
      now.year,
      now.month,
      now.day,
    );

    final start = DateTime(
      startDate.year,
      startDate.month,
      startDate.day,
    );

    if (start.isBefore(today)) {
      _setError('Tanggal mulai tidak boleh di masa lalu');
      return false;
    }

    if (calculateRentalDays(startDate, endDate) <= 0) {
      _setError(
        'Tanggal selesai harus setelah tanggal mulai',
      );
      return false;
    }

    return true;
  }

  Future<int?> checkout({
    required int userId,
    required DateTime startDate,
    required DateTime endDate,

    // TODO: Ubah menjadi List<CartItemModel>.
    required List<Object> items,
  }) async {
    _setError(null);

    if (userId <= 0) {
      _setError('Pengguna tidak valid');
      return null;
    }

    if (items.isEmpty) {
      _setError('Keranjang masih kosong');
      return null;
    }

    if (!validateRentalDates(startDate, endDate)) {
      return null;
    }

    _setLoading(true);

    try {
      // TODO: Integrasi RentalRepository.
      // TODO: Periksa ketersediaan stok.
      // TODO: Simpan transaksi penyewaan.
      // TODO: Return ID rental.

      _setError('Repository belum tersedia');
      return null;
    } catch (e) {
      _setError('Checkout gagal: $e');
      return null;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> loadRentalHistory(int userId) async {
    _setError(null);

    if (userId <= 0) {
      _setError('Pengguna tidak valid');
      return;
    }

    _setLoading(true);

    try {
      // TODO: repository.getRentalsByUser(userId).

      _setError('Repository belum tersedia');
    } catch (e) {
      _setError('Gagal mengambil riwayat: $e');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> loadRentalDetail(int rentalId) async {
    _setError(null);

    if (rentalId <= 0) {
      _setError('ID penyewaan tidak valid');
      return;
    }

    _setLoading(true);

    try {
      // TODO: repository.getRentalById(rentalId).

      _setError('Repository belum tersedia');
    } catch (e) {
      _setError('Gagal mengambil detail: $e');
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> cancelRental(int rentalId) async {
    _setError(null);

    if (rentalId <= 0) {
      _setError('ID penyewaan tidak valid');
      return false;
    }

    _setLoading(true);

    try {
      // TODO: repository.cancelRental(rentalId).

      _setError('Repository belum tersedia');
      return false;
    } catch (e) {
      _setError('Gagal membatalkan penyewaan: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> completeRental({
    required int rentalId,
    String? returnCondition,
  }) async {
    _setError(null);

    if (rentalId <= 0) {
      _setError('ID penyewaan tidak valid');
      return false;
    }

    _setLoading(true);

    try {
      // TODO: repository.completeRental().

      _setError('Repository belum tersedia');
      return false;
    } catch (e) {
      _setError('Gagal menyelesaikan penyewaan: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  void clearError() {
    _setError(null);
  }
}
