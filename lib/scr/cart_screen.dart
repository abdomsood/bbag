import 'package:flutter/material.dart';

import '../db/database.dart';
import '../models.dart';

const _cartTeal = Color(0xFF79C6C8);
const _cartInk = Color(0xFF171819);

class CartScreen extends StatefulWidget {
  final AppUser user;
  const CartScreen({super.key, required this.user});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _db = DatabaseHelper.instance;
  List<CartItem> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await _db.getCart(widget.user.id);
    if (!mounted) return;
    setState(() => _items = items);
  }

  double get _total =>
      _items.fold(0, (sum, item) => sum + item.price * item.quantity);

  Future<void> _setQuantity(CartItem item, int quantity) async {
    await _db.setQuantity(item.id, quantity);
    await _load();
  }

  Future<void> _confirmOrder() async {
    await _db.clearCart(widget.user.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Your order has been placed!'),
        behavior: SnackBarBehavior.floating,
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: Scaffold(
      backgroundColor: const Color(0xFFFBFAF8),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFBFAF8),
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text(
          'My Cart',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
      ),
      body: _items.isEmpty
          ? const Center(
              child: Text(
                'Your cart is empty',
                style: TextStyle(color: Color(0xFF777777)),
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
                    itemCount: _items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) => _cartItem(_items[index]),
                  ),
                ),
                _summary(),
              ],
            ),
    ),
  );

  Widget _cartItem(CartItem item) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: const Color(0xFFF0EEEA)),
    ),
    child: Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Container(
            height: 82,
            width: 82,
            color: const Color(0xFFF3F0E9),
            child: ProductImage(imagePath: item.imagePath, fit: BoxFit.cover),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Travel collection',
                style: TextStyle(color: Color(0xFF858585), fontSize: 11),
              ),
              const SizedBox(height: 8),
              Text(
                '${item.price.toStringAsFixed(0)} LYD',
                style: const TextStyle(
                  color: _cartTeal,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 4),
        Column(
          children: [
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: () => _setQuantity(item, item.quantity - 1),
              icon: const Icon(Icons.remove_circle_outline, size: 19),
            ),
            Text(
              '${item.quantity}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: () => _setQuantity(item, item.quantity + 1),
              icon: const Icon(Icons.add_circle_outline, size: 19),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _summary() => Container(
    padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.06),
          blurRadius: 18,
          offset: const Offset(0, -4),
        ),
      ],
    ),
    child: SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _summaryRow('Subtotal', '${_total.toStringAsFixed(0)} LYD'),
          const SizedBox(height: 10),
          _summaryRow('Shipping', 'Free'),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              Text(
                '${_total.toStringAsFixed(0)} LYD',
                style: const TextStyle(
                  color: _cartTeal,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 52,
            width: double.infinity,
            child: FilledButton(
              onPressed: _confirmOrder,
              style: FilledButton.styleFrom(
                backgroundColor: _cartInk,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              child: const Text(
                'Place order',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _summaryRow(String label, String value) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(label, style: const TextStyle(color: Color(0xFF777777))),
      Text(
        value,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
      ),
    ],
  );
}
