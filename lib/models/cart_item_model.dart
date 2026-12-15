import '../core/database/database_constants.dart';

/// Model item keranjang penyewaan sebelum proses checkout.
class CartItemModel {
  const CartItemModel({
    this.id,
    required this.userId,
    required this.productId,
    this.quantity = 1,
    this.durationDays = 1,
    required this.createdAt,
    this.productName,
    this.pricePerDay,
    this.productImageUrl,
    this.availableStock,
  });

  final int? id;
  final int userId;
  final int productId;
  final int quantity;
  final int durationDays;
  final DateTime createdAt;

  /// Properti opsional hasil JOIN dengan tabel `products` untuk tampilan keranjang.
  final String? productName;
  final int? pricePerDay;
  final String? productImageUrl;
  final int? availableStock;

  int get subtotal => (pricePerDay ?? 0) * quantity * durationDays;

  factory CartItemModel.fromMap(Map<String, dynamic> map) {
    return CartItemModel(
      id: map[CartItemColumns.id] as int?,
      userId: (map[CartItemColumns.userId] as num).toInt(),
      productId: (map[CartItemColumns.productId] as num).toInt(),
      quantity: (map[CartItemColumns.quantity] as num? ?? 1).toInt(),
      durationDays: (map[CartItemColumns.durationDays] as num? ?? 1).toInt(),
      createdAt:
          DateTime.tryParse(map[CartItemColumns.createdAt] as String? ?? '') ??
          DateTime.now(),
      productName: map['product_name'] as String?,
      pricePerDay: (map['price_per_day'] as num?)?.toInt(),
      productImageUrl: map['product_image_url'] as String?,
      availableStock: (map['available_stock'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toMap({bool includeId = true}) {
    final map = <String, dynamic>{
      CartItemColumns.userId: userId,
      CartItemColumns.productId: productId,
      CartItemColumns.quantity: quantity,
      CartItemColumns.durationDays: durationDays,
      CartItemColumns.createdAt: createdAt.toIso8601String(),
    };
    if (includeId && id != null) {
      map[CartItemColumns.id] = id;
    }
    return map;
  }

  CartItemModel copyWith({
    int? id,
    int? userId,
    int? productId,
    int? quantity,
    int? durationDays,
    DateTime? createdAt,
    String? productName,
    int? pricePerDay,
    String? productImageUrl,
    int? availableStock,
  }) {
    return CartItemModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      productId: productId ?? this.productId,
      quantity: quantity ?? this.quantity,
      durationDays: durationDays ?? this.durationDays,
      createdAt: createdAt ?? this.createdAt,
      productName: productName ?? this.productName,
      pricePerDay: pricePerDay ?? this.pricePerDay,
      productImageUrl: productImageUrl ?? this.productImageUrl,
      availableStock: availableStock ?? this.availableStock,
    );
  }
}
