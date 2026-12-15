import '../core/database/database_constants.dart';

/// Model data pengguna (pelanggan atau admin) RentMDPL.
class UserModel {
  const UserModel({
    this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    this.passwordHash,
    this.role = UserRoles.customer,
    this.address,
    this.identityNumber,
    required this.createdAt,
    this.updatedAt,
  });

  final int? id;
  final String fullName;
  final String email;
  final String phone;
  final String? passwordHash;
  final String role;
  final String? address;
  final String? identityNumber;
  final DateTime createdAt;
  final DateTime? updatedAt;

  bool get isAdmin => role == UserRoles.admin;

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map[UserColumns.id] as int?,
      fullName: map[UserColumns.fullName] as String? ?? '',
      email: map[UserColumns.email] as String? ?? '',
      phone: map[UserColumns.phone] as String? ?? '',
      passwordHash: map[UserColumns.passwordHash] as String?,
      role: map[UserColumns.role] as String? ?? UserRoles.customer,
      address: map[UserColumns.address] as String?,
      identityNumber: map[UserColumns.identityNumber] as String?,
      createdAt:
          DateTime.tryParse(map[UserColumns.createdAt] as String? ?? '') ??
          DateTime.now(),
      updatedAt: map[UserColumns.updatedAt] != null
          ? DateTime.tryParse(map[UserColumns.updatedAt] as String)
          : null,
    );
  }

  Map<String, dynamic> toMap({
    bool includeId = true,
    bool includePassword = true,
  }) {
    final map = <String, dynamic>{
      UserColumns.fullName: fullName,
      UserColumns.email: email,
      UserColumns.phone: phone,
      UserColumns.role: role,
      UserColumns.address: address,
      UserColumns.identityNumber: identityNumber,
      UserColumns.createdAt: createdAt.toIso8601String(),
      UserColumns.updatedAt: updatedAt?.toIso8601String(),
    };
    if (includeId && id != null) {
      map[UserColumns.id] = id;
    }
    if (includePassword && passwordHash != null) {
      map[UserColumns.passwordHash] = passwordHash;
    }
    return map;
  }

  /// Mengembalikan salinan [UserModel] tanpa menyimpan hash kata sandi di memori UI.
  UserModel withoutPassword() {
    return UserModel(
      id: id,
      fullName: fullName,
      email: email,
      phone: phone,
      passwordHash: null,
      role: role,
      address: address,
      identityNumber: identityNumber,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  UserModel copyWith({
    int? id,
    String? fullName,
    String? email,
    String? phone,
    String? passwordHash,
    String? role,
    String? address,
    String? identityNumber,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      passwordHash: passwordHash ?? this.passwordHash,
      role: role ?? this.role,
      address: address ?? this.address,
      identityNumber: identityNumber ?? this.identityNumber,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
