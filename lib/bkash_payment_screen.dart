import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class BkashPaymentScreen extends StatefulWidget {
  final int amount;
  const BkashPaymentScreen({super.key, required this.amount});

  @override
  State<BkashPaymentScreen> createState() => _BkashPaymentScreenState();
}

class _BkashPaymentScreenState extends State<BkashPaymentScreen> {
  static const Color pink = Color(0xFFE2136E);
  static const Color pinkLight = Color(0xFFFDE8F1);

  int step = 0;
  String error = '';
  String trxId = '';
  final numberController = TextEditingController();
  final otpController = TextEditingController();
  final pinController = TextEditingController();

  @override
  void dispose() {
    numberController.dispose();
    otpController.dispose();
    pinController.dispose();
    super.dispose();
  }

  String _maskedNumber() {
    final n = numberController.text.trim();
    if (n.length != 11) return n;
    return '${n.substring(0, 3)}*****${n.substring(8)}';
  }

  String _makeTrxId() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random();
    return List.generate(10, (_) => chars[r.nextInt(chars.length)]).join();
  }

  bool _validLength(String value) => value.length >= 4 && value.length <= 6;

  InputDecoration _dec(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: pink),
      filled: true,
      fillColor: pinkLight,
      counterText: '',
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: pink, width: 1.6),
      ),
      contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
    );
  }

  void _next() {
    setState(() => error = '');

    if (step == 0) {
      final n = numberController.text.trim();
      if (!RegExp(r'^01[3-9]\d{8}$').hasMatch(n)) {
        setState(() => error = 'Enter a valid 11-digit bKash number');
        return;
      }
      setState(() => step = 1);
    } else if (step == 1) {
      if (!_validLength(otpController.text.trim())) {
        setState(() => error = 'Verification code must be 4 to 6 characters');
        return;
      }
      setState(() => step = 2);
    } else if (step == 2) {
      if (!_validLength(pinController.text.trim())) {
        setState(() => error = 'PIN must be 4 to 6 characters');
        return;
      }
      _process();
    }
  }

  Future<void> _process() async {
    pinController.clear();
    otpController.clear();
    setState(() => step = 3);
    await Future.delayed(const Duration(milliseconds: 1800));
    if (!mounted) return;
    trxId = _makeTrxId();
    setState(() => step = 4);
  }

  void _finish() {
    Navigator.pop(context, <String, String>{
      'number': _maskedNumber(),
      'trxId': trxId,
    });
  }

  Widget _stepBar() {
    return Row(
      children: List.generate(3, (i) {
        return Expanded(
          child: Container(
            height: 5,
            margin: EdgeInsets.only(right: i == 2 ? 0 : 6),
            decoration: BoxDecoration(
              color: i <= step ? pink : pink.withAlpha(50),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }),
    );
  }

  Widget _header() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFFE2136E), Color(0xFFB30E57)]),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          const Text(
            'bKash',
            style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          const Text(
            'BiteQ • SUST IICT Cafeteria',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 12),
          Text(
            'Tk ${widget.amount}',
            style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }

  Widget _primaryButton(String label) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _next,
        style: ElevatedButton.styleFrom(
          backgroundColor: pink,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        child: Text(label),
      ),
    );
  }

  Widget _errorText() {
    if (error.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Text(error, style: const TextStyle(color: Color(0xFFD64545), fontWeight: FontWeight.w600)),
    );
  }

  Widget _backButton() {
    return TextButton(
      onPressed: () => setState(() {
        error = '';
        step -= 1;
      }),
      child: const Text('Back', style: TextStyle(color: pink)),
    );
  }

  Widget _stepBody() {
    switch (step) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Your bKash account number', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(
              controller: numberController,
              keyboardType: TextInputType.number,
              maxLength: 11,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: _dec('01XXXXXXXXX', Icons.phone_android),
            ),
            _errorText(),
            const SizedBox(height: 16),
            _primaryButton('CONFIRM'),
          ],
        );
      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Enter verification code', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(
              'Enter the verification code for ${_maskedNumber()}.',
              style: const TextStyle(color: Color(0xFF8A7A70), fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: otpController,
              maxLength: 6,
              decoration: _dec('Verification code', Icons.sms_outlined),
            ),
            _errorText(),
            const SizedBox(height: 16),
            _primaryButton('VERIFY'),
            Center(child: _backButton()),
          ],
        );
      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Enter your bKash PIN', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(
              controller: pinController,
              obscureText: true,
              maxLength: 6,
              decoration: _dec('PIN', Icons.lock_outline),
            ),
            _errorText(),
            const SizedBox(height: 16),
            _primaryButton('CONFIRM PAYMENT'),
            Center(child: _backButton()),
          ],
        );
      case 3:
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 50),
          child: Center(
            child: Column(
              children: [
                CircularProgressIndicator(color: pink),
                SizedBox(height: 18),
                Text('Processing payment...', style: TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        );
      default:
        return Column(
          children: [
            const SizedBox(height: 10),
            const Icon(Icons.check_circle, color: Color(0xFF2E9E5B), size: 80),
            const SizedBox(height: 10),
            const Text(
              'Payment Successful',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: pinkLight, borderRadius: BorderRadius.circular(14)),
              child: Column(
                children: [
                  _receiptRow('Amount', 'Tk ${widget.amount}'),
                  _receiptRow('From', _maskedNumber()),
                  _receiptRow('TrxID', trxId),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _finish,
                style: ElevatedButton.styleFrom(
                  backgroundColor: pink,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                child: const Text('CONTINUE & PLACE ORDER'),
              ),
            ),
          ],
        );
    }
  }

  Widget _receiptRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(label, style: const TextStyle(color: Color(0xFF8A7A70))),
          const Spacer(),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF7FA),
      appBar: AppBar(
        backgroundColor: pink,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text('bKash Payment', style: TextStyle(fontWeight: FontWeight.bold)),
        automaticallyImplyLeading: false,
        leading: step >= 3
            ? null
            : IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _header(),
            const SizedBox(height: 20),
            if (step < 3) ...[
              _stepBar(),
              const SizedBox(height: 18),
            ],
            _stepBody(),
          ],
        ),
      ),
    );
  }
}