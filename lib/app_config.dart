import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

typedef DocSnap = QueryDocumentSnapshot<Map<String, dynamic>>;
typedef QuerySnap = QuerySnapshot<Map<String, dynamic>>;

int asInt(dynamic v) => (v as num?)?.toInt() ?? 0;

String cleanError(Object e) => e.toString().replaceFirst('Exception: ', '');

class AppConfig {
  static const String appName = 'IICT Cafeteria';
  static const String cafeteriaName = 'SUST IICT Cafeteria';
  static const int openHour = 8;
  static const int closeHour = 17;
  static const int prepMinutes = 5;
  static const int cancelWindowMinutes = 3;
  static const int defaultDailyLimit = 100;
  static const int maxPerStudent = 2;
  static const bool enforceOpenHours = false;

  static const List<String> categories = ['breakfast', 'lunch', 'snacks'];
  static const Map<String, String> categoryLabels = {
    'breakfast': 'Breakfast',
    'lunch': 'Lunch',
    'snacks': 'Snacks',
  };

  static int currentMealIndex() {
    final now = DateTime.now();
    final minutes = now.hour * 60 + now.minute;
    if (minutes < 11 * 60 + 30) return 0;
    if (minutes < 15 * 60) return 1;
    return 2;
  }

  static bool isOpenNow() {
    final h = DateTime.now().hour;
    return h >= openHour && h < closeHour;
  }

  static String hoursText() {
    return '${AppDate.time(DateTime(2000, 1, 1, openHour))} - ${AppDate.time(DateTime(2000, 1, 1, closeHour))}';
  }
}

class OrderStatus {
  static const String pending = 'pending';
  static const String preparing = 'preparing';
  static const String ready = 'ready';
  static const String received = 'received';
  static const String cancelled = 'cancelled';
  static const List<String> active = [pending, preparing, ready];
}

class PaymentMethod {
  static const String cash = 'cash';
  static const String bkash = 'bkash';
}

class PaymentStatus {
  static const String due = 'due';
  static const String paid = 'paid';
  static const String refunded = 'refunded';
}

class NavState {
  static final ValueNotifier<int> studentTab = ValueNotifier<int>(0);
  static final ValueNotifier<int> adminTab = ValueNotifier<int>(0);
}

class AppDate {
  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];

  static String _two(int n) => n.toString().padLeft(2, '0');

  static String key(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

  static String today() => key(DateTime.now());

  static String tomorrow() => key(DateTime.now().add(const Duration(days: 1)));

  static String time(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final suffix = d.hour >= 12 ? 'PM' : 'AM';
    return '$h:${_two(d.minute)} $suffix';
  }

  static String dayLabel(String dateKey) {
    if (dateKey.isEmpty) return '';
    if (dateKey == today()) return 'Today';
    if (dateKey == tomorrow()) return 'Tomorrow';
    return dateKey;
  }

  static String shortDate(DateTime d) => '${_months[d.month - 1]} ${d.day}';

  static int newestFirst(dynamic a, dynamic b) {
    final aOk = a is Timestamp;
    final bOk = b is Timestamp;
    if (aOk && bOk) return b.compareTo(a);
    if (!aOk && bOk) return -1;
    if (aOk && !bOk) return 1;
    return 0;
  }
}