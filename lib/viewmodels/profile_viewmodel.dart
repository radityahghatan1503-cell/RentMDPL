
import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';

class ProfileViewModel extends ChangeNotifier {
  final AuthRepository _repository;

  ProfileViewModel(this._repository);

  // STATE
  UserModel? _user;
  int? _userId;

  bool _isLoading = false;
  String? _errorMessage;

  // GETTERS
  UserModel? get user => _user;

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  bool get hasProfile => _user != null;

  // STATE MANAGEMENT
  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  // LOAD PROFILE
  Future<void> loadProfile(int userId) async {
    if (_isLoading) return;

    if (userId <= 0) {
      _setError('ID pengguna tidak valid');
      return;
    }

    if (_userId != userId) {
      _user = null;
    }

    _userId = userId;
    _isLoading = true;
    _errorMessage = null;

    notifyListeners();

    try {
      final result =
          await _repository.getUserById(userId);

      _user = result?.withoutPassword();

      if (result == null) {
        _errorMessage = 'Profil tidak ditemukan';
      }

    } catch (e) {
      _errorMessage = 'Gagal mengambil profil';

    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // VALIDATE PROFILE
  bool validateProfile({
    required String fullName,
    required String email,
    required String phone,
    String? address,
  }) {
    _setError(null);

    if (fullName.trim().isEmpty) {
      _setError('Nama wajib diisi');
      return false;
    }

    final emailPattern = RegExp(
      r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
    );

    if (!emailPattern.hasMatch(email.trim())) {
      _setError('Format email tidak valid');
      return false;
    }

    if (!RegExp(r'^\+?[0-9]{8,15}$')
        .hasMatch(phone.trim())) {
      _setError('Nomor telepon tidak valid');
      return false;
    }

    return true;
  }

  // UPDATE PROFILE
  Future<bool> updateProfile(UserModel user) async {
    if (_isLoading) return false;

    final currentUser = _user;

    if (currentUser == null ||
        user.id == null ||
        user.id != _userId ||
        user.id != currentUser.id) {
      _setError('Pengguna tidak valid');
      return false;
    }

    if (!validateProfile(
      fullName: user.fullName,
      email: user.email,
      phone: user.phone,
      address: user.address,
    )) {
      return false;
    }

    _isLoading = true;
    _errorMessage = null;

    notifyListeners();

    try {
      final normalizedEmail =
          user.email.trim().toLowerCase();

      // Email tidak diubah untuk versi awal.
      if (normalizedEmail != currentUser.email) {
        _errorMessage =
            'Perubahan email belum didukung';
        return false;
      }

      // Pertahankan ID, role, dan tanggal pembuatan
      // akun dari data pengguna asli.
      final updatedUser = UserModel(
        id: currentUser.id,
        fullName: user.fullName.trim(),
        email: currentUser.email,
        phone: user.phone.trim(),
        role: currentUser.role,
        address: user.address?.trim(),
        identityNumber: user.identityNumber?.trim(),
        createdAt: currentUser.createdAt,
        updatedAt: DateTime.now(),
      );

      final success =
          await _repository.updateProfile(updatedUser);

      if (!success) {
        _errorMessage = 'Gagal memperbarui profil';
        return false;
      }

      // Simpan hasil update sebagai state sementara.
      _user = updatedUser.withoutPassword();

      // Ambil kembali data terbaru dari database.
      try {
        final refreshedUser =
            await _repository.getUserById(user.id!);

        if (refreshedUser != null) {
          _user = refreshedUser.withoutPassword();
        } else {
          _errorMessage =
              'Profil tersimpan, tetapi perlu dimuat ulang';
        }

      } catch (e) {
        _errorMessage =
            'Profil tersimpan, tetapi gagal dimuat ulang';
      }

      return true;

    } on ArgumentError catch (e) {
      _errorMessage = e.message.toString();
      return false;

    } on StateError catch (e) {
      _errorMessage = e.message;
      return false;

    } catch (e) {
      _errorMessage =
          'Terjadi kesalahan saat memperbarui profil';
      return false;

    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // CHANGE PASSWORD
  Future<bool> changePassword({
    required String oldPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    if (_isLoading) return false;

    final userId = _user?.id;

    if (userId == null || userId != _userId) {
      _setError('Pengguna belum tersedia');
      return false;
    }

    if (oldPassword.isEmpty ||
        newPassword.isEmpty ||
        confirmPassword.isEmpty) {
      _setError('Semua field password wajib diisi');
      return false;
    }

    if (newPassword.length < 6) {
      _setError('Password baru minimal 6 karakter');
      return false;
    }

    if (newPassword != confirmPassword) {
      _setError('Konfirmasi password tidak sesuai');
      return false;
    }

    if (oldPassword == newPassword) {
      _setError(
        'Password baru harus berbeda dari password lama',
      );
      return false;
    }

    _isLoading = true;
    _errorMessage = null;

    notifyListeners();

    try {
      final success =
          await _repository.changePassword(
        userId: userId,
        oldPassword: oldPassword,
        newPassword: newPassword,
      );

      if (!success) {
        _errorMessage =
            'Password lama salah atau perubahan gagal';
        return false;
      }

      // Refresh data profil setelah perubahan password.
      try {
        final refreshedUser =
            await _repository.getUserById(userId);

        if (refreshedUser != null) {
          _user = refreshedUser.withoutPassword();
        } else {
          _errorMessage =
              'Password berubah, profil perlu dimuat ulang';
        }

      } catch (e) {
        _errorMessage =
            'Password berubah, tetapi profil gagal dimuat ulang';
      }

      return true;

    } on ArgumentError catch (e) {
      _errorMessage = e.message.toString();
      return false;

    } catch (e) {
      _errorMessage =
          'Terjadi kesalahan saat mengubah password';
      return false;

    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // REFRESH PROFILE
  Future<void> refreshProfile(int userId) async {
    await loadProfile(userId);
  }

  // CLEAR PROFILE
  void clearProfile() {
    if (_isLoading) return;

    _user = null;
    _userId = null;
    _errorMessage = null;

    notifyListeners();
  }

  // CLEAR ERROR
  void clearError() {
    _setError(null);
  }
}
