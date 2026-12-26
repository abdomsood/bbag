import 'package:flutter/material.dart';

import '../db/database.dart';
import '../models.dart';
import 'cart_screen.dart';
import 'login_screen.dart';

const _teal = Color(0xFF79C6C8);
const _cream = Color(0xFFF4E8D2);
const _ink = Color(0xFF171819);

class HomeScreen extends StatefulWidget {
  final AppUser? user;
  const HomeScreen({super.key, required this.user});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _db = DatabaseHelper.instance;
  final _searchController = TextEditingController();
  final _shopKey = GlobalKey();
  List<Product> _products = [];
  final Set<int> _favorites = {};
  int _cartCount = 0;
  int _tab = 0;
  String _category = 'All';
  String _search = '';

  static const _categories = {
    'All': null,
    'Luggage': 'luggage',
    'Backpacks': 'backpack',
    'Handbags': 'bag',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final products = await _db.getProducts();
    final count = widget.user == null
        ? 0
        : await _db.cartCount(widget.user!.id);
    final favorites = widget.user == null
        ? <int>[]
        : await _db.getFavorites(widget.user!.id);
    if (!mounted) return;
    setState(() {
      _products = products;
      _cartCount = count;
      _favorites
        ..clear()
        ..addAll(favorites);
    });
  }

  List<Product> get _visibleProducts => _products.where((product) {
    final categoryKey = _categories[_category];
    final matchesCategory = categoryKey == null || product.icon == categoryKey;
    final matchesSearch = product.name.toLowerCase().contains(
      _search.toLowerCase(),
    );
    return matchesCategory && matchesSearch;
  }).toList();

  Future<void> _openCart() async {
    final user = widget.user;
    if (user == null) {
      _message('Sign in to view your cart');
      return;
    }
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => CartScreen(user: user)));
    _load();
  }

  Future<void> _order(Product product) async {
    final user = widget.user;
    if (user == null) {
      _message('Sign in to add items to your cart');
      return;
    }
    await _db.addToCart(user.id, product.id!);
    if (!mounted) return;
    setState(() => _cartCount++);
    _message('${product.name} added to cart');
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );
  }

  void _selectTab(int index) {
    setState(() => _tab = index);
    if (index == 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = _shopKey.currentContext;
        if (target != null) {
          Scrollable.ensureVisible(
            target,
            duration: const Duration(milliseconds: 350),
          );
        }
      });
    }
  }

  Future<void> _toggleFavorite(Product product) async {
    final productId = product.id!;
    final isFavorite = !_favorites.contains(productId);
    setState(() {
      if (isFavorite) {
        _favorites.add(productId);
      } else {
        _favorites.remove(productId);
      }
    });
    final user = widget.user;
    if (user != null) {
      try {
        await _db.setFavorite(user.id, productId, isFavorite);
      } catch (error) {
        if (!mounted) return;
        setState(() {
          if (isFavorite) {
            _favorites.remove(productId);
          } else {
            _favorites.add(productId);
          }
        });
        _message('Could not update wishlist: $error');
        return;
      }
    }
    if (mounted) {
      _message(isFavorite ? 'Added to wishlist' : 'Removed from wishlist');
    }
  }

  Future<void> _showFilters() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Filter collections',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: _categories.keys.map((category) {
                  return ChoiceChip(
                    label: Text(category),
                    selected: _category == category,
                    onSelected: (_) {
                      setState(() => _category = category);
                      Navigator.of(sheetContext).pop();
                    },
                    selectedColor: const Color(0xFFE3F3F0),
                    side: const BorderSide(color: _teal),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: Scaffold(
      backgroundColor: const Color(0xFFFBFAF8),
      body: SafeArea(
        bottom: false,
        child: switch (_tab) {
          2 => _wishlist(),
          3 => _profile(),
          _ => _storefront(),
        },
      ),
      bottomNavigationBar: _bottomNavigation(),
    ),
  );

  Widget _storefront() => Stack(
    children: [
      Positioned.fill(
        child: Opacity(
          opacity: 0.12,
          child: ProductImage(
            imagePath: 'images/suitcase_no_bg.png',
            fit: BoxFit.cover,
          ),
        ),
      ),
      CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _header()),
          if (_tab == 0) ...[
            SliverToBoxAdapter(child: _hero()),
            SliverToBoxAdapter(child: _deliveryNote()),
          ],
          SliverToBoxAdapter(
            key: _shopKey,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Explore Collections',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _showFilters,
                    icon: const Icon(Icons.tune_rounded),
                    color: _teal,
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(child: _categorySelector()),
          if (_visibleProducts.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: Text('No products found')),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.68,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) => _productCard(_visibleProducts[index]),
                  childCount: _visibleProducts.length,
                ),
              ),
            ),
        ],
      ),
    ],
  );

  Widget _header() => Padding(
    padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
    child: Column(
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'LUMI',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                ),
              ),
            ),
            IconButton(
              onPressed: _openCart,
              icon: Badge(
                isLabelVisible: _cartCount > 0,
                label: Text('$_cartCount'),
                backgroundColor: _teal,
                child: const Icon(Icons.shopping_bag_outlined, size: 23),
              ),
            ),
            IconButton(
              tooltip: 'Profile',
              onPressed: () => _selectTab(3),
              icon: const Icon(Icons.menu_rounded, size: 25),
            ),
          ],
        ),
        const Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: EdgeInsets.only(top: 0, bottom: 12),
            child: Text(
              'Discover your next adventure',
              style: TextStyle(
                color: Color(0xFF858585),
                letterSpacing: 1.1,
                fontSize: 11,
              ),
            ),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 48,
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _search = value),
                  decoration: InputDecoration(
                    hintText: 'Search bags...',
                    prefixIcon: const Icon(Icons.search, color: _teal),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: EdgeInsets.zero,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: const BorderSide(color: Color(0xFFEDEAE5)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: const BorderSide(color: _teal),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Container(
              height: 48,
              width: 48,
              decoration: BoxDecoration(
                color: _cream,
                borderRadius: BorderRadius.circular(16),
              ),
              child: IconButton(
                tooltip: 'Filter collections',
                onPressed: _showFilters,
                icon: const Icon(Icons.tune_rounded, color: _ink),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _hero() => Container(
    margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
    height: 250,
    decoration: BoxDecoration(
      color: const Color(0xFFEAF5F2),
      borderRadius: BorderRadius.circular(28),
    ),
    clipBehavior: Clip.antiAlias,
    child: Stack(
      children: [
        Positioned(
          right: 0,
          top: 0,
          bottom: 0,
          width: 235,
          child: ProductImage(
            imagePath: 'images/suitcase_no_bg.png',
            fit: BoxFit.contain,
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    const Color(0xFFEAF5F2).withValues(alpha: 0.96),
                    const Color(0xFFEAF5F2).withValues(alpha: 0.82),
                    const Color(0xFFEAF5F2).withValues(alpha: 0.08),
                  ],
                  stops: const [0, 0.58, 1],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 18,
          top: 36,
          width: 170,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'LUMI TRAVEL',
                style: TextStyle(
                  color: _teal,
                  fontSize: 10,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Pack light.\nTravel beautifully.',
                style: TextStyle(
                  fontSize: 23,
                  height: 1.12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () => _selectTab(1),
                icon: const Icon(Icons.arrow_forward, size: 16),
                label: const Text('Shop bags'),
                style: FilledButton.styleFrom(
                  backgroundColor: _teal,
                  foregroundColor: _ink,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _deliveryNote() => Padding(
    padding: const EdgeInsets.fromLTRB(18, 4, 18, 8),
    child: Column(
      children: [
        const Text(
          'Fast Delivery, Made Simple',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 5),
        const Text(
          'Your order in 3 easy steps',
          style: TextStyle(color: Color(0xFF888888), fontSize: 12),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: _StepLabel(
                icon: Icons.login,
                label: 'Sign in',
                onTap: widget.user == null
                    ? () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (_) => const LoginScreen(),
                          ),
                        );
                      }
                    : null,
              ),
            ),
            Icon(Icons.more_horiz, color: _teal),
            Expanded(
              child: _StepLabel(
                icon: Icons.luggage_outlined,
                label: 'Choose a bag',
                onTap: () => _selectTab(1),
              ),
            ),
            Icon(Icons.more_horiz, color: _teal),
            Expanded(
              child: _StepLabel(
                icon: Icons.local_shipping_outlined,
                label: 'Delivery',
                onTap: _openCart,
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _categorySelector() => SizedBox(
    height: 44,
    child: ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      scrollDirection: Axis.horizontal,
      children: _categories.keys.map((category) {
        final selected = _category == category;
        return Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(
            label: Text(category),
            selected: selected,
            onSelected: (_) => setState(() => _category = category),
            selectedColor: const Color(0xFFE3F3F0),
            backgroundColor: Colors.white,
            side: BorderSide(color: selected ? _teal : const Color(0xFFEDEAE5)),
            labelStyle: TextStyle(
              color: selected ? const Color(0xFF327F81) : _ink,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
      }).toList(),
    ),
  );

  Widget _productCard(Product product) => Container(
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFF0EEEA)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Stack(
            children: [
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F0E9),
                  borderRadius: BorderRadius.circular(15),
                ),
                clipBehavior: Clip.antiAlias,
                child: ProductImage(
                  imagePath: product.imagePath,
                  fit: BoxFit.cover,
                ),
              ),
              Positioned(
                right: 7,
                top: 7,
                child: Material(
                  color: Colors.white,
                  shape: const CircleBorder(),
                  child: IconButton(
                    tooltip: _favorites.contains(product.id)
                        ? 'Remove from wishlist'
                        : 'Add to wishlist',
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints.tightFor(
                      width: 34,
                      height: 34,
                    ),
                    onPressed: () => _toggleFavorite(product),
                    icon: Icon(
                      _favorites.contains(product.id)
                          ? Icons.favorite
                          : Icons.favorite_border,
                      size: 17,
                      color: _teal,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          product.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Text(
                '${product.price.toStringAsFixed(0)} LYD',
                maxLines: 1,
                style: const TextStyle(
                  color: _teal,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              _categoryLabel(product.icon),
              style: const TextStyle(color: Color(0xFF777777), fontSize: 10),
            ),
          ],
        ),
        const SizedBox(height: 7),
        SizedBox(
          width: double.infinity,
          height: 34,
          child: OutlinedButton(
            onPressed: () => _order(product),
            style: OutlinedButton.styleFrom(
              foregroundColor: _ink,
              side: const BorderSide(color: Color(0xFFE8E5DF)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: EdgeInsets.zero,
            ),
            child: const Text(
              'Add to cart',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    ),
  );

  String _categoryLabel(String icon) {
    switch (icon) {
      case 'backpack':
        return 'BACKPACK';
      case 'work':
        return 'WORK';
      case 'bag':
        return 'HANDBAG';
      default:
        return 'LUGGAGE';
    }
  }

  Widget _wishlist() {
    final products = _products
        .where((product) => _favorites.contains(product.id))
        .toList();
    return products.isEmpty
        ? const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.favorite_border, size: 42, color: _teal),
                SizedBox(height: 12),
                Text(
                  'Your wishlist is empty',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                SizedBox(height: 4),
                Text(
                  'Tap the heart on a bag to save it here.',
                  style: TextStyle(color: Color(0xFF777777), fontSize: 12),
                ),
              ],
            ),
          )
        : CustomScrollView(
            slivers: [
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(18, 26, 18, 16),
                  child: Center(
                    child: Text(
                      'Wishlist',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.68,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => _productCard(products[index]),
                    childCount: products.length,
                  ),
                ),
              ),
            ],
          );
  }

  Widget _profile() => ListView(
    padding: const EdgeInsets.fromLTRB(18, 26, 18, 28),
    children: [
      const Center(
        child: Text(
          'Profile',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
      ),
      const SizedBox(height: 24),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFF0EEEA)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 25,
              backgroundColor: _teal,
              child: Text(
                widget.user?.name.isNotEmpty == true
                    ? widget.user!.name[0].toUpperCase()
                    : 'G',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.user?.name ?? 'Guest',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    widget.user?.email ?? 'Sign in to save your orders',
                    style: const TextStyle(
                      color: Color(0xFF777777),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      if (widget.user == null)
        FilledButton(
          onPressed: () => Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const LoginScreen()),
          ),
          style: FilledButton.styleFrom(
            backgroundColor: _ink,
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
          child: const Text('Sign in or Register'),
        )
      else
        _profileRow(
          Icons.shopping_bag_outlined,
          'My orders',
          'Track your purchases',
          () => _openCart(),
        ),
      const SizedBox(height: 10),
      _profileRow(
        Icons.favorite_border,
        'Wishlist',
        'Saved pieces',
        () => _selectTab(2),
      ),
      const SizedBox(height: 10),
      _profileRow(
        Icons.help_outline,
        'Help & support',
        'We are here to help',
        _showHelp,
      ),
      if (widget.user != null) ...[
        const SizedBox(height: 10),
        _profileRow(Icons.logout, 'Sign out', '', () {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const LoginScreen()),
          );
        }),
      ],
    ],
  );

  Future<void> _showHelp() => showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Help & support'),
      content: const Text(
        'For help with a purchase, open My orders from your profile. '
        'You can review your cart and update quantities before placing an order.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Got it'),
        ),
      ],
    ),
  );

  Widget _profileRow(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    child: ListTile(
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      leading: CircleAvatar(
        backgroundColor: const Color(0xFFF6F0E5),
        child: Icon(icon, size: 19, color: _teal),
      ),
      title: Text(
        title,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      subtitle: subtitle.isEmpty
          ? null
          : Text(
              subtitle,
              style: const TextStyle(fontSize: 11, color: Color(0xFF888888)),
            ),
      trailing: const Icon(
        Icons.chevron_right,
        size: 19,
        color: Colors.black54,
      ),
    ),
  );

  Widget _bottomNavigation() => SafeArea(
    top: false,
    child: Container(
      margin: const EdgeInsets.fromLTRB(14, 4, 14, 10),
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _navItem(Icons.home_outlined, 'Home', 0),
          _navItem(Icons.grid_view_rounded, 'Shop', 1),
          _navItem(Icons.favorite_border, 'Wishlist', 2),
          _navItem(Icons.person_outline, 'Profile', 3),
        ],
      ),
    ),
  );

  Widget _navItem(IconData icon, String label, int index) {
    final selected = _tab == index;
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () => _selectTab(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFE8F5F2) : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            Icon(icon, size: 19, color: selected ? _teal : _ink),
            if (selected) ...[
              const SizedBox(width: 5),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StepLabel extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  const _StepLabel({required this.icon, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(8),
    child: Column(
      children: [
        Icon(icon, color: _teal, size: 18),
        const SizedBox(height: 5),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w600),
        ),
      ],
    ),
  );
}
