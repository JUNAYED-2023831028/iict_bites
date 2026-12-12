import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'app_config.dart';
import 'app_theme.dart';
import 'order_service.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  late final Stream<QuerySnap> stream;

  @override
  void initState() {
    super.initState();
    stream = FirebaseFirestore.instance
        .collection('orders')
        .where('uid', isEqualTo: FirebaseAuth.instance.currentUser!.uid)
        .snapshots();
  }

  Widget _list(List<DocSnap> docs, String emptyTitle, String emptySub) {
    if (docs.isEmpty) {
      return EmptyState(icon: Icons.receipt_long_outlined, title: emptyTitle, subtitle: emptySub);
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: docs.length,
      itemBuilder: (context, i) {
        return _OrderCard(
          key: ValueKey(docs[i].id),
          orderId: docs[i].id,
          data: docs[i].data(),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppTheme.bg,
        appBar: AppTheme.appBar(
          'My Orders',
          bottom: const TabBar(
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: [Tab(text: 'Active'), Tab(text: 'History')],
          ),
        ),
        body: StreamBuilder<QuerySnap>(
          stream: stream,
          builder: (context, snap) {
            if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());

            final docs = snap.data!.docs.toList();
            docs.sort((a, b) => AppDate.newestFirst(a.data()['createdAt'], b.data()['createdAt']));

            final active = docs.where((d) => OrderStatus.active.contains(d.data()['status'])).toList();
            final history = docs.where((d) => !OrderStatus.active.contains(d.data()['status'])).toList();

            return TabBarView(
              children: [
                _list(active, 'No active orders', 'Order something from the menu.'),
                _list(history, 'No past orders', 'Your completed orders will show here.'),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _OrderCard extends StatefulWidget {
  final String orderId;
  final Map<String, dynamic> data;

  const _OrderCard({super.key, required this.orderId, required this.data});

  @override
  State<_OrderCard> createState() => _OrderCardState();
}

class _OrderCardState extends State<_OrderCard> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final d = widget.data;
      if (d['status'] == OrderStatus.pending && d['orderDate'] == AppDate.today()) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _mmss(int s) => '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';

  List<Map<String, dynamic>> _items() {
    return ((widget.data['items'] as List?) ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<void> _cancel() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel order?'),
        content: const Text('The food will be released for other students.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cancel Order', style: TextStyle(color: AppTheme.danger)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await OrderService.cancelOrder(widget.orderId);
      if (mounted) showAppSnack(context, 'Order cancelled');
    } catch (e) {
      if (mounted) showAppSnack(context, cleanError(e), error: true);
    }
  }

  void _showQr() {
    final d = widget.data;
    final code = (d['pickupCode'] as String?) ?? '';
    final qrData = 'BITEQ|${widget.orderId}|$code';

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Pickup QR', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text('Token #${d['token']}', style: const TextStyle(color: AppTheme.muted)),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.primary.withAlpha(90), width: 2),
                ),
                child: QrImageView(data: qrData, size: 210),
              ),
              const SizedBox(height: 14),
              const Text('Pickup code', style: TextStyle(color: AppTheme.muted)),
              Text(
                code,
                style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: 8),
              ),
              const SizedBox(height: 8),
              const Text(
                'Show this to the cafeteria staff. Only you can see this QR.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.muted, fontSize: 12),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: AppTheme.primaryButton(),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _rate() {
    final items = _items();
    final ratings = <String, int>{};
    final controller = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Rate your food',
                        style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      ...items.map((item) {
                        final id = item['id'] as String;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  item['name'] as String,
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ),
                              StarRating(
                                rating: ratings[id] ?? 0,
                                size: 32,
                                onChanged: (v) => setSheet(() => ratings[id] = v),
                              ),
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 10),
                      TextField(
                        controller: controller,
                        maxLines: 3,
                        decoration: AppTheme.input('Write a review (optional)', Icons.rate_review_outlined),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: ratings.isEmpty
                            ? null
                            : () async {
                                try {
                                  await OrderService.submitReview(
                                    orderId: widget.orderId,
                                    items: items,
                                    ratings: ratings,
                                    comment: controller.text,
                                  );
                                  if (ctx.mounted) Navigator.pop(ctx);
                                  if (mounted) showAppSnack(context, 'Thanks for your feedback!');
                                } catch (e) {
                                  if (mounted) showAppSnack(context, cleanError(e), error: true);
                                }
                              },
                        style: AppTheme.primaryButton(),
                        child: const Text('SUBMIT'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _actions(String status, Map<String, dynamic> d) {
    final orderDate = (d['orderDate'] as String?) ?? '';
    final isFuture = orderDate.compareTo(AppDate.today()) > 0;

    switch (status) {
      case OrderStatus.pending:
        final left = OrderService.cancelSecondsLeft(d);
        if (OrderService.canStudentCancel(d)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Waiting for the cafeteria to start preparing.',
                style: TextStyle(color: AppTheme.muted, fontSize: 13),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _cancel,
                icon: const Icon(Icons.close, size: 18),
                label: Text(isFuture ? 'Cancel pre-order' : 'Cancel order (${_mmss(left)})'),
                style: OutlinedButton.styleFrom(foregroundColor: AppTheme.danger),
              ),
            ],
          );
        }
        return const Text(
          'Cancellation window closed. Waiting for the cafeteria.',
          style: TextStyle(color: AppTheme.muted, fontSize: 13),
        );

      case OrderStatus.preparing:
        return const Row(
          children: [
            Icon(Icons.local_fire_department, color: Color(0xFF3B82F6), size: 20),
            SizedBox(width: 8),
            Expanded(
              child: Text('Your food is being prepared.', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ],
        );

      case OrderStatus.ready:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Your order is ready! Show the QR at the counter.',
              style: TextStyle(color: AppTheme.success, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: _showQr,
              icon: const Icon(Icons.qr_code_2),
              label: const Text('SHOW PICKUP QR'),
              style: AppTheme.primaryButton().copyWith(
                backgroundColor: const WidgetStatePropertyAll(AppTheme.success),
              ),
            ),
          ],
        );

      case OrderStatus.received:
        final reviewed = d['reviewed'] == true;
        return Row(
          children: [
            const Icon(Icons.check_circle, color: AppTheme.success, size: 20),
            const SizedBox(width: 8),
            const Expanded(child: Text('Collected', style: TextStyle(fontWeight: FontWeight.w600))),
            if (reviewed)
              const Text('Thanks for rating!', style: TextStyle(color: AppTheme.muted, fontSize: 13))
            else
              OutlinedButton.icon(
                onPressed: _rate,
                icon: const Icon(Icons.star_rounded, color: AppTheme.amber),
                label: const Text('Rate Food'),
              ),
          ],
        );

      default:
        final by = d['cancelledBy'] == 'cafeteria' ? 'the cafeteria' : 'you';
        return Text('This order was cancelled by $by.', style: const TextStyle(color: AppTheme.muted));
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final status = (d['status'] as String?) ?? OrderStatus.pending;
    final items = _items();
    final pickupAt = (d['pickupAt'] as Timestamp?)?.toDate();
    final orderDate = (d['orderDate'] as String?) ?? '';
    final pickupLabel = [
      AppDate.dayLabel(orderDate),
      if (pickupAt != null) AppDate.time(pickupAt),
    ].where((s) => s.isNotEmpty).join(', ');
    final isReady = status == OrderStatus.ready;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.card(
        color: isReady ? const Color(0xFFEFFAF3) : Colors.white,
        border: isReady ? AppTheme.success : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  gradient: AppTheme.heroGradient,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '#${d['token'] ?? '-'}',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
              const SizedBox(width: 10),
              StatusChip(status),
              if (d['isPreorder'] == true) ...[
                const SizedBox(width: 6),
                const Icon(Icons.event_available, size: 18, color: AppTheme.muted),
              ],
              const Spacer(),
              Text(
                'Tk ${d['total'] ?? 0}',
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: AppTheme.primaryDark),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...items.map(
            (i) => Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text('${i['qty']} x ${i['name']}', style: const TextStyle(fontSize: 14)),
            ),
          ),
          if (pickupLabel.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.access_time, size: 16, color: AppTheme.primary),
                const SizedBox(width: 6),
                Text('Pickup: $pickupLabel', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: PaymentChip(
              method: (d['paymentMethod'] as String?) ?? PaymentMethod.cash,
              status: (d['paymentStatus'] as String?) ?? PaymentStatus.due,
            ),
          ),
          const Divider(height: 22),
          _actions(status, d),
        ],
      ),
    );
  }
}