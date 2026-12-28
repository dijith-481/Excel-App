import 'dart:async';
import 'dart:ui';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/core/widgets/frosted_glass.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:in_app_update/in_app_update.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animationController;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.6, curve: ExcelMotion.easeOut),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.7, curve: ExcelMotion.spring),
      ),
    );

    _animationController.forward();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    final hasInternet = await _checkInternetConnection();
    if (!hasInternet) {
      if (mounted) _showNoInternetDialog();
      return;
    }
    _checkForUpdate();
  }

  Future<bool> _checkInternetConnection() async {
    try {
      final connectivityResults = await Connectivity().checkConnectivity();
      return connectivityResults.isNotEmpty &&
          !connectivityResults.contains(ConnectivityResult.none);
    } catch (e) {
      return false;
    }
  }

  void _showNoInternetDialog() {
    final scheme = context.excelColors;
    final surfaces = context.excelSurfaces;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: FrostedGlassContainer(
          borderRadius: ExcelRadius.xlAll,
          color: surfaces.glassCardBackground,
          borderWidth: 0,
          padding: const EdgeInsets.all(ExcelSpacing.lg),
          boxShadow: [
            BoxShadow(
              color: surfaces.ambientShadow,
              blurRadius: 32,
              offset: const Offset(0, 12),
            ),
          ],
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(ExcelSpacing.md),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.primary.withValues(alpha: 0.10),
                ),
                child: HugeIcon(
                  icon: HugeIcons.strokeRoundedWifiOff01,
                  color: scheme.primary,
                  size: 36,
                ),
              ),
              const SizedBox(height: ExcelSpacing.md),
              Text(
                'No internet connection',
                style: ExcelTypography.titleLg(color: scheme.onSurface),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: ExcelSpacing.sm),
              Text(
                'Please check your connection and try again.',
                style: ExcelTypography.bodyMd(color: scheme.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: ExcelSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => SystemNavigator.pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: scheme.primary,
                        side: BorderSide(
                          color: scheme.primary.withValues(alpha: 0.25),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: ExcelRadius.pill,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: Text(
                        'Exit',
                        style: ExcelTypography.labelLg(color: scheme.primary),
                      ),
                    ),
                  ),
                  const SizedBox(width: ExcelSpacing.sm + 4),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        Navigator.pop(context);
                        final hasInternet = await _checkInternetConnection();
                        if (hasInternet) {
                          _checkForUpdate();
                        } else if (mounted) {
                          _showNoInternetDialog();
                        }
                      },
                      child: Text(
                        'Retry',
                        style: ExcelTypography.labelLg(color: scheme.onPrimary),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _checkForUpdate() async {
    try {
      final updateInfo = await InAppUpdate.checkForUpdate();
      if (updateInfo.updateAvailability == UpdateAvailability.updateAvailable) {
        await InAppUpdate.performImmediateUpdate();
        _navigateToWelcome();
      } else {
        _navigateToWelcome();
      }
    } catch (e) {
      _navigateToWelcome();
    }
  }

  void _navigateToWelcome() {
    Timer(const Duration(milliseconds: 2200), () {
      if (mounted) {
        Navigator.pushReplacementNamed(context, '/welcome');
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final surfaces = context.excelSurfaces;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: surfaces.onboardingBase,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Soft ambient Multiverse aura
          Positioned(
            top: -120,
            right: -80,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 70, sigmaY: 70),
              child: Container(
                width: 320,
                height: 320,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: ExcelColors.brandMagenta.withValues(
                    alpha: isDark ? 0.28 : 0.14,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -100,
            left: -90,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 70, sigmaY: 70),
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: ExcelColors.brandCoral.withValues(
                    alpha: isDark ? 0.22 : 0.12,
                  ),
                ),
              ),
            ),
          ),
          Center(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset(
                      isDark ? ExcelAssets.logoWhite : ExcelAssets.logoLockup,
                      width: 210,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(height: ExcelSpacing.xl),
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          scheme.primary.withValues(alpha: 0.72),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
