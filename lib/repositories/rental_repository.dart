import '../core/database/app_database.dart';
import '../core/database/database_constants.dart';
import '../models/cart_item_model.dart';
import '../models/rental_item_model.dart';
import '../models/rental_model.dart';

/// Kontrak abstrak untuk mengelola keranjang sewa dan transaksi penyewaan.
abstract class RentalRepository {
  Future<List<CartItemModel>> getCartItems(int userId);

  Future<int> addToCart({
    required int userId,
    required int productId,
    int quantity = 1,
    int durationDays = 1,
  });

  Future<bool> updateCartItem({
    required int cartItemId,
    required int quantity,
    required int durationDays,
  });

  Future<bool> removeFromCart(int cartItemId);

  Future<int> clearCart(int userId);

  Future<RentalModel> createRentalFromCart({
    required int userId,
    required DateTime startDate,
    required DateTime endDate,
    String? notes,
  });

  Future<RentalModel> createRental({
    required RentalModel rental,
    required List<RentalItemModel> items,
  });

  Future<List<RentalModel>> getRentalsByUser(int userId);

  Future<List<RentalModel>> getAllRentals({String? status});

  Future<RentalModel?> getRentalDetail(int rentalId);

  Future<bool> updateRentalStatus({
    required int rentalId,
    required String status,
    int? lateFee,
  });
}

/// Implementasi [RentalRepository] berbasis SQLite (`sqflite`).
class SqfliteRentalRepository implements RentalRepository {
  SqfliteRentalRepository({LocalDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final LocalDatabase _database;

  @override
  Future<List<CartItemModel>> getCartItems(int userId) async {
    final rows = await _database.rawQuery(
      '''
      SELECT
        ci.*,
        p.${ProductColumns.name} AS product_name,
        p.${ProductColumns.pricePerDay} AS price_per_day,
        p.${ProductColumns.imageUrl} AS product_image_url,
        p.${ProductColumns.stock} AS available_stock
      FROM ${TableNames.cartItems} ci
      INNER JOIN ${TableNames.products} p
        ON ci.${CartItemColumns.productId} = p.${ProductColumns.id}
      WHERE ci.${CartItemColumns.userId} = ?
      ORDER BY ci.${CartItemColumns.createdAt} DESC
      ''',
      [userId],
    );
    return rows.map(CartItemModel.fromMap).toList();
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

    return _database.transaction((txn) async {
      final productRows = await txn.query(
        TableNames.products,
        columns: [ProductColumns.stock, ProductColumns.isAvailable],
        where: '${ProductColumns.id} = ?',
        whereArgs: [productId],
        limit: 1,
      );

      if (productRows.isEmpty) {
        throw StateError('Produk tidak ditemukan.');
      }

      final stock = (productRows.first[ProductColumns.stock] as num).toInt();
      final isAvailable =
          (productRows.first[ProductColumns.isAvailable] as num) == 1;
      if (!isAvailable || stock < quantity) {
        throw StateError('Stok produk tidak mencukupi.');
      }

      final existingRows = await txn.query(
        TableNames.cartItems,
        where:
            '${CartItemColumns.userId} = ? AND ${CartItemColumns.productId} = ?',
        whereArgs: [userId, productId],
        limit: 1,
      );

      if (existingRows.isNotEmpty) {
        final existing = CartItemModel.fromMap(existingRows.first);
        final updatedQty = existing.quantity + quantity;
        if (updatedQty > stock) {
          throw StateError('Total jumlah di keranjang melebihi stok tersedia.');
        }

        await txn.update(
          TableNames.cartItems,
          {
            CartItemColumns.quantity: updatedQty,
            CartItemColumns.durationDays: durationDays,
          },
          where: '${CartItemColumns.id} = ?',
          whereArgs: [existing.id],
        );
        return existing.id!;
      }

      final cartItem = CartItemModel(
        userId: userId,
        productId: productId,
        quantity: quantity,
        durationDays: durationDays,
        createdAt: DateTime.now(),
      );
      return txn.insert(TableNames.cartItems, cartItem.toMap(includeId: false));
    });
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

    final count = await _database.update(
      TableNames.cartItems,
      {
        CartItemColumns.quantity: quantity,
        CartItemColumns.durationDays: durationDays,
      },
      where: '${CartItemColumns.id} = ?',
      whereArgs: [cartItemId],
    );
    return count > 0;
  }

  @override
  Future<bool> removeFromCart(int cartItemId) async {
    final count = await _database.delete(
      TableNames.cartItems,
      where: '${CartItemColumns.id} = ?',
      whereArgs: [cartItemId],
    );
    return count > 0;
  }

  @override
  Future<int> clearCart(int userId) async {
    return _database.delete(
      TableNames.cartItems,
      where: '${CartItemColumns.userId} = ?',
      whereArgs: [userId],
    );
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

    final durationDays = endDate.difference(startDate).inDays < 1
        ? 1
        : endDate.difference(startDate).inDays;

    return _database.transaction((txn) async {
      final cartRows = await txn.rawQuery(
        '''
        SELECT
          ci.*,
          p.${ProductColumns.name} AS product_name,
          p.${ProductColumns.pricePerDay} AS price_per_day,
          p.${ProductColumns.imageUrl} AS product_image_url,
          p.${ProductColumns.stock} AS available_stock
        FROM ${TableNames.cartItems} ci
        INNER JOIN ${TableNames.products} p
          ON ci.${CartItemColumns.productId} = p.${ProductColumns.id}
        WHERE ci.${CartItemColumns.userId} = ?
        ''',
        [userId],
      );

      if (cartRows.isEmpty) {
        throw StateError('Keranjang sewa kosong.');
      }

      final cartItems = cartRows.map(CartItemModel.fromMap).toList();
      var totalPrice = 0;
      final draftItems = <RentalItemModel>[];

      for (final item in cartItems) {
        final availableStock = item.availableStock ?? 0;
        if (item.quantity > availableStock) {
          throw StateError(
            'Stok "${item.productName ?? 'produk'}" tidak mencukupi.',
          );
        }
        final pricePerDay = item.pricePerDay ?? 0;
        final subtotal = pricePerDay * item.quantity * durationDays;
        totalPrice += subtotal;

        draftItems.add(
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
        rentalCode: _generateRentalCode(now),
        startDate: startDate,
        endDate: endDate,
        totalPrice: totalPrice,
        status: RentalStatus.pending,
        notes: notes?.trim(),
        createdAt: now,
      );

      final savedRental = await _insertRentalWithItems(txn, rental, draftItems);

      await txn.delete(
        TableNames.cartItems,
        where: '${CartItemColumns.userId} = ?',
        whereArgs: [userId],
      );

      return savedRental;
    });
  }

  @override
  Future<RentalModel> createRental({
    required RentalModel rental,
    required List<RentalItemModel> items,
  }) async {
    if (items.isEmpty) {
      throw ArgumentError('Daftar item sewa tidak boleh kosong.');
    }

    return _database.transaction((txn) async {
      for (final item in items) {
        final productRows = await txn.query(
          TableNames.products,
          columns: [ProductColumns.stock, ProductColumns.name],
          where: '${ProductColumns.id} = ?',
          whereArgs: [item.productId],
          limit: 1,
        );

        if (productRows.isEmpty) {
          throw StateError('Produk dengan ID ${item.productId} tidak ditemukan.');
        }

        final stock = (productRows.first[ProductColumns.stock] as num).toInt();
        if (item.quantity > stock) {
          final name = productRows.first[ProductColumns.name] as String? ?? '';
          throw StateError('Stok "$name" tidak mencukupi.');
        }
      }

      return _insertRentalWithItems(txn, rental, items);
    });
  }

  @override
  Future<List<RentalModel>> getRentalsByUser(int userId) async {
    final rows = await _database.query(
      TableNames.rentals,
      where: '${RentalColumns.userId} = ?',
      whereArgs: [userId],
      orderBy: '${RentalColumns.createdAt} DESC',
    );
    return rows.map((row) => RentalModel.fromMap(row)).toList();
  }

  @override
  Future<List<RentalModel>> getAllRentals({String? status}) async {
    final rows = await _database.query(
      TableNames.rentals,
      where: status != null ? '${RentalColumns.status} = ?' : null,
      whereArgs: status != null ? [status] : null,
      orderBy: '${RentalColumns.createdAt} DESC',
    );
    return rows.map((row) => RentalModel.fromMap(row)).toList();
  }

  @override
  Future<RentalModel?> getRentalDetail(int rentalId) async {
    final rentalRows = await _database.query(
      TableNames.rentals,
      where: '${RentalColumns.id} = ?',
      whereArgs: [rentalId],
      limit: 1,
    );

    if (rentalRows.isEmpty) {
      return null;
    }

    final itemRows = await _database.rawQuery(
      '''
      SELECT
        ri.*,
        p.${ProductColumns.name} AS product_name,
        p.${ProductColumns.imageUrl} AS product_image_url
      FROM ${TableNames.rentalItems} ri
      LEFT JOIN ${TableNames.products} p
        ON ri.${RentalItemColumns.productId} = p.${ProductColumns.id}
      WHERE ri.${RentalItemColumns.rentalId} = ?
      ''',
      [rentalId],
    );

    final items = itemRows.map(RentalItemModel.fromMap).toList();
    return RentalModel.fromMap(rentalRows.first, items: items);
  }

  @override
  Future<bool> updateRentalStatus({
    required int rentalId,
    required String status,
    int? lateFee,
  }) async {
    return _database.transaction((txn) async {
      final rows = await txn.query(
        TableNames.rentals,
        where: '${RentalColumns.id} = ?',
        whereArgs: [rentalId],
        limit: 1,
      );

      if (rows.isEmpty) {
        return false;
      }

      final currentRental = RentalModel.fromMap(rows.first);
      final shouldRestoreStock =
          (status == RentalStatus.returned || status == RentalStatus.cancelled) &&
          currentRental.status != RentalStatus.returned &&
          currentRental.status != RentalStatus.cancelled;

      if (shouldRestoreStock) {
        final itemRows = await txn.query(
          TableNames.rentalItems,
          where: '${RentalItemColumns.rentalId} = ?',
          whereArgs: [rentalId],
        );

        for (final row in itemRows) {
          final item = RentalItemModel.fromMap(row);
          await _adjustProductStock(txn, item.productId, item.quantity);
        }
      }

      final now = DateTime.now().toIso8601String();
      final updateValues = <String, Object?>{
        RentalColumns.status: status,
        RentalColumns.updatedAt: now,
      };
      if (status == RentalStatus.returned) {
        updateValues[RentalColumns.returnedAt] = now;
      }
      if (lateFee != null) {
        updateValues[RentalColumns.lateFee] = lateFee;
      }

      final count = await txn.update(
        TableNames.rentals,
        updateValues,
        where: '${RentalColumns.id} = ?',
        whereArgs: [rentalId],
      );
      return count > 0;
    });
  }

  Future<RentalModel> _insertRentalWithItems(
    LocalDatabase txn,
    RentalModel rental,
    List<RentalItemModel> items,
  ) async {
    final rentalId = await txn.insert(
      TableNames.rentals,
      rental.toMap(includeId: false),
    );

    final savedItems = <RentalItemModel>[];
    for (final item in items) {
      final itemWithRentalId = item.copyWith(rentalId: rentalId);
      final itemId = await txn.insert(
        TableNames.rentalItems,
        itemWithRentalId.toMap(includeId: false),
      );
      await _adjustProductStock(txn, item.productId, -item.quantity);
      savedItems.add(itemWithRentalId.copyWith(id: itemId));
    }

    return rental.copyWith(id: rentalId, items: savedItems);
  }

  Future<void> _adjustProductStock(
    LocalDatabase txn,
    int productId,
    int delta,
  ) async {
    final rows = await txn.query(
      TableNames.products,
      columns: [ProductColumns.stock],
      where: '${ProductColumns.id} = ?',
      whereArgs: [productId],
      limit: 1,
    );
    if (rows.isEmpty) {
      return;
    }

    final currentStock = (rows.first[ProductColumns.stock] as num).toInt();
    final nextStock = currentStock + delta < 0 ? 0 : currentStock + delta;

    await txn.update(
      TableNames.products,
      {
        ProductColumns.stock: nextStock,
        ProductColumns.isAvailable: nextStock > 0 ? 1 : 0,
        ProductColumns.updatedAt: DateTime.now().toIso8601String(),
      },
      where: '${ProductColumns.id} = ?',
      whereArgs: [productId],
    );
  }

  String _generateRentalCode(DateTime now) {
    final y = now.year.toString();
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    final suffix = (now.millisecondsSinceEpoch % 100000).toString().padLeft(5, '0');
    return 'RNT-$y$m$d-$suffix';
  }
}
