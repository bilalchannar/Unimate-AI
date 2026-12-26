import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../l10n/tr.dart';
import '../controllers/auth_controller.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.authReturn = false});
  final bool authReturn;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final AuthController _authController = AuthController();

  @override
  void initState() {
    super.initState();
    _checkLogin();
  }

  Future<void> _checkLogin() async {
    if (widget.authReturn &&
        _authController.currentUser == null &&
        !Uri.base.queryParameters.containsKey('error')) {
      try {
        await _authController.authenticationChanges
            .firstWhere((user) => user != null)
            .timeout(const Duration(seconds: 12));
      } catch (_) {
        // Failed or cancelled exchange falls back to login.
      }
    }
    if (!mounted) return;
    final signedIn = _authController.currentUser != null;
    // The profile loads while the logo is on screen.
    await Future.wait([
      if (signedIn) _authController.loadCurrentStudentProfile(),
      if (!widget.authReturn)
        Future<void>.delayed(const Duration(milliseconds: 900)),
    ]);
    if (!mounted) return;
    if (signedIn) {
      final payment = AppRoutes.paymentReturn;
      AppRoutes.paymentReturn = null;
      context.go(
        !_authController.isProfileCompleted
            ? AppRoutes.profileSetup
            : payment != null
            ? '${AppRoutes.plans}?payment=$payment'
            : AppRoutes.dashboard,
      );
    } else {
      context.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.authReturn) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        body: Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: AppColors.signatureGradient,
          ),
          child: Stack(
            children: [
              SafeArea(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        'assets/images/unimate_splash_logo.png',
                        width: 178,
                        height: 185,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.high,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        tr('Your Smart University Companion'),
                        style: TextStyle(color: Colors.white, fontSize: 15),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
              const Positioned(
                bottom: 78,
                left: 0,
                right: 0,
                child: Center(child: SplashProgress()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SplashProgress extends StatelessWidget {
  const SplashProgress({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 52,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: const LinearProgressIndicator(
          minHeight: 4,
          backgroundColor: Color(0x99FFFFFF),
          color: Colors.white,
        ),
      ),
    );
  }
}
