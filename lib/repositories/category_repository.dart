import '../core/database/app_database.dart';
import '../core/database/database_constants.dart';
import '../models/category_model.dart';

/// Kontrak abstrak untuk operasi CRUD kategori perlengkapan pendakian.
abstract class CategoryRepository {
  Future<List<CategoryModel>> getAllCategories();

  Future<CategoryModel?> getCategoryById(int id);

  Future<int> createCategory(CategoryModel category);

  Future<bool> updateCategory(CategoryModel category);

  Future<bool> deleteCategory(int id);
}

/// Implementasi [CategoryRepository] berbasis SQLite (`sqflite`).
class SqfliteCategoryRepository implements CategoryRepository {
  SqfliteCategoryRepository({LocalDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final LocalDatabase _database;

  @override
  Future<List<CategoryModel>> getAllCategories() async {
    final rows = await _database.query(
      TableNames.categories,
      orderBy: '${CategoryColumns.name} ASC',
    );
    return rows.map(CategoryModel.fromMap).toList();
  }

  @override
  Future<CategoryModel?> getCategoryById(int id) async {
    final rows = await _database.query(
      TableNames.categories,
      where: '${CategoryColumns.id} = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return CategoryModel.fromMap(rows.first);
  }

  @override
  Future<int> createCategory(CategoryModel category) async {
    if (category.name.trim().isEmpty) {
      throw ArgumentError('Nama kategori tidak boleh kosong.');
    }

    return _database.insert(
      TableNames.categories,
      category.toMap(includeId: false),
    );
  }

  @override
  Future<bool> updateCategory(CategoryModel category) async {
    if (category.id == null) {
      throw ArgumentError('ID kategori wajib diisi untuk pembaruan.');
    }
    if (category.name.trim().isEmpty) {
      throw ArgumentError('Nama kategori tidak boleh kosong.');
    }

    final count = await _database.update(
      TableNames.categories,
      category.toMap(includeId: false),
      where: '${CategoryColumns.id} = ?',
      whereArgs: [category.id],
    );
    return count > 0;
  }

  @override
  Future<bool> deleteCategory(int id) async {
    final count = await _database.delete(
      TableNames.categories,
      where: '${CategoryColumns.id} = ?',
      whereArgs: [id],
    );
    return count > 0;
  }
}
