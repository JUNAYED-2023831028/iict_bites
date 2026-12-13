import 'package:flutter/material.dart';
import 'app_config.dart';
import 'app_theme.dart';
import 'cart_service.dart';
import 'order_service.dart';
import 'bkash_payment_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  static const Color bkashPink = Color(0xFFE2136E);

  final cart = CartService.instance;
  bool placing = false;
  TimeOfDay? pickupTime;
  String method = PaymentMethod.cash;

  String _fmtTod(TimeOfDay t) => AppDate.time(DateTime(2000, 1, 1, t.hour, t.minute));

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: pickupTime ?? const TimeOfDay(hour: 12, minute: 30),
    );
    if (picked == null || !mounted) return;
    if (picked.hour < AppConfig.openHour || picked.hour >= AppConfig.closeHour) {
      showAppSnack(context, 'Choose a time between ${AppConfig.hoursText()}', error: true);
      return;
    }
    setState(() => pickupTime = picked);
  }

  Future<void> _place() async {
    DateTime pickupAt;

    if (cart.preorder) {
      if (pickupTime == null) {
        showAppSnack(context, 'Please select a pickup time', error: true);
        return;
      }
      final t = DateTime.now().add(const Duration(days: 1));
      pickupAt = DateTime(t.year, t.month, t.day, pickupTime!.hour, pickupTime!.minute);
    } else {
      if (AppConfig.enforceOpenHours && !AppConfig.isOpenNow()) {
        showAppSnack(
          context,
          'Cafeteria is closed (${AppConfig.hoursText()}). You can pre-order for tomorrow.',
          error: true,
        );
        return;
      }
      pickupAt = DateTime.now().add(const Duration(minutes: AppConfig.prepMinutes));
    }

    String? payerNumber;
    String? trxId;

    if (method == PaymentMethod.bkash) {
      final pay = await Navigator.push<Map<String, String>>(
        context,
        MaterialPageRoute(builder: (_) => BkashPaymentScreen(amount: cart.totalPrice)),
      );
      if (pay == null || !mounted) return;
      payerNumber = pay['number'];
      trxId = pay['trxId'];
    }

    setState(() => placing = true);
    try {
      final result = await OrderService.placeOrder(
        pickupAt: pickupAt,
        paymentMethod: method,
        payerNumber: payerNumber,
        paymentRef: trxId,
      );
      if (!mounted) return;

      final day = AppDate.dayLabel(result['orderDate'] as String);
      final isBkash = result['paymentMethod'] == PaymentMethod.bkash;
      final wasPreorder = result['isPreorder'] == true;

      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_circle, color: AppTheme.success, size: 58),
              SizedBox(height: 8),
              Text('Order Placed!'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Your token', style: TextStyle(color: AppTheme.muted)),
              Text(
                '#${result['token']}',
                style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w900, color: AppTheme.primaryDark),
              ),
              const SizedBox(height: 6),
              Text(
                'Pickup: $day, ${AppDate.time(result['pickupAt'] as DateTime)}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: (isBkash ? bkashPink : const Color(0xFFE67E22)).withAlpha(28),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isBkash
                      ? 'Paid with bKash • TrxID ${result['paymentRef']}'
                      : 'Pay Tk ${result['total']} in cash at pickup',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isBkash ? bkashPink : const Color(0xFFB9620F),
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                wasPreorder
                    ? 'You can cancel this pre-order until tomorrow.'
                    : 'You can cancel within ${AppConfig.cancelWindowMinutes} minutes.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppTheme.muted, fontSize: 13),
              ),
            ],
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: AppTheme.primaryButton(),
                child: const Text('View My Orders'),
              ),
            ),
          ],
        ),
      );

      NavState.studentTab.value = 1;
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        final extra = method == PaymentMethod.bkash
            ? '\nYour bKash payment will be refunded.'
            : '';
        showAppSnack(context, cleanError(e) + extra, error: true);
      }
    }
    if (mounted) setState(() => placing = false);
  }

  Widget _summaryRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppTheme.primary),
          const SizedBox(width: 10),
          Text(label, style: const TextStyle(color: AppTheme.muted)),
          const Spacer(),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _payOption(String value, String title, String sub, IconData icon, Color color) {
    final selected = method == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => method = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected ? color.withAlpha(25) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? color : const Color(0xFFE6DDD5), width: 1.8),
          ),
          child: Row(
            children: [
              Icon(icon, color: color, size: 26),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    Text(sub, style: const TextStyle(color: AppTheme.muted, fontSize: 11)),
                  ],
                ),
              ),
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? color : AppTheme.muted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppTheme.appBar('My Cart'),
      body: ListenableBuilder(
        listenable: cart,
        builder: (context, _) {
          if (cart.items.isEmpty) {
            return EmptyState(
              icon: Icons.shopping_cart_outlined,
              title: 'Your cart is empty',
              subtitle: 'Add something tasty from the menu.',
              action: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: AppTheme.primaryButton().copyWith(
                  padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 26, vertical: 12)),
                ),
                child: const Text('Browse Menu'),
              ),
            );
          }

          final entries = cart.items.entries.toList();
          final isBkash = method == PaymentMethod.bkash;

          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: entries.length,
                  itemBuilder: (context, i) {
                    final id = entries[i].key;
                    final item = entries[i].value;
                    final lineTotal = (item['price'] as int) * (item['qty'] as int);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: AppTheme.card(),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item['name'] as String,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Tk ${item['price']} each',
                                  style: const TextStyle(color: AppTheme.muted, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          Container(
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
                                Text('${item['qty']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(Icons.add, color: AppTheme.primaryDark),
                                  onPressed: () {
                                    if ((item['qty'] as int) >= AppConfig.maxPerStudent) {
                                      showAppSnack(
                                        context,
                                        'Max ${AppConfig.maxPerStudent} per student per day',
                                        error: true,
                                      );
                                      return;
                                    }
                                    cart.add(id, item['name'] as String, item['price'] as int);
                                  },
                                ),
                              ],
                            ),
                          ),
                          SizedBox(
                            width: 70,
                            child: Text(
                              'Tk $lineTotal',
                              textAlign: TextAlign.right,
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Container(
                constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.6),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                  boxShadow: [BoxShadow(color: Color(0x1F000000), blurRadius: 16)],
                ),
                child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Payment method', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            _payOption(PaymentMethod.cash, 'Cash', 'Pay at pickup', Icons.payments_outlined, AppTheme.success),
                            const SizedBox(width: 10),
                            _payOption(PaymentMethod.bkash, 'bKash', 'Pay online', Icons.account_balance_wallet, bkashPink),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _summaryRow(
                          Icons.event,
                          'Order for',
                          cart.preorder ? 'Tomorrow (Pre-order)' : 'Today',
                        ),
                        if (cart.preorder)
                          InkWell(
                            onTap: _pickTime,
                            child: _summaryRow(
                              Icons.access_time,
                              'Pickup time',
                              pickupTime == null ? 'Tap to select' : _fmtTod(pickupTime!),
                            ),
                          )
                        else
                          _summaryRow(
                            Icons.access_time,
                            'Estimated pickup',
                            '~${AppConfig.prepMinutes} min',
                          ),
                        const Divider(height: 22),
                        Row(
                          children: [
                            const Text('Total', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            const Spacer(),
                            Text(
                              'Tk ${cart.totalPrice}',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: AppTheme.primaryDark,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: placing ? null : _place,
                            style: AppTheme.primaryButton(radius: 16).copyWith(
                              backgroundColor: WidgetStatePropertyAll(isBkash ? bkashPink : AppTheme.primary),
                            ),
                            child: placing
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : Text(isBkash ? 'PAY Tk ${cart.totalPrice} WITH BKASH' : 'PLACE ORDER'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}