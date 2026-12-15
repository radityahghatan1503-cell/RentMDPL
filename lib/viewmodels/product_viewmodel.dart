
import 'package:flutter/foundation.dart';

class ProductViewModel extends ChangeNotifier {
  bool _isLoading = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // TODO: Tambahkan setelah Model Yardan tersedia.
  // List<ProductModel> _products = [];
  // ProductModel? _selectedProduct;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  Future<void> loadProducts() async {
    _setError(null);
    _setLoading(true);

    try {
      // TODO: repository.getAllProducts();
      _setError('Repository belum tersedia');
    } catch (e) {
      _setError('Gagal mengambil produk: $e');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> loadProductsByCategory(
    int categoryId,
  ) async {
    _setError(null);

    if (categoryId <= 0) {
      _setError('Kategori tidak valid');
      return;
    }

    _setLoading(true);

    try {
      // TODO: repository.getProductsByCategory(categoryId);
      _setError('Repository belum tersedia');
    } catch (e) {
      _setError('Gagal mengambil kategori: $e');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> searchProducts(String keyword) async {
    _setError(null);

    if (keyword.trim().isEmpty) {
      await loadProducts();
      return;
    }

    _setLoading(true);

    try {
      // TODO: repository.searchProducts(keyword.trim());
      _setError('Repository belum tersedia');
    } catch (e) {
      _setError('Pencarian gagal: $e');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> loadProductDetail(int productId) async {
    _setError(null);

    if (productId <= 0) {
      _setError('Produk tidak valid');
      return;
    }

    _setLoading(true);

    try {
      // TODO: repository.getProductById(productId);
      _setError('Repository belum tersedia');
    } catch (e) {
      _setError('Gagal mengambil detail produk: $e');
    } finally {
      _setLoading(false);
    }
  }

  void clearSelectedProduct() {
    // TODO: _selectedProduct = null;
    notifyListeners();
  }

  void clearError() {
    _setError(null);
  }
}

