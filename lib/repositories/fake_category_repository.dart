import '../models/category_model.dart';
import 'category_repository.dart';

/// Implementasi palsu (in-memory) dari [CategoryRepository] untuk pengembangan paralel & unit test.
class FakeCategoryRepository implements CategoryRepository {
  FakeCategoryRepository({
    List<CategoryModel>? seedCategories,
    bool useDefaultSeed = true,
  }) {
    if (seedCategories != null) {
      for (final category in seedCategories) {
        final assignedId = category.id ?? _nextId++;
        if (assignedId >= _nextId) {
          _nextId = assignedId + 1;
        }
        _categories.add(category.copyWith(id: assignedId));
      }
    } else if (useDefaultSeed) {
      final now = DateTime.now();
      for (final name in const [
        'Tenda & Shelter',
        'Tas & Carrier',
        'Tidur & Kehangatan',
        'Masak & Logistik',
        'Penerangan & Navigasi',
      ]) {
        _categories.add(
          CategoryModel(id: _nextId++, name: name, createdAt: now),
        );
      }
    }
  }

  final List<CategoryModel> _categories = [];
  int _nextId = 1;

  @override
  Future<List<CategoryModel>> getAllCategories() async {
    final sorted = List<CategoryModel>.from(_categories)
      ..sort((a, b) => a.name.compareTo(b.name));
    return sorted;
  }

  @override
  Future<CategoryModel?> getCategoryById(int id) async {
    final index = _categories.indexWhere((c) => c.id == id);
    return index == -1 ? null : _categories[index];
  }

  @override
  Future<int> createCategory(CategoryModel category) async {
    if (category.name.trim().isEmpty) {
      throw ArgumentError('Nama kategori tidak boleh kosong.');
    }
    final id = _nextId++;
    _categories.add(category.copyWith(id: id));
    return id;
  }

  @override
  Future<bool> updateCategory(CategoryModel category) async {
    if (category.id == null) {
      throw ArgumentError('ID kategori wajib diisi untuk pembaruan.');
    }
    if (category.name.trim().isEmpty) {
      throw ArgumentError('Nama kategori tidak boleh kosong.');
    }
    final index = _categories.indexWhere((c) => c.id == category.id);
    if (index == -1) {
      return false;
    }
    _categories[index] = category;
    return true;
  }

  @override
  Future<bool> deleteCategory(int id) async {
    final before = _categories.length;
    _categories.removeWhere((c) => c.id == id);
    return _categories.length < before;
  }
}
