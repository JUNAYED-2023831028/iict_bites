import 'package:cloud_firestore/cloud_firestore.dart';
import 'app_config.dart';

class MenuService {
  static final CollectionReference<Map<String, dynamic>> _col =
      FirebaseFirestore.instance.collection('menu');

  static Future<void> addItem({
    required String name,
    required int price,
    required String category,
    required int dailyLimit,
  }) async {
    await _col.add({
      'name': name,
      'price': price,
      'category': category,
      'dailyLimit': dailyLimit,
      'available': true,
      'ratingSum': 0,
      'ratingCount': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> updateItem(
    String id, {
    required String name,
    required int price,
    required String category,
    required int dailyLimit,
  }) async {
    await _col.doc(id).update({
      'name': name,
      'price': price,
      'category': category,
      'dailyLimit': dailyLimit,
    });
  }

  static Future<void> setAvailable(String id, bool value) async {
    await _col.doc(id).update({'available': value});
  }

  static Future<void> deleteItem(String id) async {
    await _col.doc(id).delete();
  }

  static Future<void> seedSample() async {
    final samples = <List<dynamic>>[
      ['Dim Khichuri', 40, 'breakfast'],
      ['Paratha Dal', 30, 'breakfast'],
      ['Paratha Bhaji', 30, 'breakfast'],
      ['Milk Tea', 10, 'breakfast'],
      ['Dim Khichuri', 40, 'lunch'],
      ['Chicken Curry', 70, 'lunch'],
      ['Fish Curry', 80, 'lunch'],
      ['Beef Khichuri', 130, 'lunch'],
      ['Chicken Biryani', 150, 'lunch'],
      ['Rice & Chicken Curry', 120, 'lunch'],
      ['Chicken Burger', 70, 'snacks'],
      ['Coffee', 20, 'snacks'],
      ['Samosa', 10, 'snacks'],
      ['Singara', 10, 'snacks'],
      ['Tea', 10, 'snacks'],
    ];

    final batch = FirebaseFirestore.instance.batch();
    for (final s in samples) {
      batch.set(_col.doc(), {
        'name': s[0],
        'price': s[1],
        'category': s[2],
        'dailyLimit': AppConfig.defaultDailyLimit,
        'available': true,
        'ratingSum': 0,
        'ratingCount': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }
}