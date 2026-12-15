
import 'package:flutter/foundation.dart';

class AuthViewModel extends ChangeNotifier {
  bool _isLoading = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _setError(null);

    if (email.trim().isEmpty || password.isEmpty) {
      _setError('Email dan password wajib diisi');
      return false;
    }

    if (!email.contains('@')) {
      _setError('Format email tidak valid');
      return false;
    }

    _setLoading(true);

    try {
      // TODO: Integrasi AuthRepository dari Yardan.

      _setError('Repository belum tersedia');
      return false;
    } catch (e) {
      _setError('Login gagal: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _setError(null);

    if (name.trim().isEmpty ||
        email.trim().isEmpty ||
        password.isEmpty) {
      _setError('Semua field wajib diisi');
      return false;
    }

    if (!email.contains('@')) {
      _setError('Format email tidak valid');
      return false;
    }

    if (password.length < 8) {
      _setError('Password minimal 8 karakter');
      return false;
    }

    _setLoading(true);

    try {
      // TODO: Integrasi AuthRepository dari Yardan.

      _setError('Repository belum tersedia');
      return false;
    } catch (e) {
      _setError('Registrasi gagal: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> logout() async {
    // TODO: Menghapus sesi pengguna.
    _setError(null);
  }

  Future<void> restoreSession() async {
    // TODO: Memulihkan sesi pengguna jika tersedia.
  }

  void clearError() {
    _setError(null);
  }
}
