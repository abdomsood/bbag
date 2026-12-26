import 'dart:io';

import 'package:flutter/material.dart';

String _imagePathFromRow(Map<String, Object?> row) {
  final path = row['image_path'];
  return path is String && path.isNotEmpty ? path : 'images/suitcase_no_bg.png';
}

/// الايكونات الديناميكية: في القاعدة نخزن "المفتاح" فقط،
/// والأدمن يختار أي ايكون من هذي القائمة. زيد ايكونات جديدة هنا وتظهر تلقائياً.
const Map<String, IconData> kAppIcons = {
  'luggage': Icons.luggage_rounded,
  'backpack': Icons.backpack_rounded,
  'work': Icons.work_outline_rounded,
  'bag': Icons.shopping_bag_outlined,
  'card_travel': Icons.card_travel_rounded,
  'business': Icons.business_center_rounded,
  'mall': Icons.local_mall_outlined,
  'flight': Icons.flight_takeoff_rounded,
};

IconData iconFromKey(String key) => kAppIcons[key] ?? Icons.luggage_rounded;

const kProductImagePaths = [
  'images/product_01.jpg',
  'images/product_02.jpg',
  'images/product_03.jpg',
  'images/product_04.jpg',
  'images/product_05.jpg',
  'images/product_06.jpg',
  'images/product_07.jpg',
  'images/product_08.jpg',
  'images/product_09.jpg',
  'images/product_10.jpg',
  'images/product_11.jpg',
  'images/product_12.jpg',
  'images/product_13.jpg',
];

class AppUser {
  final int id;
  final String name;
  final String email;
  final bool isAdmin;
  final bool canAdd;
  final bool canEdit;
  final bool canDelete;

  AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.isAdmin,
    required this.canAdd,
    required this.canEdit,
    required this.canDelete,
  });

  factory AppUser.fromRow(Map<String, Object?> r, {required bool isAdmin}) =>
      AppUser(
        id: r['id'] as int,
        name: r['name'] as String,
        email: r['email'] as String,
        isAdmin: isAdmin,
        canAdd: (r['can_add'] as int) == 1,
        canEdit: (r['can_edit'] as int) == 1,
        canDelete: (r['can_delete'] as int) == 1,
      );
}

class Product {
  final int? id;
  final String name;
  final double price;
  final String icon;
  final String imagePath;

  Product({
    this.id,
    required this.name,
    required this.price,
    required this.icon,
    this.imagePath = 'images/suitcase_no_bg.png',
  });

  factory Product.fromRow(Map<String, Object?> r) => Product(
    id: r['id'] as int,
    name: r['name'] as String,
    price: (r['price'] as num).toDouble(),
    icon: r['icon'] as String,
    imagePath: _imagePathFromRow(r),
  );

  Map<String, Object?> toMap() => {
    'name': name,
    'price': price,
    'icon': icon,
    'image_path': imagePath,
  };
}

class CartItem {
  final int id;
  final int productId;
  final String name;
  final double price;
  final String icon;
  final String imagePath;
  final int quantity;

  CartItem({
    required this.id,
    required this.productId,
    required this.name,
    required this.price,
    required this.icon,
    required this.imagePath,
    required this.quantity,
  });

  factory CartItem.fromRow(Map<String, Object?> r) => CartItem(
    id: r['id'] as int,
    productId: r['product_id'] as int,
    name: r['name'] as String,
    price: (r['price'] as num).toDouble(),
    icon: r['icon'] as String,
    imagePath: _imagePathFromRow(r),
    quantity: r['quantity'] as int,
  );
}

class ProductImage extends StatelessWidget {
  final String imagePath;
  final BoxFit fit;

  const ProductImage({
    super.key,
    required this.imagePath,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    Widget errorBuilder(
      BuildContext context,
      Object error,
      StackTrace? stackTrace,
    ) => const Center(
      child: Icon(Icons.broken_image_outlined, color: Colors.black45),
    );

    if (imagePath.startsWith('images/')) {
      return Image.asset(imagePath, fit: fit, errorBuilder: errorBuilder);
    }
    return Image.file(File(imagePath), fit: fit, errorBuilder: errorBuilder);
  }
}
