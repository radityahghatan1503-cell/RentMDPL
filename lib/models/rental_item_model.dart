import '../core/database/database_constants.dart';

/// Model detail item barang pada transaksi penyewaan.
class RentalItemModel {
  const RentalItemModel({
    this.id,
    required this.rentalId,
    required this.productId,
    required this.quantity,
    required this.pricePerDay,
    required this.subtotal,
    this.productName,
    this.productImageUrl,
  });

  final int? id;
  final int rentalId;
  final int productId;
  final int quantity;
  final int pricePerDay;
  final int subtotal;

  /// Properti opsional hasil JOIN dengan tabel `products`.
  final String? productName;
  final String? productImageUrl;

  factory RentalItemModel.fromMap(Map<String, dynamic> map) {
    return RentalItemModel(
      id: map[RentalItemColumns.id] as int?,
      rentalId: (map[RentalItemColumns.rentalId] as num).toInt(),
      productId: (map[RentalItemColumns.productId] as num).toInt(),
      quantity: (map[RentalItemColumns.quantity] as num).toInt(),
      pricePerDay: (map[RentalItemColumns.pricePerDay] as num).toInt(),
      subtotal: (map[RentalItemColumns.subtotal] as num).toInt(),
      productName: map['product_name'] as String?,
      productImageUrl: map['product_image_url'] as String?,
    );
  }

  Map<String, dynamic> toMap({bool includeId = true}) {
    final map = <String, dynamic>{
      RentalItemColumns.rentalId: rentalId,
      RentalItemColumns.productId: productId,
      RentalItemColumns.quantity: quantity,
      RentalItemColumns.pricePerDay: pricePerDay,
      RentalItemColumns.subtotal: subtotal,
    };
    if (includeId && id != null) {
      map[RentalItemColumns.id] = id;
    }
    return map;
  }

  RentalItemModel copyWith({
    int? id,
    int? rentalId,
    int? productId,
    int? quantity,
    int? pricePerDay,
    int? subtotal,
    String? productName,
    String? productImageUrl,
  }) {
    return RentalItemModel(
      id: id ?? this.id,
      rentalId: rentalId ?? this.rentalId,
      productId: productId ?? this.productId,
      quantity: quantity ?? this.quantity,
      pricePerDay: pricePerDay ?? this.pricePerDay,
      subtotal: subtotal ?? this.subtotal,
      productName: productName ?? this.productName,
      productImageUrl: productImageUrl ?? this.productImageUrl,
    );
  }
}
