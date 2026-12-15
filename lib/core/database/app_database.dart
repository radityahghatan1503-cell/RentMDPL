import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'database_constants.dart';

/// Kontrak abstrak untuk operasi database lokal agar repository mudah diuji (testable).
abstract class LocalDatabase {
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
  });

  Future<List<Map<String, Object?>>> rawQuery(
    String sql, [
    List<Object?>? arguments,
  ]);

  Future<int> insert(String table, Map<String, Object?> values);

  Future<int> update(
    String table,
    Map<String, Object?> values, {
    String? where,
    List<Object?>? whereArgs,
  });

  Future<int> delete(
    String table, {
    String? where,
    List<Object?>? whereArgs,
  });

  Future<T> transaction<T>(Future<T> Function(LocalDatabase txn) action);
}

class _SqfliteExecutorAdapter implements LocalDatabase {
  _SqfliteExecutorAdapter(this._executor);

  final DatabaseExecutor _executor;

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
  }) {
    return _executor.query(
      table,
      distinct: distinct,
      columns: columns,
      where: where,
      whereArgs: whereArgs,
      groupBy: groupBy,
      having: having,
      orderBy: orderBy,
      limit: limit,
      offset: offset,
    );
  }

  @override
  Future<List<Map<String, Object?>>> rawQuery(
    String sql, [
    List<Object?>? arguments,
  ]) {
    return _executor.rawQuery(sql, arguments);
  }

  @override
  Future<int> insert(String table, Map<String, Object?> values) {
    return _executor.insert(table, values);
  }

  @override
  Future<int> update(
    String table,
    Map<String, Object?> values, {
    String? where,
    List<Object?>? whereArgs,
  }) {
    return _executor.update(
      table,
      values,
      where: where,
      whereArgs: whereArgs,
    );
  }

  @override
  Future<int> delete(
    String table, {
    String? where,
    List<Object?>? whereArgs,
  }) {
    return _executor.delete(
      table,
      where: where,
      whereArgs: whereArgs,
    );
  }

  @override
  Future<T> transaction<T>(Future<T> Function(LocalDatabase txn) action) {
    // Jika sudah berada di dalam transaksi sqflite, eksekusi langsung dengan executor aktif.
    return action(this);
  }
}

/// Pengelola koneksi SQLite singleton untuk aplikasi RentMDPL.
class AppDatabase implements LocalDatabase {
  AppDatabase._internal();

  static final AppDatabase instance = AppDatabase._internal();

  Database? _database;

  /// Mengembalikan instance [Database] yang sudah siap pakai.
  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _database = await _initDatabase();
    return _database!;
  }

  /// Mengganti database aktif (berguna untuk pengujian dengan sqflite in-memory).
  void setDatabaseForTest(Database db) {
    _database = db;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, DatabaseConstants.databaseName);

    return openDatabase(
      path,
      version: DatabaseConstants.databaseVersion,
      onConfigure: onConfigure,
      onCreate: onCreate,
      onUpgrade: onUpgrade,
    );
  }

  /// Mengaktifkan constraint foreign key di setiap koneksi SQLite.
  Future<void> onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  /// Membuat skema tabel awal dan mengisi data awal (seed) untuk kategori dan produk.
  Future<void> onCreate(Database db, int version) async {
    await db.transaction((txn) async {
      await _createTables(txn);
      await _createIndexes(txn);
      await _seedInitialData(txn);
    });
  }

  Future<void> onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Tambahkan migrasi skema di sini ketika databaseVersion dinaikkan.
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
    final db = await database;
    return db.query(
      table,
      distinct: distinct,
      columns: columns,
      where: where,
      whereArgs: whereArgs,
      groupBy: groupBy,
      having: having,
      orderBy: orderBy,
      limit: limit,
      offset: offset,
    );
  }

  @override
  Future<List<Map<String, Object?>>> rawQuery(
    String sql, [
    List<Object?>? arguments,
  ]) async {
    final db = await database;
    return db.rawQuery(sql, arguments);
  }

  @override
  Future<int> insert(String table, Map<String, Object?> values) async {
    final db = await database;
    return db.insert(table, values);
  }

  @override
  Future<int> update(
    String table,
    Map<String, Object?> values, {
    String? where,
    List<Object?>? whereArgs,
  }) async {
    final db = await database;
    return db.update(table, values, where: where, whereArgs: whereArgs);
  }

  @override
  Future<int> delete(
    String table, {
    String? where,
    List<Object?>? whereArgs,
  }) async {
    final db = await database;
    return db.delete(table, where: where, whereArgs: whereArgs);
  }

  @override
  Future<T> transaction<T>(Future<T> Function(LocalDatabase txn) action) async {
    final db = await database;
    return db.transaction((txn) => action(_SqfliteExecutorAdapter(txn)));
  }

  Future<void> _createTables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE ${TableNames.users} (
        ${UserColumns.id} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${UserColumns.fullName} TEXT NOT NULL,
        ${UserColumns.email} TEXT NOT NULL UNIQUE,
        ${UserColumns.phone} TEXT NOT NULL,
        ${UserColumns.passwordHash} TEXT NOT NULL,
        ${UserColumns.role} TEXT NOT NULL DEFAULT '${UserRoles.customer}',
        ${UserColumns.address} TEXT,
        ${UserColumns.identityNumber} TEXT,
        ${UserColumns.createdAt} TEXT NOT NULL,
        ${UserColumns.updatedAt} TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE ${TableNames.categories} (
        ${CategoryColumns.id} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${CategoryColumns.name} TEXT NOT NULL UNIQUE,
        ${CategoryColumns.description} TEXT,
        ${CategoryColumns.iconName} TEXT,
        ${CategoryColumns.createdAt} TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE ${TableNames.products} (
        ${ProductColumns.id} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${ProductColumns.categoryId} INTEGER NOT NULL,
        ${ProductColumns.name} TEXT NOT NULL,
        ${ProductColumns.description} TEXT,
        ${ProductColumns.pricePerDay} INTEGER NOT NULL,
        ${ProductColumns.stock} INTEGER NOT NULL DEFAULT 0,
        ${ProductColumns.imageUrl} TEXT,
        ${ProductColumns.condition} TEXT NOT NULL DEFAULT 'Baik',
        ${ProductColumns.isAvailable} INTEGER NOT NULL DEFAULT 1,
        ${ProductColumns.createdAt} TEXT NOT NULL,
        ${ProductColumns.updatedAt} TEXT,
        FOREIGN KEY (${ProductColumns.categoryId})
          REFERENCES ${TableNames.categories} (${CategoryColumns.id})
          ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE ${TableNames.cartItems} (
        ${CartItemColumns.id} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${CartItemColumns.userId} INTEGER NOT NULL,
        ${CartItemColumns.productId} INTEGER NOT NULL,
        ${CartItemColumns.quantity} INTEGER NOT NULL DEFAULT 1,
        ${CartItemColumns.durationDays} INTEGER NOT NULL DEFAULT 1,
        ${CartItemColumns.createdAt} TEXT NOT NULL,
        UNIQUE (${CartItemColumns.userId}, ${CartItemColumns.productId}),
        FOREIGN KEY (${CartItemColumns.userId})
          REFERENCES ${TableNames.users} (${UserColumns.id})
          ON DELETE CASCADE,
        FOREIGN KEY (${CartItemColumns.productId})
          REFERENCES ${TableNames.products} (${ProductColumns.id})
          ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE ${TableNames.rentals} (
        ${RentalColumns.id} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${RentalColumns.userId} INTEGER NOT NULL,
        ${RentalColumns.rentalCode} TEXT NOT NULL UNIQUE,
        ${RentalColumns.startDate} TEXT NOT NULL,
        ${RentalColumns.endDate} TEXT NOT NULL,
        ${RentalColumns.returnedAt} TEXT,
        ${RentalColumns.totalPrice} INTEGER NOT NULL,
        ${RentalColumns.lateFee} INTEGER NOT NULL DEFAULT 0,
        ${RentalColumns.status} TEXT NOT NULL DEFAULT '${RentalStatus.pending}',
        ${RentalColumns.notes} TEXT,
        ${RentalColumns.createdAt} TEXT NOT NULL,
        ${RentalColumns.updatedAt} TEXT,
        FOREIGN KEY (${RentalColumns.userId})
          REFERENCES ${TableNames.users} (${UserColumns.id})
          ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE ${TableNames.rentalItems} (
        ${RentalItemColumns.id} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${RentalItemColumns.rentalId} INTEGER NOT NULL,
        ${RentalItemColumns.productId} INTEGER NOT NULL,
        ${RentalItemColumns.quantity} INTEGER NOT NULL,
        ${RentalItemColumns.pricePerDay} INTEGER NOT NULL,
        ${RentalItemColumns.subtotal} INTEGER NOT NULL,
        FOREIGN KEY (${RentalItemColumns.rentalId})
          REFERENCES ${TableNames.rentals} (${RentalColumns.id})
          ON DELETE CASCADE,
        FOREIGN KEY (${RentalItemColumns.productId})
          REFERENCES ${TableNames.products} (${ProductColumns.id})
          ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE ${TableNames.payments} (
        ${PaymentColumns.id} INTEGER PRIMARY KEY AUTOINCREMENT,
        ${PaymentColumns.rentalId} INTEGER NOT NULL,
        ${PaymentColumns.amount} INTEGER NOT NULL,
        ${PaymentColumns.method} TEXT NOT NULL,
        ${PaymentColumns.status} TEXT NOT NULL DEFAULT '${PaymentStatus.pending}',
        ${PaymentColumns.proofImageUrl} TEXT,
        ${PaymentColumns.transactionRef} TEXT,
        ${PaymentColumns.paidAt} TEXT,
        ${PaymentColumns.createdAt} TEXT NOT NULL,
        FOREIGN KEY (${PaymentColumns.rentalId})
          REFERENCES ${TableNames.rentals} (${RentalColumns.id})
          ON DELETE CASCADE
      )
    ''');
  }

  Future<void> _createIndexes(DatabaseExecutor db) async {
    await db.execute(
      'CREATE INDEX idx_products_category ON ${TableNames.products} (${ProductColumns.categoryId})',
    );
    await db.execute(
      'CREATE INDEX idx_cart_items_user ON ${TableNames.cartItems} (${CartItemColumns.userId})',
    );
    await db.execute(
      'CREATE INDEX idx_rentals_user ON ${TableNames.rentals} (${RentalColumns.userId})',
    );
    await db.execute(
      'CREATE INDEX idx_rental_items_rental ON ${TableNames.rentalItems} (${RentalItemColumns.rentalId})',
    );
    await db.execute(
      'CREATE INDEX idx_payments_rental ON ${TableNames.payments} (${PaymentColumns.rentalId})',
    );
  }

  Future<void> _seedInitialData(DatabaseExecutor db) async {
    final now = DateTime.now().toIso8601String();

    final categories = [
      {
        CategoryColumns.name: 'Tenda & Shelter',
        CategoryColumns.description:
            'Tenda dome, flysheet, dan perlengkapan shelter pendakian.',
        CategoryColumns.iconName: 'tent',
        CategoryColumns.createdAt: now,
      },
      {
        CategoryColumns.name: 'Tas & Carrier',
        CategoryColumns.description:
            'Carrier, daypack, dan rain cover berbagai kapasitas.',
        CategoryColumns.iconName: 'backpack',
        CategoryColumns.createdAt: now,
      },
      {
        CategoryColumns.name: 'Tidur & Kehangatan',
        CategoryColumns.description:
            'Sleeping bag, matras, dan perlengkapan istirahat di gunung.',
        CategoryColumns.iconName: 'bedtime',
        CategoryColumns.createdAt: now,
      },
      {
        CategoryColumns.name: 'Masak & Logistik',
        CategoryColumns.description:
            'Kompor portable, nesting, dan peralatan makan lapangan.',
        CategoryColumns.iconName: 'local_fire_department',
        CategoryColumns.createdAt: now,
      },
      {
        CategoryColumns.name: 'Penerangan & Navigasi',
        CategoryColumns.description:
            'Headlamp, senter, dan trekking pole untuk jalur pendakian.',
        CategoryColumns.iconName: 'flashlight_on',
        CategoryColumns.createdAt: now,
      },
    ];

    final categoryIds = <String, int>{};
    for (final category in categories) {
      final id = await db.insert(TableNames.categories, category);
      categoryIds[category[CategoryColumns.name]!] = id;
    }

    final products = [
      {
        ProductColumns.categoryId: categoryIds['Tenda & Shelter']!,
        ProductColumns.name: 'Tenda Dome Kapasitas 4 Orang',
        ProductColumns.description:
            'Tenda double layer tahan angin dan hujan untuk 4 pendaki.',
        ProductColumns.pricePerDay: 55000,
        ProductColumns.stock: 8,
        ProductColumns.condition: 'Baik',
        ProductColumns.isAvailable: 1,
        ProductColumns.createdAt: now,
      },
      {
        ProductColumns.categoryId: categoryIds['Tas & Carrier']!,
        ProductColumns.name: 'Carrier 60L + Rain Cover',
        ProductColumns.description:
            'Tas gunung ergonomis dengan backsystem nyaman dan rain cover.',
        ProductColumns.pricePerDay: 35000,
        ProductColumns.stock: 10,
        ProductColumns.condition: 'Baik',
        ProductColumns.isAvailable: 1,
        ProductColumns.createdAt: now,
      },
      {
        ProductColumns.categoryId: categoryIds['Tidur & Kehangatan']!,
        ProductColumns.name: 'Sleeping Bag Polar Bulu',
        ProductColumns.description:
            'Sleeping bag hangat untuk suhu dingin hingga 5°C.',
        ProductColumns.pricePerDay: 20000,
        ProductColumns.stock: 15,
        ProductColumns.condition: 'Baik',
        ProductColumns.isAvailable: 1,
        ProductColumns.createdAt: now,
      },
      {
        ProductColumns.categoryId: categoryIds['Masak & Logistik']!,
        ProductColumns.name: 'Kompor Portable + Nesting Set',
        ProductColumns.description:
            'Paket kompor windproof dan alat masak aluminium ringan.',
        ProductColumns.pricePerDay: 25000,
        ProductColumns.stock: 12,
        ProductColumns.condition: 'Baik',
        ProductColumns.isAvailable: 1,
        ProductColumns.createdAt: now,
      },
      {
        ProductColumns.categoryId: categoryIds['Penerangan & Navigasi']!,
        ProductColumns.name: 'Trekking Pole Sepasang',
        ProductColumns.description:
            'Tongkat pendakian aluminium adjustable dengan anti-shock.',
        ProductColumns.pricePerDay: 15000,
        ProductColumns.stock: 14,
        ProductColumns.condition: 'Baik',
        ProductColumns.isAvailable: 1,
        ProductColumns.createdAt: now,
      },
    ];

    for (final product in products) {
      await db.insert(TableNames.products, product);
    }
  }

  /// Menutup koneksi database aktif.
  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }
}
