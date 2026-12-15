import '../core/database/database_constants.dart';
import 'rental_item_model.dart';

/// Model transaksi penyewaan perlengkapan pendakian.
class RentalModel {
  const RentalModel({
    this.id,
    required this.userId,
    required this.rentalCode,
    required this.startDate,
    required this.endDate,
    this.returnedAt,
    required this.totalPrice,
    this.lateFee = 0,
    this.status = RentalStatus.pending,
    this.notes,
    required this.createdAt,
    this.updatedAt,
    this.items = const [],
  });

  final int? id;
  final int userId;
  final String rentalCode;
  final DateTime startDate;
  final DateTime endDate;
  final DateTime? returnedAt;
  final int totalPrice;
  final int lateFee;
  final String status;
  final String? notes;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final List<RentalItemModel> items;

  /// Durasi sewa minimal 1 hari berdasarkan selisih tanggal mulai dan selesai.
  int get durationDays {
    final diff = endDate.difference(startDate).inDays;
    return diff < 1 ? 1 : diff;
  }

  int get grandTotal => totalPrice + lateFee;

  factory RentalModel.fromMap(
    Map<String, dynamic> map, {
    List<RentalItemModel> items = const [],
  }) {
    return RentalModel(
      id: map[RentalColumns.id] as int?,
      userId: (map[RentalColumns.userId] as num).toInt(),
      rentalCode: map[RentalColumns.rentalCode] as String? ?? '',
      startDate: DateTime.parse(map[RentalColumns.startDate] as String),
      endDate: DateTime.parse(map[RentalColumns.endDate] as String),
      returnedAt: map[RentalColumns.returnedAt] != null
          ? DateTime.tryParse(map[RentalColumns.returnedAt] as String)
          : null,
      totalPrice: (map[RentalColumns.totalPrice] as num).toInt(),
      lateFee: (map[RentalColumns.lateFee] as num? ?? 0).toInt(),
      status: map[RentalColumns.status] as String? ?? RentalStatus.pending,
      notes: map[RentalColumns.notes] as String?,
      createdAt:
          DateTime.tryParse(map[RentalColumns.createdAt] as String? ?? '') ??
          DateTime.now(),
      updatedAt: map[RentalColumns.updatedAt] != null
          ? DateTime.tryParse(map[RentalColumns.updatedAt] as String)
          : null,
      items: items,
    );
  }

  Map<String, dynamic> toMap({bool includeId = true}) {
    final map = <String, dynamic>{
      RentalColumns.userId: userId,
      RentalColumns.rentalCode: rentalCode,
      RentalColumns.startDate: startDate.toIso8601String(),
      RentalColumns.endDate: endDate.toIso8601String(),
      RentalColumns.returnedAt: returnedAt?.toIso8601String(),
      RentalColumns.totalPrice: totalPrice,
      RentalColumns.lateFee: lateFee,
      RentalColumns.status: status,
      RentalColumns.notes: notes,
      RentalColumns.createdAt: createdAt.toIso8601String(),
      RentalColumns.updatedAt: updatedAt?.toIso8601String(),
    };
    if (includeId && id != null) {
      map[RentalColumns.id] = id;
    }
    return map;
  }

  RentalModel copyWith({
    int? id,
    int? userId,
    String? rentalCode,
    DateTime? startDate,
    DateTime? endDate,
    DateTime? returnedAt,
    int? totalPrice,
    int? lateFee,
    String? status,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<RentalItemModel>? items,
  }) {
    return RentalModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      rentalCode: rentalCode ?? this.rentalCode,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      returnedAt: returnedAt ?? this.returnedAt,
      totalPrice: totalPrice ?? this.totalPrice,
      lateFee: lateFee ?? this.lateFee,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      items: items ?? this.items,
    );
  }
}
