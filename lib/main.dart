import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';
import 'app_config.dart';
import 'app_theme.dart';
import 'auth_service.dart';
import 'login_screen.dart';
import 'student_home.dart';
import 'admin_home.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const BiteQApp());
}

class BiteQApp extends StatelessWidget {
  const BiteQApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme(),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final user = snapshot.data;
        if (user == null) return const LoginScreen();
        return RoleGate(key: ValueKey(user.uid), uid: user.uid);
      },
    );
  }
}

class RoleGate extends StatefulWidget {
  final String uid;
  const RoleGate({super.key, required this.uid});

  @override
  State<RoleGate> createState() => _RoleGateState();
}

class _RoleGateState extends State<RoleGate> {
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> stream;

  @override
  void initState() {
    super.initState();
    stream = FirebaseFirestore.instance.collection('users').doc(widget.uid).snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snap) {
        if (snap.hasError) {
          return Scaffold(body: Center(child: Text('Error: ${snap.error}')));
        }
        if (!snap.hasData) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final doc = snap.data!;
        if (!doc.exists) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () => AuthService().logout(),
                    child: const Text('Logout'),
                  ),
                ],
              ),
            ),
          );
        }
        if (doc.data()?['role'] == 'admin') return const AdminHome();
        return const StudentHome();
      },
    );
  }
}