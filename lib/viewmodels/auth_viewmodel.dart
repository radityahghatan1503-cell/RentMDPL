
import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';

class AuthViewModel extends ChangeNotifier {
  final AuthRepository _repository;

  AuthViewModel(this._repository);

  // STATE
  UserModel? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;

  // GETTERS
  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isLoggedIn => _currentUser != null;
  bool get isAdmin => _currentUser?.isAdmin ?? false;

  // STATE MANAGEMENT
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  bool _isValidEmail(String email) {
    return RegExp(
      r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
    ).hasMatch(email.trim());
  }

  // LOGIN
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    if (_isLoading) return false;

    _setError(null);

    if (email.trim().isEmpty || password.isEmpty) {
      _setError('Email dan password wajib diisi');
      return false;
    }

    if (!_isValidEmail(email)) {
      _setError('Format email tidak valid');
      return false;
    }

    _setLoading(true);

    try {
      final user = await _repository.login(
        email: email.trim().toLowerCase(),
        password: password,
      );

      if (user == null) {
        _setError('Email atau password salah');
        return false;
      }

      _currentUser = user.withoutPassword();
      return true;
    } catch (e) {
      _setError('Terjadi kesalahan saat login');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // REGISTER
  Future<bool> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    String? address,
    String? identityNumber,
  }) async {
    if (_isLoading) return false;

    _setError(null);

    if (fullName.trim().isEmpty ||
        email.trim().isEmpty ||
        phone.trim().isEmpty ||
        password.isEmpty) {
      _setError('Semua field wajib harus diisi');
      return false;
    }

    if (!_isValidEmail(email)) {
      _setError('Format email tidak valid');
      return false;
    }

    if (!RegExp(r'^\+?[0-9]{8,15}$')
        .hasMatch(phone.trim())) {
      _setError('Nomor telepon tidak valid');
      return false;
    }

    if (password.length < 6) {
      _setError('Password minimal 6 karakter');
      return false;
    }

    _setLoading(true);

    try {
      await _repository.register(
        fullName: fullName.trim(),
        email: email.trim().toLowerCase(),
        phone: phone.trim(),
        password: password,
        address: address?.trim(),
        identityNumber: identityNumber?.trim(),
      );

      return true;
    } on StateError catch (e) {
      _setError(e.message);
      return false;
    } on ArgumentError catch (e) {
      _setError(e.message.toString());
      return false;
    } catch (e) {
      _setError('Terjadi kesalahan saat registrasi');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // REFRESH CURRENT USER
  Future<void> refreshCurrentUser() async {
    final userId = _currentUser?.id;

    if (userId == null || _isLoading) return;

    _setError(null);
    _setLoading(true);

    try {
      final user = await _repository.getUserById(
        userId,
      );

      _currentUser = user?.withoutPassword();

      if (user == null) {
        _setError('Akun pengguna tidak ditemukan');
      }
    } catch (e) {
      _setError('Gagal memperbarui data pengguna');
    } finally {
      _setLoading(false);
    }
  }

  // LOGOUT
  Future<void> logout() async {
    if (_isLoading) return;

    _currentUser = null;
    _errorMessage = null;

    notifyListeners();
  }

  // CLEAR ERROR
  void clearError() {
    _setError(null);
  }
}
