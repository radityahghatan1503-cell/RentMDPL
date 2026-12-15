import 'package:rent_mdpl_main/core/database/app_database.dart';
import 'package:rent_mdpl_main/core/database/database_constants.dart';

/// Fake data source in-memory yang mengimplementasikan [LocalDatabase] untuk unit test repository.
class FakeLocalDatabase implements LocalDatabase {
  final Map<String, List<Map<String, Object?>>> _tables = {
    TableNames.users: [],
    TableNames.categories: [],
    TableNames.products: [],
    TableNames.cartItems: [],
    TableNames.rentals: [],
    TableNames.rentalItems: [],
    TableNames.payments: [],
  };

  final Map<String, int> _autoIncrements = {};

  List<Map<String, Object?>> _table(String name) =>
      _tables.putIfAbsent(name, () => []);

  @override
  Future<int> insert(String table, Map<String, Object?> values) async {
    final rows = _table(table);
    final nextId = (_autoIncrements[table] ?? 0) + 1;
    _autoIncrements[table] = nextId;

    final row = Map<String, Object?>.from(values);
    row['id'] ??= nextId;

    if (table == TableNames.users) {
      final email = row[UserColumns.email];
      if (rows.any((r) => r[UserColumns.email] == email)) {
        throw StateError('UNIQUE constraint failed: users.email');
      }
    }

    rows.add(row);
    return row['id']! as int;
  }

  @override
  Future<List<Map<String, Object?>>> query(
    String table, {
    bool? distinct,
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? groupBy,
    String? having,
    String? orderBy,
    int? limit,
    int? offset,
  }) async {
    var result = _table(table)
        .where((row) => _matchesWhere(row, where, whereArgs))
        .map((row) => Map<String, Object?>.from(row))
        .toList();

    if (orderBy != null && orderBy.trim().isNotEmpty) {
      final parts = orderBy.trim().split(RegExp(r'\s+'));
      final col = parts.first;
      final desc = parts.length > 1 && parts[1].toUpperCase() == 'DESC';
      result.sort((a, b) {
        final av = a[col]?.toString() ?? '';
        final bv = b[col]?.toString() ?? '';
        return desc ? bv.compareTo(av) : av.compareTo(bv);
      });
    }

    if (limit != null && result.length > limit) {
      result = result.sublist(0, limit);
    }

    if (columns != null && columns.isNotEmpty) {
      result = result
          .map(
            (row) => {
              for (final col in columns) col: row[col],
            },
          )
          .toList();
    }

    return result;
  }

  @override
  Future<List<Map<String, Object?>>> rawQuery(
    String sql, [
    List<Object?>? arguments,
  ]) async {
    final args = arguments ?? const [];

    if (sql.contains('FROM ${TableNames.products} p')) {
      return _queryProductsJoined(sql, args);
    }

    if (sql.contains('FROM ${TableNames.cartItems} ci')) {
      final userId = args.first;
      final rows = _table(TableNames.cartItems)
          .where((r) => r[CartItemColumns.userId] == userId)
          .map((ci) {
            final product = _findById(
              TableNames.products,
              ci[CartItemColumns.productId],
            );
            return {
              ...ci,
              'product_name': product?[ProductColumns.name],
              'price_per_day': product?[ProductColumns.pricePerDay],
              'product_image_url': product?[ProductColumns.imageUrl],
              'available_stock': product?[ProductColumns.stock],
            };
          })
          .toList();
      rows.sort(
        (a, b) => (b[CartItemColumns.createdAt] as String).compareTo(
          a[CartItemColumns.createdAt] as String,
        ),
      );
      return rows;
    }

    if (sql.contains('FROM ${TableNames.rentalItems} ri')) {
      final rentalId = args.first;
      return _table(TableNames.rentalItems)
          .where((r) => r[RentalItemColumns.rentalId] == rentalId)
          .map((ri) {
            final product = _findById(
              TableNames.products,
              ri[RentalItemColumns.productId],
            );
            return {
              ...ri,
              'product_name': product?[ProductColumns.name],
              'product_image_url': product?[ProductColumns.imageUrl],
            };
          })
          .toList();
    }

    throw UnsupportedError('rawQuery tidak didukung di FakeLocalDatabase: $sql');
  }

  List<Map<String, Object?>> _queryProductsJoined(
    String sql,
    List<Object?> args,
  ) {
    var rows = _table(TableNames.products).map((p) {
      final category = _findById(
        TableNames.categories,
        p[ProductColumns.categoryId],
      );
      return {
        ...p,
        'category_name': category?[CategoryColumns.name],
      };
    }).toList();

    var argIndex = 0;

    if (sql.contains('WHERE p.${ProductColumns.id} = ?')) {
      final id = args[argIndex++];
      rows = rows.where((r) => r[ProductColumns.id] == id).toList();
    } else if (sql.contains('p.${ProductColumns.name} LIKE ?')) {
      final likeArg = (args[argIndex] as String).replaceAll('%', '').toLowerCase();
      argIndex += 2; // name LIKE ? OR description LIKE ?
      rows = rows.where((r) {
        final name = (r[ProductColumns.name] as String? ?? '').toLowerCase();
        final desc =
            (r[ProductColumns.description] as String? ?? '').toLowerCase();
        return name.contains(likeArg) || desc.contains(likeArg);
      }).toList();
      if (sql.contains('p.${ProductColumns.categoryId} = ?')) {
        final catId = args[argIndex++];
        rows = rows.where((r) => r[ProductColumns.categoryId] == catId).toList();
      }
    } else if (sql.contains('p.${ProductColumns.categoryId} = ?')) {
      final catId = args[argIndex++];
      rows = rows.where((r) => r[ProductColumns.categoryId] == catId).toList();
    }

    if (sql.contains('p.${ProductColumns.isAvailable} = 1')) {
      rows = rows
          .where(
            (r) =>
                r[ProductColumns.isAvailable] == 1 &&
                (r[ProductColumns.stock] as int) > 0,
          )
          .toList();
    }

    rows.sort(
      (a, b) => (a[ProductColumns.name] as String).compareTo(
        b[ProductColumns.name] as String,
      ),
    );
    return rows;
  }

  @override
  Future<int> update(
    String table,
    Map<String, Object?> values, {
    String? where,
    List<Object?>? whereArgs,
  }) async {
    var count = 0;
    final rows = _table(table);
    for (var i = 0; i < rows.length; i++) {
      if (_matchesWhere(rows[i], where, whereArgs)) {
        rows[i] = {...rows[i], ...values};
        count++;
      }
    }
    return count;
  }

  @override
  Future<int> delete(
    String table, {
    String? where,
    List<Object?>? whereArgs,
  }) async {
    final rows = _table(table);
    final before = rows.length;
    rows.removeWhere((row) => _matchesWhere(row, where, whereArgs));
    return before - rows.length;
  }

  @override
  Future<T> transaction<T>(Future<T> Function(LocalDatabase txn) action) async {
    final snapshot = {
      for (final entry in _tables.entries)
        entry.key: entry.value.map((r) => Map<String, Object?>.from(r)).toList(),
    };
    final incrementSnapshot = Map<String, int>.from(_autoIncrements);

    try {
      return await action(this);
    } catch (_) {
      _tables
        ..clear()
        ..addAll(snapshot);
      _autoIncrements
        ..clear()
        ..addAll(incrementSnapshot);
      rethrow;
    }
  }

  Map<String, Object?>? _findById(String table, Object? id) {
    for (final row in _table(table)) {
      if (row['id'] == id) {
        return row;
      }
    }
    return null;
  }

  bool _matchesWhere(
    Map<String, Object?> row,
    String? where,
    List<Object?>? whereArgs,
  ) {
    if (where == null || where.trim().isEmpty) {
      return true;
    }
    final args = whereArgs ?? const [];
    final clauses = where.split(RegExp(r'\s+AND\s+', caseSensitive: false));
    if (clauses.length != args.length) {
      throw UnsupportedError('Jumlah argumen WHERE tidak cocok: $where');
    }

    for (var i = 0; i < clauses.length; i++) {
      final column = clauses[i].split('=').first.trim();
      if (row[column] != args[i]) {
        return false;
      }
    }
    return true;
  }
}
