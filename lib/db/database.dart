import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static const _catalog = [
    (
      name: 'Noir & Stone Travel Duffel',
      price: 295.0,
      icon: 'bag',
      imagePath: 'images/product_01.jpg',
    ),
    (
      name: 'Black 4-Piece Luggage Set',
      price: 850.0,
      icon: 'luggage',
      imagePath: 'images/product_02.jpg',
    ),
    (
      name: 'Urban Black Suitcase Set',
      price: 590.0,
      icon: 'luggage',
      imagePath: 'images/product_03.jpg',
    ),
    (
      name: 'Orange Explorer Luggage Set',
      price: 760.0,
      icon: 'luggage',
      imagePath: 'images/product_04.jpg',
    ),
    (
      name: 'Signature Carry-On Set',
      price: 690.0,
      icon: 'luggage',
      imagePath: 'images/product_05.jpg',
    ),
    (
      name: 'Ivory Classic Suitcase',
      price: 620.0,
      icon: 'luggage',
      imagePath: 'images/product_06.jpg',
    ),
    (
      name: 'Metro Suitcase & Backpack',
      price: 540.0,
      icon: 'backpack',
      imagePath: 'images/product_07.jpg',
    ),
    (
      name: 'Executive Backpack & Case',
      price: 470.0,
      icon: 'backpack',
      imagePath: 'images/product_08.jpg',
    ),
    (
      name: 'Black & Cognac Travel Set',
      price: 730.0,
      icon: 'luggage',
      imagePath: 'images/product_09.jpg',
    ),
    (
      name: 'Heritage Brown Luggage Set',
      price: 880.0,
      icon: 'luggage',
      imagePath: 'images/product_10.jpg',
    ),
    (
      name: 'Charcoal Twin Suitcase Set',
      price: 650.0,
      icon: 'luggage',
      imagePath: 'images/product_11.jpg',
    ),
    (
      name: 'Chocolate Leather Bag Set',
      price: 560.0,
      icon: 'bag',
      imagePath: 'images/product_12.jpg',
    ),
    (
      name: 'Burgundy Grand Travel Set',
      price: 920.0,
      icon: 'bag',
      imagePath: 'images/product_13.jpg',
    ),
  ];

  Database? _db;
  Future<Database> get db async => _db ??= await _init();

  static String hash(String p) => sha256.convert(utf8.encode(p)).toString();

  Future<Database> _init() async {
    final path = join(await getDatabasesPath(), 'travel_bags.db');
    return openDatabase(
      path,
      version: 4,
      onConfigure: (d) async => d.execute('PRAGMA foreign_keys = ON'),
      onCreate: _onCreate,
      onUpgrade: (d, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await d.execute(
            "ALTER TABLE products ADD COLUMN image_path TEXT NOT NULL DEFAULT ''",
          );
          await _seedCatalog(d, updateLegacyProducts: true);
        }
        if (oldVersion < 3) {
          await _createFavoritesTable(d);
        }
        if (oldVersion < 4) {
          await _createAddressesTable(d);
        }
      },
    );
  }

  Future<void> _onCreate(Database d, int v) async {
    // 1) جدول الصلاحيات
    await d.execute('''
      CREATE TABLE permissions(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        can_add INTEGER NOT NULL DEFAULT 0,
        can_edit INTEGER NOT NULL DEFAULT 0,
        can_delete INTEGER NOT NULL DEFAULT 0
      )''');

    // 2) جدول الأدمن
    await d.execute('''
      CREATE TABLE admins(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        password TEXT NOT NULL,
        permission_id INTEGER NOT NULL,
        FOREIGN KEY(permission_id) REFERENCES permissions(id)
      )''');

    // 3) جدول المستخدمين
    await d.execute('''
      CREATE TABLE users(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        password TEXT NOT NULL,
        permission_id INTEGER NOT NULL,
        FOREIGN KEY(permission_id) REFERENCES permissions(id)
      )''');

    // جداول مساعدة للمنتجات والسلة
    await d.execute('''
      CREATE TABLE products(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        price REAL NOT NULL,
        icon TEXT NOT NULL,
        image_path TEXT NOT NULL DEFAULT ''
      )''');

    await d.execute('''
      CREATE TABLE cart_items(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        quantity INTEGER NOT NULL DEFAULT 1,
        UNIQUE(user_id, product_id),
        FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,
        FOREIGN KEY(product_id) REFERENCES products(id) ON DELETE CASCADE
      )''');

    await _createFavoritesTable(d);
    await _createAddressesTable(d);

    // بيانات أولية
    await d.insert('permissions', {
      'name': 'مدير كامل',
      'can_add': 1,
      'can_edit': 1,
      'can_delete': 1,
    });
    await d.insert('permissions', {
      'name': 'مستخدم',
      'can_add': 0,
      'can_edit': 0,
      'can_delete': 0,
    });

    await d.insert('admins', {
      'name': 'المدير',
      'email': 'admin@store.com',
      'password': hash('123456'),
      'permission_id': 1,
    });

    await _seedCatalog(d);
  }

  Future<void> _createFavoritesTable(Database d) => d.execute('''
    CREATE TABLE favorites(
      user_id INTEGER NOT NULL,
      product_id INTEGER NOT NULL,
      PRIMARY KEY(user_id, product_id),
      FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,
      FOREIGN KEY(product_id) REFERENCES products(id) ON DELETE CASCADE
    )''');

  Future<void> _createAddressesTable(Database d) => d.execute('''
    CREATE TABLE addresses(
      user_id INTEGER PRIMARY KEY,
      address TEXT NOT NULL,
      FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
    )''');

  Future<void> _seedCatalog(
    Database d, {
    bool updateLegacyProducts = false,
  }) async {
    if (updateLegacyProducts) {
      const legacyNames = [
        'حقيبة سفر كبيرة',
        'حقيبة ظهر',
        'حقيبة عمل',
        'حقيبة يد',
      ];
      for (var i = 0; i < legacyNames.length; i++) {
        final product = _catalog[i];
        await d.update(
          'products',
          {
            'name': product.name,
            'price': product.price,
            'icon': product.icon,
            'image_path': product.imagePath,
          },
          where: 'name = ? AND image_path = ?',
          whereArgs: [legacyNames[i], ''],
        );
      }
    }

    for (final product in _catalog) {
      final existing = await d.query(
        'products',
        columns: ['id'],
        where: 'image_path = ?',
        whereArgs: [product.imagePath],
        limit: 1,
      );
      if (existing.isEmpty) {
        await d.insert('products', {
          'name': product.name,
          'price': product.price,
          'icon': product.icon,
          'image_path': product.imagePath,
        });
      }
    }
  }

  // ---------- المصادقة ----------
  Future<AppUser?> login(String email, String password) async {
    final d = await db;
    final h = hash(password);
    for (final t in ['admins', 'users']) {
      final r = await d.rawQuery(
        '''
        SELECT a.id, a.name, a.email, p.can_add, p.can_edit, p.can_delete
        FROM $t a JOIN permissions p ON p.id = a.permission_id
        WHERE a.email = ? AND a.password = ?''',
        [email.trim().toLowerCase(), h],
      );
      if (r.isNotEmpty) return AppUser.fromRow(r.first, isAdmin: t == 'admins');
    }
    return null;
  }

  /// يرجع null لو الايميل مستخدم
  Future<AppUser?> register(String name, String email, String password) async {
    final d = await db;
    final e = email.trim().toLowerCase();
    final exists = [
      ...await d.query('admins', where: 'email = ?', whereArgs: [e]),
      ...await d.query('users', where: 'email = ?', whereArgs: [e]),
    ];
    if (exists.isNotEmpty) return null;
    await d.insert('users', {
      'name': name.trim(),
      'email': e,
      'password': hash(password),
      'permission_id': 2,
    });
    return login(e, password);
  }

  // ---------- المنتجات ----------
  Future<List<Product>> getProducts() async {
    final d = await db;
    final r = await d.query('products', orderBy: 'id DESC');
    return r.map(Product.fromRow).toList();
  }

  Future<void> addProduct(Product p) async =>
      (await db).insert('products', p.toMap());

  Future<void> updateProduct(Product p) async => (await db).update(
    'products',
    p.toMap(),
    where: 'id = ?',
    whereArgs: [p.id],
  );

  Future<void> deleteProduct(int id) async =>
      (await db).delete('products', where: 'id = ?', whereArgs: [id]);

  // ---------- المستخدمين (للأدمن) ----------
  Future<List<Map<String, Object?>>> getUsers() async => (await db).query(
    'users',
    columns: ['id', 'name', 'email'],
    orderBy: 'id DESC',
  );

  Future<void> deleteUser(int id) async =>
      (await db).delete('users', where: 'id = ?', whereArgs: [id]);

  // ---------- السلة ----------
  Future<void> addToCart(int userId, int productId) async {
    final d = await db;
    final r = await d.query(
      'cart_items',
      where: 'user_id = ? AND product_id = ?',
      whereArgs: [userId, productId],
    );
    if (r.isEmpty) {
      await d.insert('cart_items', {
        'user_id': userId,
        'product_id': productId,
        'quantity': 1,
      });
    } else {
      await d.rawUpdate(
        'UPDATE cart_items SET quantity = quantity + 1 WHERE id = ?',
        [r.first['id']],
      );
    }
  }

  Future<List<CartItem>> getCart(int userId) async {
    final r = await (await db).rawQuery(
      '''
      SELECT c.id, c.quantity, p.id AS product_id, p.name, p.price, p.icon,
        p.image_path
      FROM cart_items c JOIN products p ON p.id = c.product_id
      WHERE c.user_id = ? ORDER BY c.id DESC''',
      [userId],
    );
    return r.map(CartItem.fromRow).toList();
  }

  Future<int> cartCount(int userId) async {
    final r = await (await db).rawQuery(
      'SELECT COALESCE(SUM(quantity),0) AS n FROM cart_items WHERE user_id = ?',
      [userId],
    );
    return (r.first['n'] as num).toInt();
  }

  Future<List<int>> getFavorites(int userId) async {
    final rows = await (await db).query(
      'favorites',
      columns: ['product_id'],
      where: 'user_id = ?',
      whereArgs: [userId],
    );
    return rows.map((row) => row['product_id'] as int).toList();
  }

  Future<void> setFavorite(int userId, int productId, bool isFavorite) async {
    final d = await db;
    if (isFavorite) {
      await d.insert('favorites', {
        'user_id': userId,
        'product_id': productId,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    } else {
      await d.delete(
        'favorites',
        where: 'user_id = ? AND product_id = ?',
        whereArgs: [userId, productId],
      );
    }
  }

  Future<String?> getAddress(int userId) async {
    final rows = await (await db).query(
      'addresses',
      columns: ['address'],
      where: 'user_id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['address'] as String;
  }

  Future<void> saveAddress(int userId, String address) async =>
      (await db).insert('addresses', {
        'user_id': userId,
        'address': address,
      }, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<void> setQuantity(int cartId, int qty) async {
    final d = await db;
    if (qty <= 0) {
      await d.delete('cart_items', where: 'id = ?', whereArgs: [cartId]);
    } else {
      await d.update(
        'cart_items',
        {'quantity': qty},
        where: 'id = ?',
        whereArgs: [cartId],
      );
    }
  }

  Future<void> clearCart(int userId) async => (await db).delete(
    'cart_items',
    where: 'user_id = ?',
    whereArgs: [userId],
  );
}
