
import 'package:flutter/foundation.dart';
import '../models/rental_model.dart';
import '../repositories/rental_repository.dart';
import '../core/database/database_constants.dart';

class RentalViewModel extends ChangeNotifier {
  final RentalRepository _repository;

  RentalViewModel(this._repository);

  // STATE
  List<RentalModel> _rentals = [];
  RentalModel? _selectedRental;

  int? _userId;
  bool _isLoading = false;
  String? _errorMessage;

  // GETTERS
  List<RentalModel> get rentals =>
      List.unmodifiable(_rentals);

  RentalModel? get selectedRental => _selectedRental;

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  bool get isEmpty => _rentals.isEmpty;

  int? get userId => _userId;

  // STATE MANAGEMENT
  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  DateTime _dateOnly(DateTime date) {
    return DateTime.utc(
      date.year,
      date.month,
      date.day,
    );
  }

  // CALCULATE RENTAL DAYS
  int calculateRentalDays(
    DateTime startDate,
    DateTime endDate,
  ) {
    final start = _dateOnly(startDate);
    final end = _dateOnly(endDate);

    if (end.isBefore(start)) return 0;

    final days = end.difference(start).inDays;

    return days < 1 ? 1 : days;
  }

  // VALIDATE RENTAL DATES
  bool validateRentalDates(
    DateTime startDate,
    DateTime endDate,
  ) {
    _setError(null);

    final today = _dateOnly(DateTime.now());
    final start = _dateOnly(startDate);
    final end = _dateOnly(endDate);

    if (start.isBefore(today)) {
      _setError(
        'Tanggal mulai tidak boleh di masa lalu',
      );
      return false;
    }

    if (end.isBefore(start)) {
      _setError(
        'Tanggal selesai tidak boleh sebelum tanggal mulai',
      );
      return false;
    }

    return true;
  }

  // CHECKOUT
  Future<int?> checkout({
    required int userId,
    required DateTime startDate,
    required DateTime endDate,
    String? notes,
  }) async {
    if (_isLoading) return null;

    _setError(null);

    if (userId <= 0) {
      _setError('ID pengguna tidak valid');
      return null;
    }

    if (!validateRentalDates(startDate, endDate)) {
      return null;
    }

    if (_userId != userId) {
      _rentals = [];
      _selectedRental = null;
    }

    _userId = userId;
    _isLoading = true;
    notifyListeners();

    try {
      final rental =
          await _repository.createRentalFromCart(
        userId: userId,
        startDate: _dateOnly(startDate),
        endDate: _dateOnly(endDate),
        notes: notes?.trim(),
      );

      _selectedRental = rental;

      if (rental.id == null) {
        _errorMessage = 'ID transaksi tidak tersedia';
        return null;
      }

      _rentals.removeWhere(
        (item) => item.id == rental.id,
      );

      _rentals.insert(0, rental);

      return rental.id;

    } on StateError catch (e) {
      _errorMessage = e.message;
      return null;

    } on ArgumentError catch (e) {
      _errorMessage = e.message.toString();
      return null;

    } catch (e) {
      _errorMessage = 'Gagal membuat penyewaan';
      return null;

    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // LOAD RENTAL HISTORY
  Future<void> loadRentalHistory(int userId) async {
    if (_isLoading) return;

    if (userId <= 0) {
      _setError('ID pengguna tidak valid');
      return;
    }

    if (_userId != userId) {
      _rentals = [];
      _selectedRental = null;
    }

    _userId = userId;
    _isLoading = true;
    _errorMessage = null;

    notifyListeners();

    try {
      _rentals =
          await _repository.getRentalsByUser(userId);

    } catch (e) {
      _errorMessage =
          'Gagal mengambil riwayat penyewaan';

    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // LOAD RENTAL DETAIL
  Future<void> loadRentalDetail(int rentalId) async {
    if (_isLoading) return;

    if (rentalId <= 0) {
      _setError('ID penyewaan tidak valid');
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    _selectedRental = null;

    notifyListeners();

    try {
      final rental =
          await _repository.getRentalDetail(rentalId);

      if (rental == null) {
        _errorMessage = 'Penyewaan tidak ditemukan';
        return;
      }

      if (rental.userId != _userId) {
        _errorMessage = 'Penyewaan bukan milik pengguna';
        return;
      }

      _selectedRental = rental;

    } catch (e) {
      _errorMessage =
          'Gagal mengambil detail penyewaan';

    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // CANCEL RENTAL
  Future<bool> cancelRental(int rentalId) async {
    return _changeRentalStatus(
      rentalId: rentalId,
      expectedStatus: RentalStatus.pending,
      newStatus: RentalStatus.cancelled,
    );
  }

  // ACTIVATE RENTAL
  // Hanya untuk fitur admin.
  Future<bool> activateRental({
    required int rentalId,
    required bool isAdmin,
  }) async {
    if (!isAdmin) {
      _setError('Akses admin diperlukan');
      return false;
    }

    return _changeRentalStatus(
      rentalId: rentalId,
      expectedStatus: RentalStatus.confirmed,
      newStatus: RentalStatus.active,
      adminAction: true,
    );
  }

  // COMPLETE RENTAL
  // Hanya untuk fitur admin.
  Future<bool> completeRental({
    required int rentalId,
    required bool isAdmin,
    int lateFee = 0,
  }) async {
    if (!isAdmin) {
      _setError('Akses admin diperlukan');
      return false;
    }

    if (lateFee < 0) {
      _setError('Denda tidak boleh negatif');
      return false;
    }

    return _changeRentalStatus(
      rentalId: rentalId,
      expectedStatus: RentalStatus.active,
      newStatus: RentalStatus.returned,
      lateFee: lateFee,
      adminAction: true,
    );
  }

  // CHANGE RENTAL STATUS
  Future<bool> _changeRentalStatus({
    required int rentalId,
    required String expectedStatus,
    required String newStatus,
    int? lateFee,
    bool adminAction = false,
  }) async {
    if (_isLoading) return false;

    if (rentalId <= 0) {
      _setError('ID penyewaan tidak valid');
      return false;
    }

    _isLoading = true;
    _errorMessage = null;

    notifyListeners();

    try {
      final rental =
          await _repository.getRentalDetail(rentalId);

      if (rental == null) {
        _errorMessage = 'Penyewaan tidak ditemukan';
        return false;
      }

      if (!adminAction && rental.userId != _userId) {
        _errorMessage = 'Penyewaan bukan milik pengguna';
        return false;
      }

      if (rental.status != expectedStatus) {
        _errorMessage =
            'Status penyewaan tidak dapat diubah';
        return false;
      }

      final success =
          await _repository.updateRentalStatus(
        rentalId: rentalId,
        status: newStatus,
        lateFee: lateFee,
      );

      if (!success) {
        _errorMessage =
            'Gagal memperbarui status penyewaan';
        return false;
      }

      try {
        final updated =
            await _repository.getRentalDetail(rentalId);

        if (updated != null) {
          _selectedRental = updated;

          final index = _rentals.indexWhere(
            (item) => item.id == rentalId,
          );

          if (index != -1) {
            _rentals[index] = updated;
          }
        } else {
          _selectedRental = null;
          _rentals.removeWhere(
            (item) => item.id == rentalId,
          );
          _errorMessage =
              'Status tersimpan, detail perlu dimuat ulang';
        }
      } catch (e) {
        _selectedRental = null;
        _rentals.removeWhere(
          (item) => item.id == rentalId,
        );
        _errorMessage =
            'Status tersimpan, tetapi gagal memuat ulang data';
      }

      return true;

    } catch (e) {
      _errorMessage =
          'Terjadi kesalahan saat memperbarui status';
      return false;

    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // REFRESH RENTAL HISTORY
  Future<void> refreshRentalHistory() async {
    final id = _userId;

    if (id != null) {
      await loadRentalHistory(id);
    }
  }

  // CLEAR SELECTED RENTAL
  void clearSelectedRental() {
    if (_isLoading) return;

    _selectedRental = null;
    notifyListeners();
  }

  // RESET RENTAL STATE
  void resetRentalState() {
    if (_isLoading) return;

    _rentals = [];
    _selectedRental = null;
    _userId = null;
    _errorMessage = null;

    notifyListeners();
  }

  // CLEAR ERROR
  void clearError() {
    _setError(null);
  }
}
