import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'app_config.dart';
import 'app_theme.dart';
import 'auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final idController = TextEditingController();
  final nameController = TextEditingController();
  final passController = TextEditingController();
  bool isRegister = false;
  bool loading = false;
  bool hide = true;

  @override
  void dispose() {
    idController.dispose();
    nameController.dispose();
    passController.dispose();
    super.dispose();
  }

  String friendlyError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-credential':
      case 'user-not-found':
      case 'wrong-password':
        return 'Wrong ID or password';
      case 'email-already-in-use':
        return 'This ID is already registered. Please login.';
      case 'weak-password':
        return 'Password must be at least 6 characters';
      case 'invalid-email':
        return 'Invalid ID (no spaces or special characters)';
      case 'network-request-failed':
        return 'No internet connection';
      default:
        return e.message ?? 'Something went wrong';
    }
  }

  Future<void> submit() async {
    final id = idController.text.trim();
    final name = nameController.text.trim();
    final pass = passController.text.trim();

    if (id.isEmpty || pass.isEmpty || (isRegister && name.isEmpty)) {
      showAppSnack(context, 'Please fill all fields', error: true);
      return;
    }

    setState(() => loading = true);
    try {
      if (isRegister) {
        await AuthService().register(id, name, pass);
      } else {
        await AuthService().login(id, pass);
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) showAppSnack(context, friendlyError(e), error: true);
    } catch (e) {
      if (mounted) showAppSnack(context, cleanError(e), error: true);
    }
    if (mounted) setState(() => loading = false);
  }

  Widget _circle(double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withAlpha(24),
      ),
    );
  }

  Widget _modeTab(String label, bool selected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: selected ? AppTheme.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : AppTheme.muted,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFF9A44), Color(0xFFE8491D), Color(0xFF7A2410)],
          ),
        ),
        child: Stack(
          children: [
            Positioned(top: -60, right: -40, child: _circle(190)),
            Positioned(bottom: -90, left: -60, child: _circle(240)),
            Positioned(top: 140, left: -50, child: _circle(110)),
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withAlpha(45),
                        ),
                        child: const Icon(Icons.restaurant_rounded, size: 46, color: Colors.white),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        AppConfig.appName,
                        style: TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Skip the line. Eat on time.',
                        style: TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                      const SizedBox(height: 28),
                      Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(26),
                          boxShadow: const [
                            BoxShadow(color: Color(0x33000000), blurRadius: 26, offset: Offset(0, 12)),
                          ],
                        ),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF3EA),
                                borderRadius: BorderRadius.circular(15),
                              ),
                              child: Row(
                                children: [
                                  _modeTab('Login', !isRegister, () => setState(() => isRegister = false)),
                                  _modeTab('Register', isRegister, () => setState(() => isRegister = true)),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            TextField(
                              controller: idController,
                              decoration: AppTheme.input('Student ID', Icons.badge_outlined),
                            ),
                            const SizedBox(height: 14),
                            if (isRegister) ...[
                              TextField(
                                controller: nameController,
                                textCapitalization: TextCapitalization.words,
                                decoration: AppTheme.input('Full Name', Icons.person_outline),
                              ),
                              const SizedBox(height: 14),
                            ],
                            TextField(
                              controller: passController,
                              obscureText: hide,
                              onSubmitted: (_) => submit(),
                              decoration: AppTheme.input(
                                'Password',
                                Icons.lock_outline,
                                suffix: IconButton(
                                  icon: Icon(hide ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                                  onPressed: () => setState(() => hide = !hide),
                                ),
                              ),
                            ),
                            const SizedBox(height: 22),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: loading ? null : submit,
                                style: AppTheme.primaryButton(),
                                child: loading
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                      )
                                    : Text(isRegister ? 'CREATE ACCOUNT' : 'LOGIN'),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      const Text(
                        AppConfig.cafeteriaName,
                        style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}