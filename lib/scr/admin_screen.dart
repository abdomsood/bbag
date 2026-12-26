import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../db/database.dart';
import '../models.dart';
import 'login_screen.dart';

const _adminTeal = Color(0xFF79C6C8);

class AdminScreen extends StatefulWidget {
  final AppUser admin;
  const AdminScreen({super.key, required this.admin});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final _db = DatabaseHelper.instance;
  List<Product> _products = [];
  List<Map<String, Object?>> _users = [];

  AppUser get a => widget.admin;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await _db.getProducts();
    final u = await _db.getUsers();
    if (!mounted) return;
    setState(() {
      _products = p;
      _users = u;
    });
  }

  void _msg(String t) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(t), behavior: SnackBarBehavior.floating),
  );

  Future<String?> _pickProductImage() async {
    final result = await FilePicker.pickFile(type: FileType.image);
    if (result == null) return null;

    final pickedPath = result.path;
    if (pickedPath == null) {
      throw StateError('The selected image does not have a readable file path');
    }

    final documents = await getApplicationDocumentsDirectory();
    final imageDirectory = Directory(p.join(documents.path, 'product_images'));
    await imageDirectory.create(recursive: true);
    final extension = p.extension(pickedPath);
    final fileName =
        'product_${DateTime.now().microsecondsSinceEpoch}$extension';
    final savedFile = await File(pickedPath)
        .copy(p.join(imageDirectory.path, fileName));
    return savedFile.path;
  }

  Future<bool> _confirm(String text) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Confirm deletion'),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    return r ?? false;
  }

  Future<void> _showProductDialog({Product? product}) async {
    final nameC = TextEditingController(text: product?.name ?? '');
    final priceC = TextEditingController(
      text: product == null ? '' : product.price.toString(),
    );
    String icon = product?.icon ?? kAppIcons.keys.first;
    String imagePath = product?.imagePath ?? kProductImagePaths.first;

    final saved = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setD) => AlertDialog(
          title: Text(product == null ? 'Add a new product' : 'Edit product'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 118,
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F0E9),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ProductImage(
                    imagePath: imagePath,
                    fit: BoxFit.contain,
                  ),
                ),
                TextField(
                  controller: nameC,
                  decoration: const InputDecoration(labelText: 'Product name'),
                ),
                TextField(
                  controller: priceC,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Price (LYD)'),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: kProductImagePaths.contains(imagePath)
                      ? imagePath
                      : null,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Product photo'),
                  items: kProductImagePaths.map((path) {
                    final number = path
                        .split('/')
                        .last
                        .replaceAll('product_', '')
                        .replaceAll('.jpg', '');
                    return DropdownMenuItem(
                      value: path,
                      child: Text('Bag photo $number'),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setD(() => imagePath = value);
                    }
                  },
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      try {
                        final pickedPath = await _pickProductImage();
                        if (pickedPath != null && c.mounted) {
                          setD(() => imagePath = pickedPath);
                        }
                      } catch (error) {
                        if (!mounted || !c.mounted) return;
                        _msg('Could not load image: $error');
                      }
                    },
                    icon: const Icon(Icons.upload_file_outlined),
                    label: Text(
                      kProductImagePaths.contains(imagePath)
                          ? 'Choose image from device'
                          : 'Change uploaded image',
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Select bag category'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: kAppIcons.entries.map((e) {
                    final sel = e.key == icon;
                    return GestureDetector(
                      onTap: () => setD(() => icon = e.key),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: sel ? _adminTeal : const Color(0xFFF7F7FC),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          e.value,
                          color: sel ? Colors.white : const Color(0xFF2B2B30),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Save product'),
            ),
          ],
        ),
      ),
    );

    if (saved != true) return;
    final price = double.tryParse(priceC.text.trim());
    if (nameC.text.trim().isEmpty || price == null) {
      _msg('Enter a product name and a valid price');
      return;
    }
    final p = Product(
      id: product?.id,
      name: nameC.text.trim(),
      price: price,
      icon: icon,
      imagePath: imagePath,
    );
    if (product == null) {
      await _db.addProduct(p);
    } else {
      await _db.updateProduct(p);
    }
    _load();
  }

  void _logout() => Navigator.of(context)
      .pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen()));

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          backgroundColor: const Color(0xFFFBFAF8),
          appBar: AppBar(
            backgroundColor: const Color(0xFFFBFAF8),
            surfaceTintColor: Colors.transparent,
            title: const Text(
              'Admin Dashboard',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            actions: [
              IconButton(
                tooltip: 'Sign out',
                icon: const Icon(Icons.logout_rounded),
                onPressed: _logout,
              ),
            ],
            bottom: const TabBar(
              labelColor: _adminTeal,
              unselectedLabelColor: Color(0xFF777777),
              indicatorColor: _adminTeal,
              tabs: [
                Tab(text: 'Products'),
                Tab(text: 'Users'),
              ],
            ),
          ),
          floatingActionButton: a.canAdd
              ? FloatingActionButton(
                  backgroundColor: _adminTeal,
                  foregroundColor: Colors.white,
                  onPressed: () => _showProductDialog(),
                  child: const Icon(Icons.add),
                )
              : null,
          body: TabBarView(children: [_productsTab(), _usersTab()]),
        ),
      ),
    );
  }

  Widget _productsTab() {
    if (_products.isEmpty) {
      return const Center(child: Text('No products yet'));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _products.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (c, i) {
        final p = _products[i];
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFF0EEEA)),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 3,
            ),
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: 48,
                height: 48,
                color: const Color(0xFFF3F0E9),
                child: ProductImage(imagePath: p.imagePath, fit: BoxFit.cover),
              ),
            ),
            title: Text(
              p.name,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              '${p.price.toStringAsFixed(0)} LYD',
              style: const TextStyle(
                color: _adminTeal,
                fontWeight: FontWeight.w600,
              ),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (a.canEdit)
                  IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    color: const Color(0xFF505456),
                    onPressed: () => _showProductDialog(product: p),
                  ),
                if (a.canDelete)
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () async {
                      if (await _confirm('هل تريد حذف "${p.name}"؟')) {
                        await _db.deleteProduct(p.id!);
                        _load();
                      }
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _usersTab() {
    if (_users.isEmpty) {
      return const Center(child: Text('No users yet'));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _users.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (c, i) {
        final u = _users[i];
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFF0EEEA)),
          ),
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: Color(0xFFF7F7FC),
              child: Icon(
                Icons.person_outline_rounded,
                color: Color(0xFF0F0F12),
              ),
            ),
            title: Text(u['name'] as String),
            subtitle: Text(u['email'] as String),
            trailing: a.canDelete
                ? IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () async {
                      if (await _confirm(
                        'هل تريد حذف المستخدم "${u['name']}"؟',
                      )) {
                        await _db.deleteUser(u['id'] as int);
                        _load();
                      }
                    },
                  )
                : null,
          ),
        );
      },
    );
  }
}
