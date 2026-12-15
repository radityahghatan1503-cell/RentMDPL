import '../core/database/app_database.dart';
import '../core/database/database_constants.dart';
import '../models/product_model.dart';

/// Kontrak abstrak untuk operasi katalog produk perlengkapan pendakian.
abstract class ProductRepository {
  Future<List<ProductModel>> getAllProducts({bool onlyAvailable = false});

  Future<List<ProductModel>> getProductsByCategory(
    int categoryId, {
    bool onlyAvailable = false,
  });

  Future<List<ProductModel>> searchProducts(
    String query, {
    int? categoryId,
    bool onlyAvailable = false,
  });

  Future<ProductModel?> getProductById(int id);

  Future<int> createProduct(ProductModel product);

  Future<bool> updateProduct(ProductModel product);

  Future<bool> updateStock(int productId, int newStock);

  Future<bool> deleteProduct(int id);
}

/// Implementasi [ProductRepository] berbasis SQLite (`sqflite`).
class SqfliteProductRepository implements ProductRepository {
  SqfliteProductRepository({LocalDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final LocalDatabase _database;

  static const String _selectWithCategory = '''
    SELECT p.*, c.${CategoryColumns.name} AS category_name
    FROM ${TableNames.products} p
    LEFT JOIN ${TableNames.categories} c
      ON p.${ProductColumns.categoryId} = c.${CategoryColumns.id}
  ''';

  @override
  Future<List<ProductModel>> getAllProducts({bool onlyAvailable = false}) async {
    final whereClause = onlyAvailable
        ? 'WHERE p.${ProductColumns.isAvailable} = 1 AND p.${ProductColumns.stock} > 0'
        : '';

    final rows = await _database.rawQuery('''
      $_selectWithCategory
      $whereClause
      ORDER BY p.${ProductColumns.name} ASC
    ''');
    return rows.map(ProductModel.fromMap).toList();
  }

  @override
  Future<List<ProductModel>> getProductsByCategory(
    int categoryId, {
    bool onlyAvailable = false,
  }) async {
    final availabilityFilter = onlyAvailable
        ? 'AND p.${ProductColumns.isAvailable} = 1 AND p.${ProductColumns.stock} > 0'
        : '';

    final rows = await _database.rawQuery(
      '''
      $_selectWithCategory
      WHERE p.${ProductColumns.categoryId} = ? $availabilityFilter
      ORDER BY p.${ProductColumns.name} ASC
      ''',
      [categoryId],
    );
    return rows.map(ProductModel.fromMap).toList();
  }

  @override
  Future<List<ProductModel>> searchProducts(
    String query, {
    int? categoryId,
    bool onlyAvailable = false,
  }) async {
    final keyword = '%${query.trim()}%';
    final conditions = <String>[
      '(p.${ProductColumns.name} LIKE ? OR p.${ProductColumns.description} LIKE ?)',
    ];
    final args = <Object?>[keyword, keyword];

    if (categoryId != null) {
      conditions.add('p.${ProductColumns.categoryId} = ?');
      args.add(categoryId);
    }
    if (onlyAvailable) {
      conditions.add(
        'p.${ProductColumns.isAvailable} = 1 AND p.${ProductColumns.stock} > 0',
      );
    }

    final rows = await _database.rawQuery(
      '''
      $_selectWithCategory
      WHERE ${conditions.join(' AND ')}
      ORDER BY p.${ProductColumns.name} ASC
      ''',
      args,
    );
    return rows.map(ProductModel.fromMap).toList();
  }

  @override
  Future<ProductModel?> getProductById(int id) async {
    final rows = await _database.rawQuery(
      '''
      $_selectWithCategory
      WHERE p.${ProductColumns.id} = ?
      LIMIT 1
      ''',
      [id],
    );
    if (rows.isEmpty) {
      return null;
    }
    return ProductModel.fromMap(rows.first);
  }

  @override
  Future<int> createProduct(ProductModel product) async {
    if (product.name.trim().isEmpty || product.pricePerDay < 0) {
      throw ArgumentError('Nama produk wajib diisi dan harga tidak boleh negatif.');
    }

    return _database.insert(
      TableNames.products,
      product.toMap(includeId: false),
    );
  }

  @override
  Future<bool> updateProduct(ProductModel product) async {
    if (product.id == null) {
      throw ArgumentError('ID produk wajib diisi untuk pembaruan.');
    }

    final updated = product.copyWith(updatedAt: DateTime.now());
    final count = await _database.update(
      TableNames.products,
      updated.toMap(includeId: false),
      where: '${ProductColumns.id} = ?',
      whereArgs: [product.id],
    );
    return count > 0;
  }

  @override
  Future<bool> updateStock(int productId, int newStock) async {
    if (newStock < 0) {
      throw ArgumentError('Stok tidak boleh kurang dari 0.');
    }

    final count = await _database.update(
      TableNames.products,
      {
        ProductColumns.stock: newStock,
        ProductColumns.isAvailable: newStock > 0 ? 1 : 0,
        ProductColumns.updatedAt: DateTime.now().toIso8601String(),
      },
      where: '${ProductColumns.id} = ?',
      whereArgs: [productId],
    );
    return count > 0;
  }

  @override
  Future<bool> deleteProduct(int id) async {
    final count = await _database.delete(
      TableNames.products,
      where: '${ProductColumns.id} = ?',
      whereArgs: [id],
    );
    return count > 0;
  }
}
