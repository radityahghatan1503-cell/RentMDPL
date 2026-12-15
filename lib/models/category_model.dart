import '../core/database/database_constants.dart';

/// Model kategori perlengkapan pendakian pada RentMDPL.
class CategoryModel {
  const CategoryModel({
    this.id,
    required this.name,
    this.description,
    this.iconName,
    required this.createdAt,
  });

  final int? id;
  final String name;
  final String? description;
  final String? iconName;
  final DateTime createdAt;

  factory CategoryModel.fromMap(Map<String, dynamic> map) {
    return CategoryModel(
      id: map[CategoryColumns.id] as int?,
      name: map[CategoryColumns.name] as String? ?? '',
      description: map[CategoryColumns.description] as String?,
      iconName: map[CategoryColumns.iconName] as String?,
      createdAt:
          DateTime.tryParse(map[CategoryColumns.createdAt] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toMap({bool includeId = true}) {
    final map = <String, dynamic>{
      CategoryColumns.name: name,
      CategoryColumns.description: description,
      CategoryColumns.iconName: iconName,
      CategoryColumns.createdAt: createdAt.toIso8601String(),
    };
    if (includeId && id != null) {
      map[CategoryColumns.id] = id;
    }
    return map;
  }

  CategoryModel copyWith({
    int? id,
    String? name,
    String? description,
    String? iconName,
    DateTime? createdAt,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      iconName: iconName ?? this.iconName,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
