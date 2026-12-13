import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'app_config.dart';
import 'app_theme.dart';
import 'cart_service.dart';
import 'cart_screen.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  final cart = CartService.instance;
  String query = '';
  String firstName = '';
  late final Stream<QuerySnap> menuStream;
  late final Stream<QuerySnap> myOrdersStream;
  late Stream<QuerySnap> stockStream;
  late Stream<DocumentSnapshot<Map<String, dynamic>>> limitStream;

  @override
  void initState() {
    super.initState();
    final db = FirebaseFirestore.instance;
    menuStream = db.collection('menu').snapshots();
    stockStream = _makeStockStream();
    limitStream = _makeLimitStream();
    myOrdersStream = db
        .collection('orders')
        .where('uid', isEqualTo: FirebaseAuth.instance.currentUser!.uid)
        .snapshots();
    _loadName();
  }

  Stream<QuerySnap> _makeStockStream() {
    return FirebaseFirestore.instance
        .collection('daily_stock')
        .where('date', isEqualTo: cart.dateKey)
        .snapshots();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> _makeLimitStream() {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return FirebaseFirestore.instance
        .collection('student_daily')
        .doc('${cart.dateKey}_$uid')
        .snapshots();
  }

  Future<void> _loadName() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final snap = await FirebaseFirestore.instance.collection('users').doc(uid).get();
    final full = (snap.data()?['name'] as String?) ?? '';
    if (!mounted) return;
    setState(() => firstName = full.trim().split(' ').first);
  }

  Future<void> _switchDay(bool preorder) async {
    if (cart.preorder == preorder) return;
    if (cart.items.isNotEmpty) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Switch day?'),
          content: const Text('Your current cart will be cleared.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Switch')),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    cart.setPreorder(preorder);
    setState(() {
      stockStream = _makeStockStream();
      limitStream = _makeLimitStream();
    });
  }

  void _addToCart(String id, String name, int price, int remaining, int myLeft) {
    if (cart.qtyOf(id) >= myLeft) {
      showAppSnack(
        context,
        'Max ${AppConfig.maxPerStudent} per student per day',
        error: true,
      );
      return;
    }
    if (cart.qtyOf(id) >= remaining) {
      showAppSnack(context, 'Only $remaining left', error: true);
      return;
    }
    cart.add(id, name, price);
  }

  void _showReviews(String itemId, String name) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ReviewsSheet(itemId: itemId, name: name),
    );
  }

  Widget _header() {
    final open = AppConfig.isOpenNow();
    return GradientHeader(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      firstName.isEmpty ? 'Hello!' : 'Hello, $firstName',
                      style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      AppConfig.cafeteriaName,
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(45),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.circle, size: 10, color: open ? const Color(0xFF7CFFB0) : const Color(0xFFFFB3B3)),
                    const SizedBox(width: 6),
                    Text(
                      open ? 'Open' : 'Closed',
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
            child: TextField(
              onChanged: (v) => setState(() => query = v.trim().toLowerCase()),
              decoration: const InputDecoration(
                hintText: 'Search food...',
                prefixIcon: Icon(Icons.search),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(50),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                _dayChip('Today', !cart.preorder, () => _switchDay(false)),
                _dayChip('Tomorrow • Pre-order', cart.preorder, () => _switchDay(true)),
              ],
            ),
          ),
          if (cart.preorder) ...[
            const SizedBox(height: 8),
            const Text(
              'Pre-order for tomorrow. You will choose a pickup time at checkout.',
              style: TextStyle(color: Colors.white, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  Widget _dayChip(String label, bool selected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: selected ? AppTheme.primaryDark : Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body() {
    return StreamBuilder<QuerySnap>(
      stream: menuStream,
      builder: (context, menuSnap) {
        if (menuSnap.hasError) return Center(child: Text('Error: ${menuSnap.error}'));
        if (!menuSnap.hasData) return const Center(child: CircularProgressIndicator());

        return StreamBuilder<QuerySnap>(
          stream: stockStream,
          builder: (context, stockSnap) {
            if (stockSnap.hasError) return Center(child: Text('Error: ${stockSnap.error}'));
            if (!stockSnap.hasData) return const Center(child: CircularProgressIndicator());

            final ordered = <String, int>{};
            for (final d in stockSnap.data!.docs) {
              ordered[d.data()['itemId'] as String] = asInt(d.data()['ordered']);
            }
            final docs = menuSnap.data!.docs.where((d) => d.data()['name'] != null).toList();

            if (docs.isEmpty) {
              return const EmptyState(
                icon: Icons.restaurant_menu,
                title: 'Menu is empty',
                subtitle: 'The cafeteria will add items soon.',
              );
            }

            return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: limitStream,
              builder: (context, limitSnap) {
                if (limitSnap.hasError) return Center(child: Text('Error: ${limitSnap.error}'));
                if (!limitSnap.hasData) return const Center(child: CircularProgressIndicator());

                final mine = <String, int>{};
                final raw = limitSnap.data!.data()?['items'];
                if (raw is Map) {
                  raw.forEach((k, v) => mine[k.toString()] = asInt(v));
                }

                return ListenableBuilder(
                  listenable: cart,
                  builder: (context, _) {
                    return TabBarView(
                      children: AppConfig.categories
                          .map((cat) => _categoryList(cat, docs, ordered, mine))
                          .toList(),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _categoryList(String cat, List<DocSnap> docs, Map<String, int> ordered, Map<String, int> mine) {
    final list = docs.where((d) {
      final m = d.data();
      final itemCat = (m['category'] as String?) ?? 'snacks';
      final name = (m['name'] as String).toLowerCase();
      return itemCat == cat && (query.isEmpty || name.contains(query));
    }).toList();

    list.sort((a, b) => (a.data()['name'] as String).compareTo(b.data()['name'] as String));

    if (list.isEmpty) {
      return EmptyState(
        icon: Icons.search_off,
        title: query.isEmpty ? 'Nothing here yet' : 'No match found',
        subtitle: query.isEmpty
            ? 'No items in ${AppConfig.categoryLabels[cat]} right now.'
            : 'Try a different name.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
      itemCount: list.length,
      itemBuilder: (context, i) => _itemCard(list[i], ordered, mine),
    );
  }

  Widget _itemCard(DocSnap doc, Map<String, int> ordered, Map<String, int> mine) {
    final m = doc.data();
    final id = doc.id;
    final name = m['name'] as String;
    final price = asInt(m['price']);
    final category = (m['category'] as String?) ?? 'snacks';
    final limit = m['dailyLimit'] == null ? AppConfig.defaultDailyLimit : asInt(m['dailyLimit']);
    final available = m['available'] != false;
    final remaining = limit - (ordered[id] ?? 0);
    final soldOut = remaining <= 0;
    final myCount = mine[id] ?? 0;
    final myLeft = AppConfig.maxPerStudent - myCount;
    final baseOrderable = available && !soldOut;
    final limitReached = baseOrderable && myLeft <= 0;
    final canOrder = baseOrderable && !limitReached;
    final qty = cart.qtyOf(id);
    final ratingCount = asInt(m['ratingCount']);
    final avg = ratingCount == 0 ? 0.0 : asInt(m['ratingSum']) / ratingCount;

    String stockText = '';
    Color stockColor = AppTheme.success;
    if (!available) {
      stockText = 'Unavailable';
      stockColor = AppTheme.muted;
    } else if (soldOut) {
      stockText = 'Sold out';
      stockColor = AppTheme.danger;
    } else if (limitReached) {
      stockText = 'Limit reached';
      stockColor = const Color(0xFFE67E22);
    } else if (remaining <= 10) {
      stockText = 'Only $remaining left';
      stockColor = const Color(0xFFE67E22);
    } else {
      stockText = '$remaining left';
      stockColor = AppTheme.success;
    }

    Widget action;
    if (!canOrder) {
      action = const SizedBox.shrink();
    } else if (qty == 0) {
      action = ElevatedButton(
        onPressed: () => _addToCart(id, name, price, remaining, myLeft),
        style: AppTheme.primaryButton(radius: 12).copyWith(
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 18, vertical: 10)),
        ),
        child: const Text('ADD'),
      );
    } else {
      action = Container(
        decoration: BoxDecoration(
          color: AppTheme.primary.withAlpha(28),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.remove, color: AppTheme.primaryDark),
              onPressed: () => cart.remove(id),
            ),
            Text('$qty', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.add, color: AppTheme.primaryDark),
              onPressed: () => _addToCart(id, name, price, remaining, myLeft),
            ),
          ],
        ),
      );
    }

    return Opacity(
      opacity: canOrder ? 1 : 0.55,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: AppTheme.card(),
        child: Row(
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppTheme.primary.withAlpha(40), AppTheme.amber.withAlpha(60)],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(AppTheme.categoryIcon(category), color: AppTheme.primaryDark, size: 30),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.ink),
                  ),
                  const SizedBox(height: 4),
                  InkWell(
                    onTap: ratingCount == 0 ? null : () => _showReviews(id, name),
                    child: ratingCount == 0
                        ? const Text('No ratings yet', style: TextStyle(color: AppTheme.muted, fontSize: 12))
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.star_rounded, color: AppTheme.amber, size: 17),
                              const SizedBox(width: 3),
                              Text(
                                '${avg.toStringAsFixed(1)} ($ratingCount)',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        'Tk $price',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.primaryDark),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: stockColor.withAlpha(30),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          stockText,
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: stockColor),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    myCount > 0
                        ? 'Max ${AppConfig.maxPerStudent} per student • you ordered $myCount'
                        : 'Max ${AppConfig.maxPerStudent} per student',
                    style: const TextStyle(color: AppTheme.muted, fontSize: 11),
                  ),
                ],
              ),
            ),
            action,
          ],
        ),
      ),
    );
  }

  Widget _cartBar() {
    return ListenableBuilder(
      listenable: cart,
      builder: (context, _) {
        if (cart.totalItems == 0) return const SizedBox.shrink();
        return Positioned(
          left: 16,
          right: 16,
          bottom: 14,
          child: GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CartScreen()),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                gradient: AppTheme.heroGradient,
                borderRadius: BorderRadius.circular(18),
                boxShadow: const [
                  BoxShadow(color: Color(0x40E8491D), blurRadius: 16, offset: Offset(0, 8)),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(60),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${cart.totalItems}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'View Cart',
                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  Text(
                    'Tk ${cart.totalPrice}',
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 16),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: AppConfig.categories.length,
      initialIndex: AppConfig.currentMealIndex(),
      child: Scaffold(
        backgroundColor: AppTheme.bg,
        body: Stack(
          children: [
            Column(
              children: [
                ListenableBuilder(listenable: cart, builder: (context, _) => _header()),
                _ReadyBanner(stream: myOrdersStream),
                const TabBar(
                  labelColor: AppTheme.primaryDark,
                  unselectedLabelColor: AppTheme.muted,
                  indicatorColor: AppTheme.primary,
                  labelStyle: TextStyle(fontWeight: FontWeight.bold),
                  tabs: [Tab(text: 'Breakfast'), Tab(text: 'Lunch'), Tab(text: 'Snacks')],
                ),
                Expanded(child: _body()),
              ],
            ),
            _cartBar(),
          ],
        ),
      ),
    );
  }
}

class _ReadyBanner extends StatelessWidget {
  final Stream<QuerySnap> stream;
  const _ReadyBanner({required this.stream});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnap>(
      stream: stream,
      builder: (context, snap) {
        if (!snap.hasData) return const SizedBox.shrink();
        final ready = snap.data!.docs.where((d) => d.data()['status'] == OrderStatus.ready).toList();
        if (ready.isEmpty) return const SizedBox.shrink();
        final tokens = ready.map((d) => '#${d.data()['token']}').join(', ');
        return GestureDetector(
          onTap: () => NavState.studentTab.value = 1,
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.success,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(Icons.notifications_active, color: Colors.white),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Order $tokens is READY! Tap to show your pickup QR.',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ReviewsSheet extends StatelessWidget {
  final String itemId;
  final String name;
  const _ReviewsSheet({required this.itemId, required this.name});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.7),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4,
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: Colors.black12,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          Text(
            '$name • Reviews',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Flexible(
            child: StreamBuilder<QuerySnap>(
              stream: FirebaseFirestore.instance
                  .collection('reviews')
                  .where('itemId', isEqualTo: itemId)
                  .snapshots(),
              builder: (context, snap) {
                if (!snap.hasData) {
                  return const Padding(
                    padding: EdgeInsets.all(30),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final docs = snap.data!.docs.toList();
                if (docs.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(30),
                    child: Center(child: Text('No reviews yet')),
                  );
                }
                docs.sort((a, b) => AppDate.newestFirst(a.data()['createdAt'], b.data()['createdAt']));

                return ListView.separated(
                  shrinkWrap: true,
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const Divider(),
                  itemBuilder: (context, i) {
                    final r = docs[i].data();
                    final student = (r['studentName'] as String?) ?? 'Student';
                    final comment = (r['comment'] as String?) ?? '';
                    final ts = r['createdAt'];
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          backgroundColor: AppTheme.primary.withAlpha(40),
                          child: Text(
                            student.isEmpty ? '?' : student[0].toUpperCase(),
                            style: const TextStyle(color: AppTheme.primaryDark, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(student, style: const TextStyle(fontWeight: FontWeight.bold)),
                                  ),
                                  if (ts is Timestamp)
                                    Text(
                                      AppDate.shortDate(ts.toDate()),
                                      style: const TextStyle(color: AppTheme.muted, fontSize: 12),
                                    ),
                                ],
                              ),
                              StarRating(rating: asInt(r['rating']), size: 16),
                              if (comment.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(comment),
                              ],
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}