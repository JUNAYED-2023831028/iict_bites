import 'package:flutter/material.dart';

class AppTheme {
  static const Color primary = Color(0xFFFF6B35);
  static const Color primaryDark = Color(0xFFE8491D);
  static const Color amber = Color(0xFFFFB627);
  static const Color bg = Color(0xFFFFF7F0);
  static const Color ink = Color(0xFF2B1D16);
  static const Color muted = Color(0xFF8A7A70);
  static const Color success = Color(0xFF2E9E5B);
  static const Color danger = Color(0xFFD64545);

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF9A44), Color(0xFFE8491D)],
  );

  static ThemeData theme() {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: primary),
      scaffoldBackgroundColor: bg,
    );
  }

  static BoxDecoration card({Color color = Colors.white, double radius = 18, Color? border}) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: border == null ? null : Border.all(color: border, width: 1.6),
      boxShadow: const [
        BoxShadow(color: Color(0x14000000), blurRadius: 14, offset: Offset(0, 5)),
      ],
    );
  }

  static InputDecoration input(String label, IconData icon, {Widget? suffix}) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: primary),
      suffixIcon: suffix,
      filled: true,
      fillColor: const Color(0xFFFFF3EA),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: primary, width: 1.6),
      ),
      contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
    );
  }

  static ButtonStyle primaryButton({double radius = 14}) {
    return ElevatedButton.styleFrom(
      backgroundColor: primary,
      foregroundColor: Colors.white,
      elevation: 0,
      padding: const EdgeInsets.symmetric(vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
      textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
    );
  }

  static AppBar appBar(String title, {List<Widget>? actions, PreferredSizeWidget? bottom}) {
    return AppBar(
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      centerTitle: true,
      backgroundColor: Colors.transparent,
      foregroundColor: Colors.white,
      elevation: 0,
      flexibleSpace: Container(decoration: const BoxDecoration(gradient: heroGradient)),
      actions: actions,
      bottom: bottom,
    );
  }

  static IconData categoryIcon(String category) {
    switch (category) {
      case 'breakfast':
        return Icons.free_breakfast_rounded;
      case 'lunch':
        return Icons.lunch_dining_rounded;
      default:
        return Icons.fastfood_rounded;
    }
  }
}

void showAppSnack(BuildContext context, String msg, {bool error = false}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(msg),
      backgroundColor: error ? AppTheme.danger : AppTheme.ink,
      behavior: SnackBarBehavior.floating,
    ),
  );
}

class GradientHeader extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;

  const GradientHeader({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 14, 20, 22),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: AppTheme.heroGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip(this.status, {super.key});

  static Color colorFor(String s) {
    switch (s) {
      case 'pending':
        return const Color(0xFFF5A623);
      case 'preparing':
        return const Color(0xFF3B82F6);
      case 'ready':
        return AppTheme.success;
      case 'received':
        return const Color(0xFF6B7280);
      case 'cancelled':
        return AppTheme.danger;
      default:
        return Colors.grey;
    }
  }

  static String labelFor(String s) {
    switch (s) {
      case 'pending':
        return 'Pending';
      case 'preparing':
        return 'Preparing';
      case 'ready':
        return 'Ready';
      case 'received':
        return 'Collected';
      case 'cancelled':
        return 'Cancelled';
      default:
        return s;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = colorFor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withAlpha(30),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        labelFor(status),
        style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class StarRating extends StatelessWidget {
  final int rating;
  final double size;
  final ValueChanged<int>? onChanged;

  const StarRating({super.key, required this.rating, this.size = 18, this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final icon = Icon(
          i < rating ? Icons.star_rounded : Icons.star_outline_rounded,
          color: AppTheme.amber,
          size: size,
        );
        if (onChanged == null) return icon;
        return GestureDetector(onTap: () => onChanged!(i + 1), child: icon);
      }),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.primary.withAlpha(25),
              ),
              child: Icon(icon, size: 44, color: AppTheme.primary),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppTheme.ink),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.muted),
            ),
            if (action != null) ...[
              const SizedBox(height: 16),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

class PaymentChip extends StatelessWidget {
  final String method;
  final String status;

  const PaymentChip({super.key, required this.method, required this.status});

  @override
  Widget build(BuildContext context) {
    String label;
    Color color;
    IconData icon;

    if (status == 'refunded') {
      label = 'Refunded';
      color = AppTheme.muted;
      icon = Icons.replay;
    } else if (status == 'paid') {
      if (method == 'bkash') {
        label = 'Paid • bKash';
        color = const Color(0xFFE2136E);
      } else {
        label = 'Paid • Cash';
        color = AppTheme.success;
      }
      icon = Icons.verified;
    } else {
      label = 'Cash due at pickup';
      color = const Color(0xFFE67E22);
      icon = Icons.payments_outlined;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withAlpha(28),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}