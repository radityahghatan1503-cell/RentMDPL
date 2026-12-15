import '../core/database/database_constants.dart';

/// Model perlengkapan pendakian yang disewakan di RentMDPL.
class ProductModel {
  const ProductModel({
    this.id,
    required this.categoryId,
    required this.name,
    this.description,
    required this.pricePerDay,
    required this.stock,
    this.imageUrl,
    this.condition = 'Baik',
    this.isAvailable = true,
    this.categoryName,
    required this.createdAt,
    this.updatedAt,
  });

  final int? id;
  final int categoryId;
  final String name;
  final String? description;
  final int pricePerDay;
  final int stock;
  final String? imageUrl;
  final String condition;
  final bool isAvailable;

  /// Nama kategori hasil JOIN dengan tabel `categories` (opsional, tidak disimpan di tabel `products`).
  final String? categoryName;
  final DateTime createdAt;
  final DateTime? updatedAt;

  factory ProductModel.fromMap(Map<String, dynamic> map) {
    final rawAvailable = map[ProductColumns.isAvailable];
    final available = rawAvailable is bool
        ? rawAvailable
        : (rawAvailable as num? ?? 1) == 1;

    return ProductModel(
      id: map[ProductColumns.id] as int?,
      categoryId: (map[ProductColumns.categoryId] as num).toInt(),
      name: map[ProductColumns.name] as String? ?? '',
      description: map[ProductColumns.description] as String?,
      pricePerDay: (map[ProductColumns.pricePerDay] as num).toInt(),
      stock: (map[ProductColumns.stock] as num? ?? 0).toInt(),
      imageUrl: map[ProductColumns.imageUrl] as String?,
      condition: map[ProductColumns.condition] as String? ?? 'Baik',
      isAvailable: available,
      categoryName: map['category_name'] as String?,
      createdAt:
          DateTime.tryParse(map[ProductColumns.createdAt] as String? ?? '') ??
          DateTime.now(),
      updatedAt: map[ProductColumns.updatedAt] != null
          ? DateTime.tryParse(map[ProductColumns.updatedAt] as String)
          : null,
    );
  }

  Map<String, dynamic> toMap({bool includeId = true}) {
    final map = <String, dynamic>{
      ProductColumns.categoryId: categoryId,
      ProductColumns.name: name,
      ProductColumns.description: description,
      ProductColumns.pricePerDay: pricePerDay,
      ProductColumns.stock: stock,
      ProductColumns.imageUrl: imageUrl,
      ProductColumns.condition: condition,
      ProductColumns.isAvailable: isAvailable ? 1 : 0,
      ProductColumns.createdAt: createdAt.toIso8601String(),
      ProductColumns.updatedAt: updatedAt?.toIso8601String(),
    };
    if (includeId && id != null) {
      map[ProductColumns.id] = id;
    }
    return map;
  }

  ProductModel copyWith({
    int? id,
    int? categoryId,
    String? name,
    String? description,
    int? pricePerDay,
    int? stock,
    String? imageUrl,
    String? condition,
    bool? isAvailable,
    String? categoryName,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ProductModel(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      name: name ?? this.name,
      description: description ?? this.description,
      pricePerDay: pricePerDay ?? this.pricePerDay,
      stock: stock ?? this.stock,
      imageUrl: imageUrl ?? this.imageUrl,
      condition: condition ?? this.condition,
      isAvailable: isAvailable ?? this.isAvailable,
      categoryName: categoryName ?? this.categoryName,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
