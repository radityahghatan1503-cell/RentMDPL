import 'dart:convert';
import 'dart:math';

import '../core/database/app_database.dart';
import '../core/database/database_constants.dart';
import '../models/user_model.dart';

/// Kontrak abstrak untuk autentikasi dan manajemen profil pengguna.
abstract class AuthRepository {
  Future<UserModel> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    String? address,
    String? identityNumber,
    String role = UserRoles.customer,
  });

  Future<UserModel?> login({
    required String email,
    required String password,
  });

  Future<UserModel?> getUserById(int id);

  Future<UserModel?> getUserByEmail(String email);

  Future<bool> updateProfile(UserModel user);

  Future<bool> changePassword({
    required int userId,
    required String oldPassword,
    required String newPassword,
  });
}

/// Implementasi [AuthRepository] berbasis SQLite (`sqflite`).
class SqfliteAuthRepository implements AuthRepository {
  SqfliteAuthRepository({LocalDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final LocalDatabase _database;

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

    final existing = await _database.query(
      TableNames.users,
      columns: [UserColumns.id],
      where: '${UserColumns.email} = ?',
      whereArgs: [normalizedEmail],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      throw StateError('Email sudah terdaftar.');
    }

    final now = DateTime.now();
    final newUser = UserModel(
      fullName: fullName.trim(),
      email: normalizedEmail,
      phone: phone.trim(),
      passwordHash: _hashPassword(password),
      role: role,
      address: address?.trim(),
      identityNumber: identityNumber?.trim(),
      createdAt: now,
    );

    final id = await _database.insert(
      TableNames.users,
      newUser.toMap(includeId: false),
    );

    return newUser.copyWith(id: id).withoutPassword();
  }

  @override
  Future<UserModel?> login({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();

    final rows = await _database.query(
      TableNames.users,
      where: '${UserColumns.email} = ?',
      whereArgs: [normalizedEmail],
      limit: 1,
    );

    if (rows.isEmpty) {
      return null;
    }

    final user = UserModel.fromMap(rows.first);
    final storedHash = user.passwordHash;
    if (storedHash == null || !_verifyPassword(password, storedHash)) {
      return null;
    }

    return user.withoutPassword();
  }

  @override
  Future<UserModel?> getUserById(int id) async {
    final rows = await _database.query(
      TableNames.users,
      where: '${UserColumns.id} = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return UserModel.fromMap(rows.first).withoutPassword();
  }

  @override
  Future<UserModel?> getUserByEmail(String email) async {
    final rows = await _database.query(
      TableNames.users,
      where: '${UserColumns.email} = ?',
      whereArgs: [email.trim().toLowerCase()],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return UserModel.fromMap(rows.first).withoutPassword();
  }

  @override
  Future<bool> updateProfile(UserModel user) async {
    if (user.id == null) {
      throw ArgumentError('ID pengguna wajib diisi untuk pembaruan profil.');
    }

    final updated = user.copyWith(updatedAt: DateTime.now());
    final count = await _database.update(
      TableNames.users,
      updated.toMap(includeId: false, includePassword: false),
      where: '${UserColumns.id} = ?',
      whereArgs: [user.id],
    );
    return count > 0;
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

    final rows = await _database.query(
      TableNames.users,
      columns: [UserColumns.passwordHash],
      where: '${UserColumns.id} = ?',
      whereArgs: [userId],
      limit: 1,
    );

    if (rows.isEmpty) {
      return false;
    }

    final storedHash = rows.first[UserColumns.passwordHash] as String?;
    if (storedHash == null || !_verifyPassword(oldPassword, storedHash)) {
      return false;
    }

    final count = await _database.update(
      TableNames.users,
      {
        UserColumns.passwordHash: _hashPassword(newPassword),
        UserColumns.updatedAt: DateTime.now().toIso8601String(),
      },
      where: '${UserColumns.id} = ?',
      whereArgs: [userId],
    );
    return count > 0;
  }

  String _hashPassword(String password) {
    final random = Random.secure();
    final saltBytes = List<int>.generate(16, (_) => random.nextInt(256));
    final salt = base64UrlEncode(saltBytes);
    final digest = _computeSaltedDigest(password, salt);
    return '$salt:$digest';
  }

  bool _verifyPassword(String password, String storedHash) {
    final parts = storedHash.split(':');
    if (parts.length != 2) {
      return false;
    }
    final expected = _computeSaltedDigest(password, parts[0]);
    return _constantTimeEquals(expected, parts[1]);
  }

  String _computeSaltedDigest(String password, String salt) {
    final input = utf8.encode('$salt::$password');
    var stateA = 0x9E3779B9;
    var stateB = 0x85EBCA6B;
    var stateC = 0xC2B2AE35;
    var stateD = 0x27D4EB2F;

    for (var round = 0; round < 64; round++) {
      for (var i = 0; i < input.length; i++) {
        final byte = input[i];
        stateA = ((stateA ^ byte) * 0x45D9F3B + round + i) & 0xFFFFFFFF;
        stateB = ((stateB + stateA) ^ (stateA >> 13)) & 0xFFFFFFFF;
        stateC = ((stateC ^ stateB) * 0x119DE1F3) & 0xFFFFFFFF;
        stateD = ((stateD + stateC) ^ (stateC >> 16)) & 0xFFFFFFFF;
      }
      final rotated = ((stateA << 7) | (stateA >> 25)) & 0xFFFFFFFF;
      stateA = stateD ^ rotated;
    }

    final bytes = <int>[
      ..._toBytes(stateA),
      ..._toBytes(stateB),
      ..._toBytes(stateC),
      ..._toBytes(stateD),
    ];
    return base64UrlEncode(bytes);
  }

  List<int> _toBytes(int value) {
    return [
      (value >> 24) & 0xFF,
      (value >> 16) & 0xFF,
      (value >> 8) & 0xFF,
      value & 0xFF,
    ];
  }

  bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) {
      return false;
    }
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}
