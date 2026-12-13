import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'app_config.dart';
import 'cart_service.dart';

class OrderService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static DocumentReference<Map<String, dynamic>> _stockRef(String dateKey, String itemId) {
    return _db.collection('daily_stock').doc('${dateKey}_$itemId');
  }

  static DocumentReference<Map<String, dynamic>> _studentDailyRef(String dateKey, String uid) {
    return _db.collection('student_daily').doc('${dateKey}_$uid');
  }

  static Future<Map<String, dynamic>> placeOrder({
    required DateTime pickupAt,
    String paymentMethod = PaymentMethod.cash,
    String? payerNumber,
    String? paymentRef,
  }) async {
    final cart = CartService.instance;
    if (cart.items.isEmpty) throw Exception('Your cart is empty');

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('Please login again');

    final profile = await _db.collection('users').doc(user.uid).get();
    final profileData = profile.data() ?? <String, dynamic>{};

    final dateKey = cart.dateKey;
    final isPreorder = cart.preorder;
    final isBkash = paymentMethod == PaymentMethod.bkash;
    final cartLines = cart.items.entries
        .map<Map<String, dynamic>>((e) => {
              'id': e.key,
              'name': e.value['name'],
              'qty': e.value['qty'],
            })
        .toList();

    final code = (1000 + Random().nextInt(9000)).toString();
    final orderRef = _db.collection('orders').doc();
    final counterRef = _db.collection('counters').doc(dateKey);
    final limitRef = _studentDailyRef(dateKey, user.uid);

    int token = 0;
    int total = 0;
    List<Map<String, dynamic>> finalItems = [];

    await _db.runTransaction((tx) async {
      total = 0;
      finalItems = [];
      final stockSnaps = <String, DocumentSnapshot<Map<String, dynamic>>>{};

      final limitSnap = await tx.get(limitRef);
      final alreadyRaw = limitSnap.data()?['items'];
      final already = <String, int>{};
      if (alreadyRaw is Map) {
        alreadyRaw.forEach((k, v) => already[k.toString()] = asInt(v));
      }

      for (final line in cartLines) {
        final id = line['id'] as String;
        final qty = line['qty'] as int;
        final menuSnap = await tx.get(_db.collection('menu').doc(id));
        final stockSnap = await tx.get(_stockRef(dateKey, id));

        if (!menuSnap.exists) {
          throw Exception('${line['name']} is no longer on the menu');
        }
        final menu = menuSnap.data()!;
        final name = (menu['name'] as String?) ?? (line['name'] as String);
        if (menu['available'] == false) {
          throw Exception('$name is currently unavailable');
        }
        final limit = menu['dailyLimit'] == null
            ? AppConfig.defaultDailyLimit
            : asInt(menu['dailyLimit']);
        final remaining = limit - asInt(stockSnap.data()?['ordered']);
        if (qty > remaining) {
          throw Exception(remaining <= 0 ? '$name is sold out' : 'Only $remaining $name left');
        }

        final mine = already[id] ?? 0;
        final canStillOrder = AppConfig.maxPerStudent - mine;
        if (qty > canStillOrder) {
          throw Exception(
            canStillOrder <= 0
                ? 'You already ordered the maximum ${AppConfig.maxPerStudent} of $name for this day'
                : 'You can order only $canStillOrder more of $name (max ${AppConfig.maxPerStudent} per student per day)',
          );
        }

        final price = asInt(menu['price']);
        stockSnaps[id] = stockSnap;
        finalItems.add({'id': id, 'name': name, 'price': price, 'qty': qty});
        total += price * qty;
      }

      final counterSnap = await tx.get(counterRef);
      token = asInt(counterSnap.data()?['last']) + 1;

      final updatedMine = <String, int>{};
      for (final item in finalItems) {
        final id = item['id'] as String;
        final qty = item['qty'] as int;
        final ordered = asInt(stockSnaps[id]!.data()?['ordered']);
        tx.set(_stockRef(dateKey, id), {
          'date': dateKey,
          'itemId': id,
          'ordered': ordered + qty,
        });
        updatedMine[id] = (already[id] ?? 0) + qty;
      }

      tx.set(
        limitRef,
        {
          'date': dateKey,
          'uid': user.uid,
          'items': updatedMine,
        },
        SetOptions(merge: true),
      );

      tx.set(counterRef, {'last': token});
      tx.set(orderRef, {
        'uid': user.uid,
        'studentId': profileData['studentId'] ?? '',
        'name': profileData['name'] ?? '',
        'items': finalItems,
        'total': total,
        'status': OrderStatus.pending,
        'token': token,
        'pickupCode': code,
        'orderDate': dateKey,
        'isPreorder': isPreorder,
        'pickupAt': Timestamp.fromDate(pickupAt),
        'createdAt': FieldValue.serverTimestamp(),
        'reviewed': false,
        'paymentMethod': paymentMethod,
        'paymentStatus': isBkash ? PaymentStatus.paid : PaymentStatus.due,
        if (isBkash) 'payerNumber': payerNumber ?? '',
        if (isBkash) 'paymentRef': paymentRef ?? '',
        if (isBkash) 'paidAt': FieldValue.serverTimestamp(),
      });
    });

    cart.clear();
    return {
      'orderId': orderRef.id,
      'token': token,
      'total': total,
      'pickupAt': pickupAt,
      'pickupCode': code,
      'isPreorder': isPreorder,
      'orderDate': dateKey,
      'paymentMethod': paymentMethod,
      'paymentRef': paymentRef ?? '',
    };
  }

  static int cancelSecondsLeft(Map<String, dynamic> data) {
    final ts = data['createdAt'];
    if (ts is! Timestamp) return AppConfig.cancelWindowMinutes * 60;
    final end = ts.toDate().add(Duration(minutes: AppConfig.cancelWindowMinutes));
    final left = end.difference(DateTime.now()).inSeconds;
    return left < 0 ? 0 : left;
  }

  static bool canStudentCancel(Map<String, dynamic> data) {
    if (data['status'] != OrderStatus.pending) return false;
    final orderDate = (data['orderDate'] as String?) ?? '';
    if (orderDate.compareTo(AppDate.today()) > 0) return true;
    return cancelSecondsLeft(data) > 0;
  }

  static Future<void> cancelOrder(String orderId, {bool byAdmin = false}) async {
    final orderRef = _db.collection('orders').doc(orderId);

    await _db.runTransaction((tx) async {
      final snap = await tx.get(orderRef);
      if (!snap.exists) throw Exception('Order not found');
      final data = snap.data()!;
      final status = data['status'] as String? ?? '';

      if (byAdmin) {
        if (status == OrderStatus.received || status == OrderStatus.cancelled) {
          throw Exception('This order can no longer be cancelled');
        }
      } else if (!canStudentCancel(data)) {
        throw Exception('Cancellation time is over');
      }

      final dateKey = (data['orderDate'] as String?) ?? '';
      final ownerUid = (data['uid'] as String?) ?? '';
      final items = ((data['items'] as List?) ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      final stockSnaps = <String, DocumentSnapshot<Map<String, dynamic>>>{};
      for (final item in items) {
        final id = item['id'] as String;
        stockSnaps[id] = await tx.get(_stockRef(dateKey, id));
      }

      DocumentSnapshot<Map<String, dynamic>>? limitSnap;
      DocumentReference<Map<String, dynamic>>? limitRef;
      if (ownerUid.isNotEmpty) {
        limitRef = _studentDailyRef(dateKey, ownerUid);
        limitSnap = await tx.get(limitRef);
      }

      for (final item in items) {
        final id = item['id'] as String;
        final ordered = asInt(stockSnaps[id]!.data()?['ordered']);
        final updated = ordered - asInt(item['qty']);
        tx.set(_stockRef(dateKey, id), {
          'date': dateKey,
          'itemId': id,
          'ordered': updated < 0 ? 0 : updated,
        });
      }

      if (limitSnap != null && limitSnap.exists && limitRef != null) {
        final currentRaw = limitSnap.data()?['items'];
        final current = <String, int>{};
        if (currentRaw is Map) {
          currentRaw.forEach((k, v) => current[k.toString()] = asInt(v));
        }
        final reduced = <String, int>{};
        for (final item in items) {
          final id = item['id'] as String;
          final left = (current[id] ?? 0) - asInt(item['qty']);
          reduced[id] = left < 0 ? 0 : left;
        }
        tx.set(limitRef, {'items': reduced}, SetOptions(merge: true));
      }

      final update = <String, dynamic>{
        'status': OrderStatus.cancelled,
        'cancelledBy': byAdmin ? 'cafeteria' : 'student',
      };
      if (data['paymentStatus'] == PaymentStatus.paid) {
        update['paymentStatus'] = PaymentStatus.refunded;
      }
      tx.update(orderRef, update);
    });
  }

  static Future<void> advance(String orderId, String from, String to) async {
    final ref = _db.collection('orders').doc(orderId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) throw Exception('Order not found');
      if (snap.data()!['status'] != from) {
        throw Exception('Order status has changed. Please refresh.');
      }
      tx.update(ref, {'status': to});
    });
  }

  static Future<Map<String, dynamic>> deliver(String orderId, String code) async {
    final ref = _db.collection('orders').doc(orderId);
    Map<String, dynamic> result = {};

    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) throw Exception('Order not found');
      final data = snap.data()!;

      if (data['pickupCode'] != code) throw Exception('Wrong pickup code');

      final status = data['status'];
      if (status == OrderStatus.received) throw Exception('Already collected');
      if (status == OrderStatus.cancelled) throw Exception('This order was cancelled');

      final orderDate = (data['orderDate'] as String?) ?? '';
      if (orderDate != AppDate.today()) {
        throw Exception('This order is for ${AppDate.dayLabel(orderDate)}');
      }
      if (status != OrderStatus.ready) {
        throw Exception('Order is not ready yet (status: $status). Mark it Ready first.');
      }

      final update = <String, dynamic>{
        'status': OrderStatus.received,
        'receivedAt': FieldValue.serverTimestamp(),
      };
      if (data['paymentStatus'] != PaymentStatus.paid) {
        update['paymentStatus'] = PaymentStatus.paid;
        update['paidAt'] = FieldValue.serverTimestamp();
      }
      tx.update(ref, update);
      result = data;
    });

    return result;
  }

  static Future<Map<String, dynamic>> deliverByQr(String raw) {
    final parts = raw.split('|');
    if (parts.length != 3 || parts[0] != 'BITEQ') {
      throw Exception('Invalid QR code');
    }
    return deliver(parts[1], parts[2]);
  }

  static Future<Map<String, dynamic>> deliverByToken(int token, String code) async {
    final snap = await _db
        .collection('orders')
        .where('orderDate', isEqualTo: AppDate.today())
        .get();
    final matches = snap.docs.where((d) => asInt(d.data()['token']) == token).toList();
    if (matches.isEmpty) throw Exception('No order with token #$token today');
    return deliver(matches.first.id, code);
  }

  static Future<void> submitReview({
    required String orderId,
    required List<Map<String, dynamic>> items,
    required Map<String, int> ratings,
    required String comment,
  }) async {
    final user = FirebaseAuth.instance.currentUser!;
    final profile = await _db.collection('users').doc(user.uid).get();
    final studentName = (profile.data()?['name'] as String?) ?? 'Student';

    final batch = _db.batch();
    for (final item in items) {
      final id = item['id'] as String;
      final rating = ratings[id] ?? 0;
      if (rating < 1) continue;

      batch.set(_db.collection('reviews').doc('${orderId}_$id'), {
        'orderId': orderId,
        'itemId': id,
        'itemName': item['name'],
        'uid': user.uid,
        'studentName': studentName,
        'rating': rating,
        'comment': comment.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      final menuSnap = await _db.collection('menu').doc(id).get();
      if (menuSnap.exists) {
        batch.update(_db.collection('menu').doc(id), {
          'ratingSum': FieldValue.increment(rating),
          'ratingCount': FieldValue.increment(1),
        });
      }
    }
    batch.update(_db.collection('orders').doc(orderId), {'reviewed': true});
    await batch.commit();
  }
}