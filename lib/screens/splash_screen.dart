import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../db/database_helper.dart';
import '../main.dart';
import '../models/user_model.dart';
import '../theme/app_theme.dart';
import 'login_screen.dart';

/// Branded in-app splash screen that runs for ~1.5 seconds while checking
/// SharedPreferences for a saved user session, then routes with stack cleared.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _bootAndNavigate();
  }

  /// Checks the saved user ID while enforcing a ~1.5 second splash display.
  Future<void> _bootAndNavigate() async {
    final List<Object?> results = await Future.wait<Object?>(<Future<Object?>>[
      _restoreSession(),
      Future<void>.delayed(const Duration(milliseconds: 1500)),
    ]);

    if (!mounted) return;

    final UserModel? user = results.first as UserModel?;
    final Widget destination =
        user != null ? MainShell(currentUser: user) : const LoginScreen();

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => destination,
      ),
      (Route<dynamic> route) => false,
    );
  }

  /// Reads the persisted user ID and confirms the account still exists in SQLite.
  Future<UserModel?> _restoreSession() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final int? savedUserId = prefs.getInt(DatabaseHelper.sessionUserIdKey);
    if (savedUserId == null) {
      return null;
    }

    final UserModel? user =
        await DatabaseHelper.instance.getUserById(savedUserId);
    if (user == null) {
      // Clean up stale session ID if database was cleared or account deleted.
      await prefs.remove(DatabaseHelper.sessionUserIdKey);
    }
    return user;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Centered rounded app logo (120x120, preserved aspect ratio).
                ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: Image.asset(
                    'assets/logo.png',
                    width: 120,
                    height: 120,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => Container(
                      width: 120,
                      height: 120,
                      color: AppTheme.accent,
                      child: const Icon(
                        Icons.account_balance_wallet_rounded,
                        color: Colors.black,
                        size: 56,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'Pocket Kharcha',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Track every rupee',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.textSecondary,
                        fontSize: 14,
                      ),
                ),
                const SizedBox(height: 44),
                // Centered small neon green loading indicator.
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppTheme.accent,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}