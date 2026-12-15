import '../models/product_model.dart';
import 'product_repository.dart';

/// Implementasi palsu (in-memory) dari [ProductRepository] untuk pengembangan paralel & unit test.
class FakeProductRepository implements ProductRepository {
  FakeProductRepository({
    List<ProductModel>? seedProducts,
    bool useDefaultSeed = true,
  }) {
    if (seedProducts != null) {
      for (final product in seedProducts) {
        final assignedId = product.id ?? _nextId++;
        if (assignedId >= _nextId) {
          _nextId = assignedId + 1;
        }
        _products.add(product.copyWith(id: assignedId));
      }
    } else if (useDefaultSeed) {
      final now = DateTime.now();
      _products.addAll([
        ProductModel(
          id: _nextId++,
          categoryId: 1,
          categoryName: 'Tenda & Shelter',
          name: 'Tenda Dome Kapasitas 4 Orang',
          description: 'Tenda double layer tahan angin dan hujan untuk 4 pendaki.',
          pricePerDay: 55000,
          stock: 8,
          createdAt: now,
        ),
        ProductModel(
          id: _nextId++,
          categoryId: 2,
          categoryName: 'Tas & Carrier',
          name: 'Carrier 60L + Rain Cover',
          description: 'Tas gunung ergonomis dengan backsystem nyaman dan rain cover.',
          pricePerDay: 35000,
          stock: 10,
          createdAt: now,
        ),
        ProductModel(
          id: _nextId++,
          categoryId: 3,
          categoryName: 'Tidur & Kehangatan',
          name: 'Sleeping Bag Polar Bulu',
          description: 'Sleeping bag hangat untuk suhu dingin hingga 5°C.',
          pricePerDay: 20000,
          stock: 15,
          createdAt: now,
        ),
      ]);
    }
  }

  final List<ProductModel> _products = [];
  int _nextId = 1;

  @override
  Future<List<ProductModel>> getAllProducts({bool onlyAvailable = false}) async {
    final filtered = _products.where(
      (p) => !onlyAvailable || (p.isAvailable && p.stock > 0),
    );
    return filtered.toList()..sort((a, b) => a.name.compareTo(b.name));
  }

  @override
  Future<List<ProductModel>> getProductsByCategory(
    int categoryId, {
    bool onlyAvailable = false,
  }) async {
    final filtered = _products.where(
      (p) =>
          p.categoryId == categoryId &&
          (!onlyAvailable || (p.isAvailable && p.stock > 0)),
    );
    return filtered.toList()..sort((a, b) => a.name.compareTo(b.name));
  }

  @override
  Future<List<ProductModel>> searchProducts(
    String query, {
    int? categoryId,
    bool onlyAvailable = false,
  }) async {
    final keyword = query.trim().toLowerCase();
    final filtered = _products.where((p) {
      final matchesQuery =
          p.name.toLowerCase().contains(keyword) ||
          (p.description?.toLowerCase().contains(keyword) ?? false);
      final matchesCategory = categoryId == null || p.categoryId == categoryId;
      final matchesAvailability =
          !onlyAvailable || (p.isAvailable && p.stock > 0);
      return matchesQuery && matchesCategory && matchesAvailability;
    });
    return filtered.toList()..sort((a, b) => a.name.compareTo(b.name));
  }

  @override
  Future<ProductModel?> getProductById(int id) async {
    final index = _products.indexWhere((p) => p.id == id);
    return index == -1 ? null : _products[index];
  }

  @override
  Future<int> createProduct(ProductModel product) async {
    if (product.name.trim().isEmpty || product.pricePerDay < 0) {
      throw ArgumentError(
        'Nama produk wajib diisi dan harga tidak boleh negatif.',
      );
    }
    final id = _nextId++;
    _products.add(product.copyWith(id: id));
    return id;
  }

  @override
  Future<bool> updateProduct(ProductModel product) async {
    if (product.id == null) {
      throw ArgumentError('ID produk wajib diisi untuk pembaruan.');
    }
    final index = _products.indexWhere((p) => p.id == product.id);
    if (index == -1) {
      return false;
    }
    _products[index] = product.copyWith(updatedAt: DateTime.now());
    return true;
  }

  @override
  Future<bool> updateStock(int productId, int newStock) async {
    if (newStock < 0) {
      throw ArgumentError('Stok tidak boleh kurang dari 0.');
    }
    final index = _products.indexWhere((p) => p.id == productId);
    if (index == -1) {
      return false;
    }
    _products[index] = _products[index].copyWith(
      stock: newStock,
      isAvailable: newStock > 0,
      updatedAt: DateTime.now(),
    );
    return true;
  }

  /// Helper untuk menyinkronkan pengurangan/pengembalian stok saat transaksi di [FakeRentalRepository].
  Future<void> adjustStock(int productId, int delta) async {
    final product = await getProductById(productId);
    if (product == null) {
      return;
    }
    final nextStock = product.stock + delta < 0 ? 0 : product.stock + delta;
    await updateStock(productId, nextStock);
  }

  @override
  Future<bool> deleteProduct(int id) async {
    final before = _products.length;
    _products.removeWhere((p) => p.id == id);
    return _products.length < before;
  }
}
