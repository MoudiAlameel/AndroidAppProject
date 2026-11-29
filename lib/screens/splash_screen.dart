import 'package:flutter/material.dart';

import '../routes.dart';
import '../theme/tamam_theme.dart';

/// Screen 1: Splash.
///
/// Shows the logo and a loading bar while the app starts, then opens
/// Welcome (first launch), Sign in (signed out) or Home/Today (signed in).
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progress = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    // Run the loading bar and the start-up checks at the same time, and wait
    // for both so the splash is always shown for at least 1.8 seconds.
    final results = await Future.wait<Object?>([
      _progress.forward().orCancel.catchError((_) {}),
      _decideNextRoute(),
    ]);
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(results[1]! as String);
  }

  /// Decides which screen opens after the splash.
  Future<String> _decideNextRoute() async {
    // TODO(coding team): open the local SQLite database here, for example
    //   await AppDatabase.instance.init();

    if (await _isFirstLaunch()) return Routes.welcome;
    if (await _isSignedIn()) return Routes.home;
    return Routes.signIn;
  }

  Future<bool> _isFirstLaunch() async {
    // TODO(coding team): read the flag that WelcomeScreen saves:
    //   final prefs = await SharedPreferences.getInstance();
    //   return prefs.getBool('seen_welcome') != true;
    return true;
  }

  Future<bool> _isSignedIn() async {
    // TODO(coding team): check Firebase Auth:
    //   return FirebaseAuth.instance.currentUser != null;
    return false;
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TamamColors.primary,
      body: SafeArea(
        child: SizedBox(
          width: double.infinity,
          child: Column(
            children: [
              const Spacer(flex: 3),
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: const BoxDecoration(
                    color: TamamColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: 52,
                  ),
                ),
              ),
              const SizedBox(height: 28),
              const Text(
                'TAMAM',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 40,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 3,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Student to-do planner',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 17,
                ),
              ),
              const Spacer(flex: 4),
              SizedBox(
                width: 160,
                child: AnimatedBuilder(
                  animation: _progress,
                  builder: (context, _) => ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: _progress.value,
                      minHeight: 4,
                      color: Colors.white,
                      backgroundColor: Colors.white.withValues(alpha: 0.3),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Loading your tasks...',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 56),
            ],
          ),
        ),
      ),
    );
  }
}
