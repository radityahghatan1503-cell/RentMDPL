
import 'package:flutter/foundation.dart';
import '../models/category_model.dart';
import '../models/product_model.dart';
import '../repositories/category_repository.dart';
import '../repositories/product_repository.dart';

class HomeViewModel extends ChangeNotifier {
  final CategoryRepository _categoryRepository;
  final ProductRepository _productRepository;

  HomeViewModel(
    this._categoryRepository,
    this._productRepository,
  );

  // STATE
  List<CategoryModel> _categories = [];
  List<ProductModel> _popularProducts = [];

  bool _isLoading = false;
  String? _errorMessage;

  // GETTERS
  List<CategoryModel> get categories =>
      List.unmodifiable(_categories);

  List<ProductModel> get popularProducts =>
      List.unmodifiable(_popularProducts);

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  bool get isEmpty =>
      _categories.isEmpty && _popularProducts.isEmpty;

  // LOAD HOME DATA
  Future<void> loadHomeData() async {
    if (_isLoading) return;

    _isLoading = true;
    _errorMessage = null;

    notifyListeners();

    try {
      final categories =
          await _categoryRepository.getAllCategories();

      final products =
          await _productRepository.getAllProducts(
        onlyAvailable: true,
      );

      _categories = categories;

      // Menampilkan maksimal 6 produk rekomendasi.
      _popularProducts = products.take(6).toList();

    } catch (e) {
      _errorMessage = 'Gagal memuat data Home';

    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // REFRESH HOME DATA
  Future<void> refreshHomeData() async {
    await loadHomeData();
  }

  // CLEAR ERROR
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
