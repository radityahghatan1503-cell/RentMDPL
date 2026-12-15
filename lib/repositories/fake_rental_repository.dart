import '../core/database/database_constants.dart';
import '../models/cart_item_model.dart';
import '../models/rental_item_model.dart';
import '../models/rental_model.dart';
import 'fake_product_repository.dart';
import 'rental_repository.dart';

/// Implementasi palsu (in-memory) dari [RentalRepository] untuk pengembangan paralel & unit test.
class FakeRentalRepository implements RentalRepository {
  FakeRentalRepository({FakeProductRepository? productRepository})
    : _productRepository = productRepository ?? FakeProductRepository();

  final FakeProductRepository _productRepository;
  final List<CartItemModel> _cartItems = [];
  final List<RentalModel> _rentals = [];
  int _nextCartId = 1;
  int _nextRentalId = 1;
  int _nextRentalItemId = 1;

  @override
  Future<List<CartItemModel>> getCartItems(int userId) async {
    final result = <CartItemModel>[];
    for (final item in _cartItems.where((c) => c.userId == userId)) {
      final product = await _productRepository.getProductById(item.productId);
      result.add(
        item.copyWith(
          productName: product?.name,
          pricePerDay: product?.pricePerDay,
          productImageUrl: product?.imageUrl,
          availableStock: product?.stock,
        ),
      );
    }
    return result..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<int> addToCart({
    required int userId,
    required int productId,
    int quantity = 1,
    int durationDays = 1,
  }) async {
    if (quantity < 1 || durationDays < 1) {
      throw ArgumentError('Jumlah dan durasi sewa minimal 1.');
    }

    final product = await _productRepository.getProductById(productId);
    if (product == null) {
      throw StateError('Produk tidak ditemukan.');
    }
    if (!product.isAvailable || product.stock < quantity) {
      throw StateError('Stok produk tidak mencukupi.');
    }

    final existingIndex = _cartItems.indexWhere(
      (c) => c.userId == userId && c.productId == productId,
    );
    if (existingIndex != -1) {
      final existing = _cartItems[existingIndex];
      final updatedQty = existing.quantity + quantity;
      if (updatedQty > product.stock) {
        throw StateError('Total jumlah di keranjang melebihi stok tersedia.');
      }
      _cartItems[existingIndex] = existing.copyWith(
        quantity: updatedQty,
        durationDays: durationDays,
      );
      return existing.id!;
    }

    final id = _nextCartId++;
    _cartItems.add(
      CartItemModel(
        id: id,
        userId: userId,
        productId: productId,
        quantity: quantity,
        durationDays: durationDays,
        createdAt: DateTime.now(),
      ),
    );
    return id;
  }

  @override
  Future<bool> updateCartItem({
    required int cartItemId,
    required int quantity,
    required int durationDays,
  }) async {
    if (quantity < 1 || durationDays < 1) {
      throw ArgumentError('Jumlah dan durasi sewa minimal 1.');
    }
    final index = _cartItems.indexWhere((c) => c.id == cartItemId);
    if (index == -1) {
      return false;
    }
    _cartItems[index] = _cartItems[index].copyWith(
      quantity: quantity,
      durationDays: durationDays,
    );
    return true;
  }

  @override
  Future<bool> removeFromCart(int cartItemId) async {
    final before = _cartItems.length;
    _cartItems.removeWhere((c) => c.id == cartItemId);
    return _cartItems.length < before;
  }

  @override
  Future<int> clearCart(int userId) async {
    final before = _cartItems.length;
    _cartItems.removeWhere((c) => c.userId == userId);
    return before - _cartItems.length;
  }

  @override
  Future<RentalModel> createRentalFromCart({
    required int userId,
    required DateTime startDate,
    required DateTime endDate,
    String? notes,
  }) async {
    if (endDate.isBefore(startDate)) {
      throw ArgumentError('Tanggal selesai tidak boleh sebelum tanggal mulai.');
    }

    final items = await getCartItems(userId);
    if (items.isEmpty) {
      throw StateError('Keranjang sewa kosong.');
    }

    final durationDays = endDate.difference(startDate).inDays < 1
        ? 1
        : endDate.difference(startDate).inDays;

    var totalPrice = 0;
    final rentalItems = <RentalItemModel>[];

    for (final item in items) {
      final stock = item.availableStock ?? 0;
      if (item.quantity > stock) {
        throw StateError(
          'Stok "${item.productName ?? 'produk'}" tidak mencukupi.',
        );
      }
      final pricePerDay = item.pricePerDay ?? 0;
      final subtotal = pricePerDay * item.quantity * durationDays;
      totalPrice += subtotal;

      rentalItems.add(
        RentalItemModel(
          rentalId: 0,
          productId: item.productId,
          quantity: item.quantity,
          pricePerDay: pricePerDay,
          subtotal: subtotal,
          productName: item.productName,
          productImageUrl: item.productImageUrl,
        ),
      );
    }

    final now = DateTime.now();
    final rental = RentalModel(
      userId: userId,
      rentalCode: 'RNT-FAKE-${_nextRentalId.toString().padLeft(4, '0')}',
      startDate: startDate,
      endDate: endDate,
      totalPrice: totalPrice,
      status: RentalStatus.pending,
      notes: notes?.trim(),
      createdAt: now,
    );

    final saved = await createRental(rental: rental, items: rentalItems);
    await clearCart(userId);
    return saved;
  }

  @override
  Future<RentalModel> createRental({
    required RentalModel rental,
    required List<RentalItemModel> items,
  }) async {
    if (items.isEmpty) {
      throw ArgumentError('Daftar item sewa tidak boleh kosong.');
    }

    for (final item in items) {
      final product = await _productRepository.getProductById(item.productId);
      if (product == null) {
        throw StateError('Produk dengan ID ${item.productId} tidak ditemukan.');
      }
      if (item.quantity > product.stock) {
        throw StateError('Stok "${product.name}" tidak mencukupi.');
      }
    }

    final rentalId = _nextRentalId++;
    final savedItems = <RentalItemModel>[];
    for (final item in items) {
      await _productRepository.adjustStock(item.productId, -item.quantity);
      savedItems.add(
        item.copyWith(id: _nextRentalItemId++, rentalId: rentalId),
      );
    }

    final savedRental = rental.copyWith(id: rentalId, items: savedItems);
    _rentals.add(savedRental);
    return savedRental;
  }

  @override
  Future<List<RentalModel>> getRentalsByUser(int userId) async {
    return _rentals.where((r) => r.userId == userId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<List<RentalModel>> getAllRentals({String? status}) async {
    final filtered = status == null
        ? _rentals
        : _rentals.where((r) => r.status == status);
    return filtered.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<RentalModel?> getRentalDetail(int rentalId) async {
    final index = _rentals.indexWhere((r) => r.id == rentalId);
    return index == -1 ? null : _rentals[index];
  }

  @override
  Future<bool> updateRentalStatus({
    required int rentalId,
    required String status,
    int? lateFee,
  }) async {
    final index = _rentals.indexWhere((r) => r.id == rentalId);
    if (index == -1) {
      return false;
    }

    final current = _rentals[index];
    final shouldRestoreStock =
        (status == RentalStatus.returned || status == RentalStatus.cancelled) &&
        current.status != RentalStatus.returned &&
        current.status != RentalStatus.cancelled;

    if (shouldRestoreStock) {
      for (final item in current.items) {
        await _productRepository.adjustStock(item.productId, item.quantity);
      }
    }

    final now = DateTime.now();
    _rentals[index] = current.copyWith(
      status: status,
      returnedAt: status == RentalStatus.returned ? now : current.returnedAt,
      lateFee: lateFee ?? current.lateFee,
      updatedAt: now,
    );
    return true;
  }
}
