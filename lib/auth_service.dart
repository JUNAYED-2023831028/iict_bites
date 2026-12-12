import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'app_config.dart';
import 'cart_service.dart';

class AuthService {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  String _email(String studentId) {
    return '${studentId.trim().toLowerCase()}@iict.sust.cafe';
  }

  Future<void> register(String studentId, String name, String password) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: _email(studentId),
      password: password.trim(),
    );
    await _db.collection('users').doc(cred.user!.uid).set({
      'name': name.trim(),
      'studentId': studentId.trim(),
      'role': 'student',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> login(String studentId, String password) async {
    await _auth.signInWithEmailAndPassword(
      email: _email(studentId),
      password: password.trim(),
    );
  }

  Future<void> logout() async {
    CartService.instance.clear();
    NavState.studentTab.value = 0;
    NavState.adminTab.value = 0;
    await _auth.signOut();
  }
}