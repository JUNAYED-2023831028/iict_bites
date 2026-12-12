import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'app_config.dart';
import 'app_theme.dart';
import 'order_service.dart';

class AdminDeliverScreen extends StatefulWidget {
  const AdminDeliverScreen({super.key});

  @override
  State<AdminDeliverScreen> createState() => _AdminDeliverScreenState();
}

class _AdminDeliverScreenState extends State<AdminDeliverScreen> {
  bool scanMode = true;
  bool busy = false;
  final tokenController = TextEditingController();
  final codeController = TextEditingController();

  @override
  void dispose() {
    tokenController.dispose();
    codeController.dispose();
    super.dispose();
  }

  Future<void> _showResult({required bool success, Map<String, dynamic>? order, String message = ''}) async {
    final items = ((order?['items'] as List?) ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              success ? Icons.check_circle : Icons.error,
              color: success ? AppTheme.success : AppTheme.danger,
              size: 60,
            ),
            const SizedBox(height: 8),
            Text(success ? 'Delivered!' : 'Cannot deliver'),
          ],
        ),
        content: success
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '#${order?['token']}',
                    style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w900, color: AppTheme.primaryDark),
                  ),
                  Text(
                    '${order?['name'] ?? ''} (${order?['studentId'] ?? ''})',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  ...items.map((i) => Text('${i['qty']} x ${i['name']}')),
                  const SizedBox(height: 10),
                  Text(
                    'Amount: Tk ${order?['total'] ?? 0}',
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                  ),
                  const SizedBox(height: 12),
                  if (order?['paymentStatus'] == PaymentStatus.paid)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppTheme.success.withAlpha(30),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Already paid online. No cash needed.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppTheme.success, fontWeight: FontWeight.bold),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFEBD6),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Collect Tk ${order?['total'] ?? 0} cash from the student.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Color(0xFFB9620F), fontWeight: FontWeight.bold),
                      ),
                    ),
                ],
              )
            : Text(message, textAlign: TextAlign.center),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              style: AppTheme.primaryButton(),
              child: const Text('OK'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (busy) return;
    final raw = capture.barcodes.isNotEmpty ? capture.barcodes.first.rawValue : null;
    if (raw == null) return;

    setState(() => busy = true);
    try {
      final order = await OrderService.deliverByQr(raw);
      if (mounted) await _showResult(success: true, order: order);
    } catch (e) {
      if (mounted) await _showResult(success: false, message: cleanError(e));
    }
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => busy = false);
  }

  Future<void> _manualDeliver() async {
    final token = int.tryParse(tokenController.text.trim());
    final code = codeController.text.trim();
    if (token == null || code.length != 4) {
      showAppSnack(context, 'Enter token number and 4-digit code', error: true);
      return;
    }

    setState(() => busy = true);
    try {
      final order = await OrderService.deliverByToken(token, code);
      tokenController.clear();
      codeController.clear();
      if (mounted) await _showResult(success: true, order: order);
    } catch (e) {
      if (mounted) await _showResult(success: false, message: cleanError(e));
    }
    if (mounted) setState(() => busy = false);
  }

  Widget _modeChip(String label, IconData icon, bool selected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: selected ? AppTheme.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: selected ? Colors.white : AppTheme.muted),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: selected ? Colors.white : AppTheme.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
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
                _modeChip('Scan QR', Icons.qr_code_scanner, scanMode, () => setState(() => scanMode = true)),
                _modeChip('Enter Code', Icons.dialpad, !scanMode, () => setState(() => scanMode = false)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: scanMode
                ? Column(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Positioned.fill(child: MobileScanner(onDetect: _onDetect)),
                              Container(
                                width: 220,
                                height: 220,
                                decoration: BoxDecoration(
                                  border: Border.all(color: Colors.white, width: 3),
                                  borderRadius: BorderRadius.circular(22),
                                ),
                              ),
                              if (busy) const CircularProgressIndicator(color: Colors.white),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Ask the student to open their order and show the Pickup QR.\nIf the camera does not open, use "Enter Code".',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppTheme.muted, fontSize: 13),
                      ),
                    ],
                  )
                : SingleChildScrollView(
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: AppTheme.card(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Manual verification',
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Ask the student for their token number and the 4-digit pickup code.',
                            style: TextStyle(color: AppTheme.muted, fontSize: 13),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: tokenController,
                            keyboardType: TextInputType.number,
                            decoration: AppTheme.input('Token number', Icons.confirmation_number_outlined),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: codeController,
                            keyboardType: TextInputType.number,
                            maxLength: 4,
                            decoration: AppTheme.input('4-digit pickup code', Icons.pin_outlined),
                          ),
                          const SizedBox(height: 8),
                          ElevatedButton(
                            onPressed: busy ? null : _manualDeliver,
                            style: AppTheme.primaryButton(),
                            child: busy
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : const Text('VERIFY & DELIVER'),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}