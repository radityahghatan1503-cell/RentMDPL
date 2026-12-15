
import 'package:flutter/foundation.dart';

class CartViewModel extends ChangeNotifier {
  String? _errorMessage;

  String? get errorMessage => _errorMessage;

  // TODO: Aktifkan setelah CartItemModel tersedia.
  // final List<CartItemModel> _items = [];

  int _totalItems = 0;
  int _totalPrice = 0;

  int get totalItems => _totalItems;
  int get totalPrice => _totalPrice;
  bool get isEmpty => _totalItems == 0;

  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  // TODO: Ubah parameter menjadi ProductModel.
  void addToCart(Object product) {
    _setError('ProductModel belum tersedia');
  }

  void removeFromCart(int productId) {
    if (productId <= 0) {
      _setError('Produk tidak valid');
      return;
    }

    // TODO: Hapus produk dari daftar keranjang.
    _setError('CartItemModel belum tersedia');
  }

  void updateQuantity(int productId, int quantity) {
    if (productId <= 0) {
      _setError('Produk tidak valid');
      return;
    }

    if (quantity < 0) {
      _setError('Jumlah produk tidak valid');
      return;
    }

    if (quantity == 0) {
      removeFromCart(productId);
      return;
    }

    // TODO: Perbarui quantity dan periksa stok.
    _setError('CartItemModel belum tersedia');
  }

  int calculateRentalTotal(int totalDays) {
    if (totalDays <= 0) {
      return 0;
    }

    return _totalPrice * totalDays;
  }

  void clearCart() {
    // TODO: _items.clear();

    _totalItems = 0;
    _totalPrice = 0;
    _errorMessage = null;

    notifyListeners();
  }

  void clearError() {
    _setError(null);
  }
}
