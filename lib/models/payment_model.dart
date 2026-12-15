import '../core/database/database_constants.dart';

/// Model pembayaran untuk transaksi penyewaan.
class PaymentModel {
  const PaymentModel({
    this.id,
    required this.rentalId,
    required this.amount,
    required this.method,
    this.status = PaymentStatus.pending,
    this.proofImageUrl,
    this.transactionRef,
    this.paidAt,
    required this.createdAt,
  });

  final int? id;
  final int rentalId;
  final int amount;
  final String method;
  final String status;
  final String? proofImageUrl;
  final String? transactionRef;
  final DateTime? paidAt;
  final DateTime createdAt;

  bool get isPaid => status == PaymentStatus.paid;

  factory PaymentModel.fromMap(Map<String, dynamic> map) {
    return PaymentModel(
      id: map[PaymentColumns.id] as int?,
      rentalId: (map[PaymentColumns.rentalId] as num).toInt(),
      amount: (map[PaymentColumns.amount] as num).toInt(),
      method: map[PaymentColumns.method] as String? ?? PaymentMethod.cash,
      status: map[PaymentColumns.status] as String? ?? PaymentStatus.pending,
      proofImageUrl: map[PaymentColumns.proofImageUrl] as String?,
      transactionRef: map[PaymentColumns.transactionRef] as String?,
      paidAt: map[PaymentColumns.paidAt] != null
          ? DateTime.tryParse(map[PaymentColumns.paidAt] as String)
          : null,
      createdAt:
          DateTime.tryParse(map[PaymentColumns.createdAt] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toMap({bool includeId = true}) {
    final map = <String, dynamic>{
      PaymentColumns.rentalId: rentalId,
      PaymentColumns.amount: amount,
      PaymentColumns.method: method,
      PaymentColumns.status: status,
      PaymentColumns.proofImageUrl: proofImageUrl,
      PaymentColumns.transactionRef: transactionRef,
      PaymentColumns.paidAt: paidAt?.toIso8601String(),
      PaymentColumns.createdAt: createdAt.toIso8601String(),
    };
    if (includeId && id != null) {
      map[PaymentColumns.id] = id;
    }
    return map;
  }

  PaymentModel copyWith({
    int? id,
    int? rentalId,
    int? amount,
    String? method,
    String? status,
    String? proofImageUrl,
    String? transactionRef,
    DateTime? paidAt,
    DateTime? createdAt,
  }) {
    return PaymentModel(
      id: id ?? this.id,
      rentalId: rentalId ?? this.rentalId,
      amount: amount ?? this.amount,
      method: method ?? this.method,
      status: status ?? this.status,
      proofImageUrl: proofImageUrl ?? this.proofImageUrl,
      transactionRef: transactionRef ?? this.transactionRef,
      paidAt: paidAt ?? this.paidAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
