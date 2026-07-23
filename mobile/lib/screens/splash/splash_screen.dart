import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../providers/auth_provider.dart';
import '../../themes/app_colors.dart';
import '../auth/login_screen.dart';
import '../home_shell.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();
  late final Animation<double> _scale = CurvedAnimation(parent: _controller, curve: Curves.elasticOut);
  late final Animation<double> _fade = CurvedAnimation(parent: _controller, curve: Curves.easeIn);

  @override
  void initState() {
    super.initState();
    _navigateWhenReady();
  }

  Future<void> _navigateWhenReady() async {
    final auth = context.read<AuthProvider>();
    final minimumWait = Future.delayed(AppConstants.splashDuration);

    // Wait for both the minimum splash duration AND session restoration,
    // whichever takes longer, so the splash never flashes shorter than 3s
    // but also never proceeds before we know if the user is logged in.
    await Future.wait([
      minimumWait,
      Future.doWhile(() async {
        await Future.delayed(const Duration(milliseconds: 100));
        return auth.status == AuthStatus.unknown;
      }),
    ]);

    if (!mounted) return;
    final isAuthenticated = context.read<AuthProvider>().status == AuthStatus.authenticated;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => isAuthenticated ? const HomeShell() : const LoginScreen()),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: AppColors.gradientGreen,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ScaleTransition(
                scale: _scale,
                child: Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.shield_moon_rounded, size: 72, color: Colors.white),
                ),
              ),
              const SizedBox(height: 28),
              FadeTransition(
                opacity: _fade,
                child: Column(
                  children: [
                    const Text(
                      AppConstants.appName,
                      style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      AppConstants.appTagline,
                      style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.85)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 48),
              FadeTransition(
                opacity: _fade,
                child: const SizedBox(
                  width: 32,
                  height: 32,
                  child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.only(bottom: 24, top: 8),
        color: Colors.transparent,
        child: FadeTransition(
          opacity: _fade,
          child: Text(
            AppConstants.developerInfo,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.primaryGreenDark.withOpacity(0.6)),
          ),
        ),
      ),
    );
  }
}
