
import 'package:flutter/foundation.dart';

class HomeViewModel extends ChangeNotifier {
  bool _isLoading = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // TODO: Tambahkan setelah Model tersedia.
  // List<CategoryModel> _categories = [];
  // List<ProductModel> _popularProducts = [];

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  Future<void> loadHomeData() async {
    _setError(null);
    _setLoading(true);

    try {
      // TODO: Mengambil kategori dari CategoryRepository.
      // TODO: Mengambil produk dari ProductRepository.

      _setError('Repository belum tersedia');
    } catch (e) {
      _setError('Gagal memuat halaman Home: $e');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> refreshHomeData() async {
    await loadHomeData();
  }

  void clearError() {
    _setError(null);
  }
}
