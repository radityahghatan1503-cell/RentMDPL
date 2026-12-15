
import 'package:flutter/foundation.dart';
import '../models/product_model.dart';
import '../repositories/product_repository.dart';

class ProductViewModel extends ChangeNotifier {
  final ProductRepository _repository;

  ProductViewModel(this._repository);

  // STATE
  List<ProductModel> _products = [];
  ProductModel? _selectedProduct;

  bool _isLoading = false;
  bool _isDetailLoading = false;
  String? _errorMessage;

  int? _selectedCategoryId;
  String _searchKeyword = '';
  bool _onlyAvailable = false;

  int _listRequestId = 0;
  int _detailRequestId = 0;

  // GETTERS
  List<ProductModel> get products =>
      List.unmodifiable(_products);

  ProductModel? get selectedProduct =>
      _selectedProduct;

  bool get isLoading =>
      _isLoading || _isDetailLoading;

  bool get isDetailLoading => _isDetailLoading;
  String? get errorMessage => _errorMessage;

  int? get selectedCategoryId =>
      _selectedCategoryId;

  String get searchKeyword => _searchKeyword;
  bool get onlyAvailable => _onlyAvailable;

  bool get isEmpty => _products.isEmpty;

  // STATE MANAGEMENT
  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  // LOAD ALL PRODUCTS
  Future<void> loadProducts() async {
    _selectedCategoryId = null;
    _searchKeyword = '';

    await _fetchProducts();
  }

  // LOAD PRODUCTS BY CATEGORY
  Future<void> loadProductsByCategory(
    int categoryId,
  ) async {
    if (categoryId <= 0) {
      _setError('Kategori tidak valid');
      return;
    }

    _selectedCategoryId = categoryId;
    _searchKeyword = '';

    await _fetchProducts();
  }

  // SEARCH PRODUCTS
  Future<void> searchProducts(
    String keyword,
  ) async {
    _searchKeyword = keyword.trim();

    await _fetchProducts();
  }

  // FILTER AVAILABLE PRODUCTS
  Future<void> setOnlyAvailable(
    bool value,
  ) async {
    _onlyAvailable = value;

    await _fetchProducts();
  }

  // FETCH PRODUCTS FROM REPOSITORY
  Future<void> _fetchProducts() async {
    final requestId = ++_listRequestId;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      List<ProductModel> result;

      if (_searchKeyword.isNotEmpty) {
        result = await _repository.searchProducts(
          _searchKeyword,
          categoryId: _selectedCategoryId,
          onlyAvailable: _onlyAvailable,
        );
      } else if (_selectedCategoryId != null) {
        result = await _repository
            .getProductsByCategory(
          _selectedCategoryId!,
          onlyAvailable: _onlyAvailable,
        );
      } else {
        result = await _repository.getAllProducts(
          onlyAvailable: _onlyAvailable,
        );
      }

      if (requestId != _listRequestId) return;

      _products = result;
    } catch (e) {
      if (requestId != _listRequestId) return;

      _products = [];
      _errorMessage = 'Gagal mengambil data produk';
    } finally {
      if (requestId == _listRequestId) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  // LOAD PRODUCT DETAIL
  Future<void> loadProductDetail(
    int productId,
  ) async {
    if (productId <= 0) {
      _setError('ID produk tidak valid');
      return;
    }

    final requestId = ++_detailRequestId;

    _selectedProduct = null;
    _errorMessage = null;
    _isDetailLoading = true;

    notifyListeners();

    try {
      final product =
          await _repository.getProductById(
        productId,
      );

      if (requestId != _detailRequestId) return;

      _selectedProduct = product;

      if (product == null) {
        _errorMessage = 'Produk tidak ditemukan';
      }
    } catch (e) {
      if (requestId != _detailRequestId) return;

      _errorMessage =
          'Gagal mengambil detail produk';
    } finally {
      if (requestId == _detailRequestId) {
        _isDetailLoading = false;
        notifyListeners();
      }
    }
  }

  // REFRESH PRODUCTS
  Future<void> refreshProducts() async {
    await _fetchProducts();
  }

  // RESET FILTER
  Future<void> resetFilter() async {
    _selectedCategoryId = null;
    _searchKeyword = '';
    _onlyAvailable = false;

    await _fetchProducts();
  }

  // CLEAR SELECTED PRODUCT
  void clearSelectedProduct() {
    _detailRequestId++;
    _selectedProduct = null;
    _isDetailLoading = false;

    notifyListeners();
  }

  // CLEAR ERROR
  void clearError() {
    _setError(null);
  }
}
