
import 'package:flutter/foundation.dart';

class ProfileViewModel extends ChangeNotifier {
  bool _isLoading = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // TODO: Aktifkan setelah UserModel tersedia.
  // UserModel? _user;
  // UserModel? get user => _user;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  Future<void> loadProfile(int userId) async {
    _setError(null);

    if (userId <= 0) {
      _setError('ID pengguna tidak valid');
      return;
    }

    _setLoading(true);

    try {
      // TODO: Integrasi AuthRepository.
      // _user = await repository.getUserById(userId);

      _setError('Repository belum tersedia');
    } catch (e) {
      _setError('Gagal mengambil profil: $e');
    } finally {
      _setLoading(false);
    }
  }

  bool validateProfile({
    required String name,
    required String email,
    required String phone,
    required String address,
  }) {
    _setError(null);

    if (name.trim().isEmpty) {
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

    if (phone.trim().isNotEmpty &&
        !RegExp(r'^\+?[0-9]{8,15}$')
            .hasMatch(phone.trim())) {
      _setError('Nomor telepon tidak valid');
      return false;
    }

    return true;
  }

  // TODO: Ubah parameter Object menjadi UserModel.
  Future<bool> updateProfile(Object user) async {
    _setError(null);
    _setLoading(true);

    try {
      // TODO: Validasi atribut UserModel.
      // TODO: repository.updateUser(user);
      // TODO: Perbarui data profil.
      // TODO: Sinkronkan currentUser pada AuthViewModel.

      _setError('Repository belum tersedia');
      return false;
    } catch (e) {
      _setError('Gagal memperbarui profil: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> refreshProfile(int userId) async {
    await loadProfile(userId);
  }

  void clearProfile() {
    // TODO: _user = null;

    _errorMessage = null;

    notifyListeners();
  }

  void clearError() {
    _setError(null);
  }
}
