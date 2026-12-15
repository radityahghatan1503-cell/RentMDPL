import '../core/database/database_constants.dart';
import '../models/user_model.dart';
import 'auth_repository.dart';

/// Implementasi palsu (in-memory) dari [AuthRepository] untuk pengembangan paralel & unit test ViewModel.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({bool useDefaultSeed = true}) {
    if (useDefaultSeed) {
      final now = DateTime.now();
      _users.add(
        UserModel(
          id: _nextId++,
          fullName: 'Pendaki Demo',
          email: 'pendaki@rentmdpl.id',
          phone: '081234567890',
          role: UserRoles.customer,
          address: 'Banyuwangi, Jawa Timur',
          createdAt: now,
        ),
      );
      _passwords['pendaki@rentmdpl.id'] = 'password123';
    }
  }

  final List<UserModel> _users = [];
  final Map<String, String> _passwords = {};
  int _nextId = 1;

  @override
  Future<UserModel> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    String? address,
    String? identityNumber,
    String role = UserRoles.customer,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty || password.length < 6) {
      throw ArgumentError(
        'Email tidak boleh kosong dan kata sandi minimal 6 karakter.',
      );
    }
    if (_users.any((u) => u.email == normalizedEmail)) {
      throw StateError('Email sudah terdaftar.');
    }

    final user = UserModel(
      id: _nextId++,
      fullName: fullName.trim(),
      email: normalizedEmail,
      phone: phone.trim(),
      role: role,
      address: address?.trim(),
      identityNumber: identityNumber?.trim(),
      createdAt: DateTime.now(),
    );
    _users.add(user);
    _passwords[normalizedEmail] = password;
    return user.withoutPassword();
  }

  @override
  Future<UserModel?> login({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (_passwords[normalizedEmail] != password) {
      return null;
    }
    final index = _users.indexWhere((u) => u.email == normalizedEmail);
    if (index == -1) {
      return null;
    }
    return _users[index].withoutPassword();
  }

  @override
  Future<UserModel?> getUserById(int id) async {
    final index = _users.indexWhere((u) => u.id == id);
    if (index == -1) {
      return null;
    }
    return _users[index].withoutPassword();
  }

  @override
  Future<UserModel?> getUserByEmail(String email) async {
    final normalizedEmail = email.trim().toLowerCase();
    final index = _users.indexWhere((u) => u.email == normalizedEmail);
    if (index == -1) {
      return null;
    }
    return _users[index].withoutPassword();
  }

  @override
  Future<bool> updateProfile(UserModel user) async {
    if (user.id == null) {
      throw ArgumentError('ID pengguna wajib diisi untuk pembaruan profil.');
    }
    final index = _users.indexWhere((u) => u.id == user.id);
    if (index == -1) {
      return false;
    }
    _users[index] = user.copyWith(updatedAt: DateTime.now()).withoutPassword();
    return true;
  }

  @override
  Future<bool> changePassword({
    required int userId,
    required String oldPassword,
    required String newPassword,
  }) async {
    if (newPassword.length < 6) {
      throw ArgumentError('Kata sandi baru minimal 6 karakter.');
    }
    final index = _users.indexWhere((u) => u.id == userId);
    if (index == -1) {
      return false;
    }
    final email = _users[index].email;
    if (_passwords[email] != oldPassword) {
      return false;
    }
    _passwords[email] = newPassword;
    _users[index] = _users[index].copyWith(updatedAt: DateTime.now());
    return true;
  }
}
