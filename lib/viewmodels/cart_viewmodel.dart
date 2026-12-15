
import 'package:flutter/foundation.dart';
import '../models/cart_item_model.dart';
import '../repositories/rental_repository.dart';

class CartViewModel extends ChangeNotifier {
  final RentalRepository _repository;

  CartViewModel(this._repository);

  // STATE
  List<CartItemModel> _items = [];

  int? _userId;
  bool _isLoading = false;
  String? _errorMessage;

  // GETTERS
  List<CartItemModel> get items =>
      List.unmodifiable(_items);

  int? get userId => _userId;

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  bool get isEmpty => _items.isEmpty;

  int get totalItems => _items.fold(
        0,
        (total, item) => total + item.quantity,
      );

  // Total harga seluruh barang per hari.
  int get totalPrice => _items.fold(
        0,
        (total, item) =>
            total + (item.pricePerDay ?? 0) * item.quantity,
      );

  // Total berdasarkan durasi setiap item.
  int get totalRentalPrice => _items.fold(
        0,
        (total, item) => total + item.subtotal,
      );

  // STATE MANAGEMENT
  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  // LOAD CART
  Future<void> loadCart(int userId) async {
    if (_isLoading) return;

    if (userId <= 0) {
      _setError('ID pengguna tidak valid');
      return;
    }

    if (_userId != userId) {
      _items = [];
    }

    _userId = userId;
    _isLoading = true;
    _errorMessage = null;

    notifyListeners();

    try {
      _items = await _repository.getCartItems(userId);
    } catch (e) {
      _errorMessage = 'Gagal mengambil data keranjang';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ADD TO CART
  Future<bool> addToCart({
    required int userId,
    required int productId,
    int quantity = 1,
    int durationDays = 1,
  }) async {
    if (_isLoading) return false;

    if (userId <= 0 || productId <= 0) {
      _setError('Pengguna atau produk tidak valid');
      return false;
    }

    if (quantity < 1 || durationDays < 1) {
      _setError('Jumlah dan durasi minimal 1');
      return false;
    }

    if (_userId != userId) {
      _items = [];
    }

    _userId = userId;

    return _runCartAction(() async {
      await _repository.addToCart(
        userId: userId,
        productId: productId,
        quantity: quantity,
        durationDays: durationDays,
      );

      return true;
    });
  }

  // UPDATE CART ITEM
  Future<bool> updateCartItem({
    required int cartItemId,
    required int quantity,
    required int durationDays,
  }) async {
    if (_isLoading) return false;

    final item = _findItem(cartItemId);

    if (item == null) {
      _setError('Item keranjang tidak ditemukan');
      return false;
    }

    if (quantity < 1 || durationDays < 1) {
      _setError('Jumlah dan durasi minimal 1');
      return false;
    }

    final stock = item.availableStock;

    if (stock != null && quantity > stock) {
      _setError('Jumlah barang melebihi stok tersedia');
      return false;
    }

    return _runCartAction(() async {
      return await _repository.updateCartItem(
        cartItemId: cartItemId,
        quantity: quantity,
        durationDays: durationDays,
      );
    });
  }

  // UPDATE QUANTITY
  Future<bool> updateQuantity(
    int cartItemId,
    int quantity,
  ) async {
    if (_isLoading) return false;

    final item = _findItem(cartItemId);

    if (item == null) {
      _setError('Item keranjang tidak ditemukan');
      return false;
    }

    if (quantity < 0) {
      _setError('Jumlah barang tidak valid');
      return false;
    }

    if (quantity == 0) {
      return await removeFromCart(cartItemId);
    }

    return await updateCartItem(
      cartItemId: cartItemId,
      quantity: quantity,
      durationDays: item.durationDays,
    );
  }

  // UPDATE RENTAL DURATION
  Future<bool> updateDuration(
    int cartItemId,
    int durationDays,
  ) async {
    if (_isLoading) return false;

    final item = _findItem(cartItemId);

    if (item == null) {
      _setError('Item keranjang tidak ditemukan');
      return false;
    }

    return await updateCartItem(
      cartItemId: cartItemId,
      quantity: item.quantity,
      durationDays: durationDays,
    );
  }

  // REMOVE ITEM
  Future<bool> removeFromCart(int cartItemId) async {
    if (_isLoading) return false;

    if (_findItem(cartItemId) == null) {
      _setError('Item keranjang tidak ditemukan');
      return false;
    }

    return _runCartAction(() async {
      return await _repository.removeFromCart(
        cartItemId,
      );
    });
  }

  // CLEAR CART
  Future<bool> clearCart() async {
    if (_isLoading) return false;

    final id = _userId;

    if (id == null) {
      _setError('Pengguna belum tersedia');
      return false;
    }

    return _runCartAction(() async {
      await _repository.clearCart(id);
      return true;
    });
  }

  // CALCULATE RENTAL TOTAL
  int calculateRentalTotal(int totalDays) {
    if (totalDays < 1) return 0;

    return totalPrice * totalDays;
  }

  // REFRESH CART
  Future<void> refreshCart() async {
    final id = _userId;

    if (id != null) {
      await loadCart(id);
    }
  }

  // FIND CART ITEM
  CartItemModel? _findItem(int cartItemId) {
    for (final item in _items) {
      if (item.id == cartItemId &&
          item.userId == _userId) {
        return item;
      }
    }

    return null;
  }

  // EXECUTE CART ACTION
  Future<bool> _runCartAction(
    Future<bool> Function() action,
  ) async {
    final id = _userId;

    if (_isLoading) return false;

    if (id == null) {
      _setError('Pengguna belum tersedia');
      return false;
    }

    _isLoading = true;
    _errorMessage = null;

    notifyListeners();

    try {
      final success = await action();

      if (!success) {
        _errorMessage = 'Operasi keranjang gagal';
        return false;
      }

      try {
        // Ambil kembali data terbaru dari SQLite.
        _items = await _repository.getCartItems(id);
      } catch (e) {
        _items = [];
        _errorMessage =
            'Perubahan tersimpan, tetapi gagal memuat ulang keranjang';
      }

      return true;
    } on StateError catch (e) {
      _errorMessage = e.message;
      return false;
    } on ArgumentError catch (e) {
      _errorMessage = e.message.toString();
      return false;
    } catch (e) {
      _errorMessage = 'Terjadi kesalahan pada keranjang';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // RESET LOCAL STATE
  // Digunakan ketika pengguna logout.
  void resetCartState() {
    if (_isLoading) return;

    _items = [];
    _userId = null;
    _errorMessage = null;

    notifyListeners();
  }

  // CLEAR ERROR
  void clearError() {
    _setError(null);
  }
}
