import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'app_config.dart';
import 'app_theme.dart';
import 'order_service.dart';

class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  bool tomorrow = false;
  String filter = 'all';
  late Stream<QuerySnap> stream;

  @override
  void initState() {
    super.initState();
    stream = _makeStream();
  }

  Stream<QuerySnap> _makeStream() {
    final key = tomorrow ? AppDate.tomorrow() : AppDate.today();
    return FirebaseFirestore.instance
        .collection('orders')
        .where('orderDate', isEqualTo: key)
        .snapshots();
  }

  int _rank(String s) {
    switch (s) {
      case OrderStatus.pending:
        return 0;
      case OrderStatus.preparing:
        return 1;
      case OrderStatus.ready:
        return 2;
      case OrderStatus.received:
        return 3;
      default:
        return 4;
    }
  }

  Future<void> _run(Future<void> Function() action, String okMsg) async {
    try {
      await action();
      if (mounted) showAppSnack(context, okMsg);
    } catch (e) {
      if (mounted) showAppSnack(context, cleanError(e), error: true);
    }
  }

  Future<void> _confirmCancel(String orderId, Map<String, dynamic> data) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Cancel order #${data['token']}?'),
        content: const Text('The student will see this order as cancelled and the stock will be released.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cancel Order', style: TextStyle(color: AppTheme.danger)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _run(() => OrderService.cancelOrder(orderId, byAdmin: true), 'Order cancelled');
  }

  Widget _dayChip(String label, bool selected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppTheme.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: selected ? Colors.white : AppTheme.muted,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _filterChip(String label, String value, int count) {
    final selected = filter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text('$label ($count)'),
        selected: selected,
        selectedColor: AppTheme.primary,
        labelStyle: TextStyle(
          color: selected ? Colors.white : AppTheme.ink,
          fontWeight: FontWeight.w600,
        ),
        onSelected: (_) => setState(() => filter = value),
      ),
    );
  }

  Widget _statCard(String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: AppTheme.card(),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.primary.withAlpha(30),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppTheme.primaryDark),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                  Text(label, style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnap>(
      stream: stream,
      builder: (context, snap) {
        if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());

        final all = snap.data!.docs.toList();
        int count(String s) => all.where((d) => d.data()['status'] == s).length;
        final live = all.where((d) => d.data()['status'] != OrderStatus.cancelled).toList();
        final revenue = live.fold<int>(0, (sum, d) => sum + asInt(d.data()['total']));

        final shown = filter == 'all'
            ? all
            : all.where((d) => d.data()['status'] == filter).toList();
        shown.sort((a, b) {
          final c = _rank((a.data()['status'] as String?) ?? '')
              .compareTo(_rank((b.data()['status'] as String?) ?? ''));
          if (c != 0) return c;
          return asInt(a.data()['token']).compareTo(asInt(b.data()['token']));
        });

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFE9DA),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        _dayChip('Today', !tomorrow, () {
                          setState(() {
                            tomorrow = false;
                            filter = 'all';
                            stream = _makeStream();
                          });
                        }),
                        _dayChip('Tomorrow (Pre-orders)', tomorrow, () {
                          setState(() {
                            tomorrow = true;
                            filter = 'all';
                            stream = _makeStream();
                          });
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _statCard('Orders', '${live.length}', Icons.receipt_long),
                      const SizedBox(width: 12),
                      _statCard('Revenue (Tk)', '$revenue', Icons.payments_outlined),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _filterChip('All', 'all', all.length),
                        _filterChip('Pending', OrderStatus.pending, count(OrderStatus.pending)),
                        _filterChip('Preparing', OrderStatus.preparing, count(OrderStatus.preparing)),
                        _filterChip('Ready', OrderStatus.ready, count(OrderStatus.ready)),
                        _filterChip('Collected', OrderStatus.received, count(OrderStatus.received)),
                        _filterChip('Cancelled', OrderStatus.cancelled, count(OrderStatus.cancelled)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: shown.isEmpty
                  ? EmptyState(
                      icon: Icons.inbox_outlined,
                      title: 'No orders here',
                      subtitle: tomorrow ? 'No pre-orders for tomorrow yet.' : 'New orders will appear here live.',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                      itemCount: shown.length,
                      itemBuilder: (context, i) {
                        final doc = shown[i];
                        return _AdminOrderCard(
                          data: doc.data(),
                          onStart: () => _run(
                            () => OrderService.advance(doc.id, OrderStatus.pending, OrderStatus.preparing),
                            'Preparing started',
                          ),
                          onReady: () => _run(
                            () => OrderService.advance(doc.id, OrderStatus.preparing, OrderStatus.ready),
                            'Marked as ready',
                          ),
                          onCancel: () => _confirmCancel(doc.id, doc.data()),
                          onGoDeliver: () => NavState.adminTab.value = 1,
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _AdminOrderCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final VoidCallback onStart;
  final VoidCallback onReady;
  final VoidCallback onCancel;
  final VoidCallback onGoDeliver;

  const _AdminOrderCard({
    required this.data,
    required this.onStart,
    required this.onReady,
    required this.onCancel,
    required this.onGoDeliver,
  });

  @override
  Widget build(BuildContext context) {
    final status = (data['status'] as String?) ?? OrderStatus.pending;
    final items = ((data['items'] as List?) ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final pickupAt = (data['pickupAt'] as Timestamp?)?.toDate();
    final isToday = data['orderDate'] == AppDate.today();

    final buttons = <Widget>[];
    if (isToday) {
      if (status == OrderStatus.pending) {
        buttons.add(ElevatedButton.icon(
          onPressed: onStart,
          icon: const Icon(Icons.local_fire_department, size: 18),
          label: const Text('Start Preparing'),
          style: AppTheme.primaryButton(radius: 12).copyWith(
            padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
          ),
        ));
      }
      if (status == OrderStatus.preparing) {
        buttons.add(ElevatedButton.icon(
          onPressed: onReady,
          icon: const Icon(Icons.check, size: 18),
          label: const Text('Mark Ready'),
          style: AppTheme.primaryButton(radius: 12).copyWith(
            backgroundColor: const WidgetStatePropertyAll(AppTheme.success),
            padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
          ),
        ));
      }
      if (status == OrderStatus.ready) {
        buttons.add(ElevatedButton.icon(
          onPressed: onGoDeliver,
          icon: const Icon(Icons.qr_code_scanner, size: 18),
          label: const Text('Deliver'),
          style: AppTheme.primaryButton(radius: 12).copyWith(
            padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
          ),
        ));
      }
    }
    if (status == OrderStatus.pending || status == OrderStatus.preparing || status == OrderStatus.ready) {
      buttons.add(OutlinedButton(
        onPressed: onCancel,
        style: OutlinedButton.styleFrom(foregroundColor: AppTheme.danger),
        child: const Text('Cancel'),
      ));
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  gradient: AppTheme.heroGradient,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '#${data['token'] ?? '-'}',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (data['name'] as String?) ?? '',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    Text(
                      'ID: ${data['studentId'] ?? ''}',
                      style: const TextStyle(color: AppTheme.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              StatusChip(status),
            ],
          ),
          const SizedBox(height: 10),
          ...items.map(
            (i) => Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text('${i['qty']} x ${i['name']}'),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.access_time, size: 16, color: AppTheme.primary),
              const SizedBox(width: 6),
              Text(
                pickupAt == null ? '-' : AppDate.time(pickupAt),
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              if (data['isPreorder'] == true) ...[
                const SizedBox(width: 8),
                const Text('Pre-order', style: TextStyle(color: AppTheme.muted, fontSize: 12)),
              ],
              const Spacer(),
              Text(
                'Tk ${data['total'] ?? 0}',
                style: const TextStyle(fontWeight: FontWeight.w900, color: AppTheme.primaryDark),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: PaymentChip(
              method: (data['paymentMethod'] as String?) ?? PaymentMethod.cash,
              status: (data['paymentStatus'] as String?) ?? PaymentStatus.due,
            ),
          ),
          if (buttons.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 6, children: buttons),
          ],
        ],
      ),
    );
  }
}