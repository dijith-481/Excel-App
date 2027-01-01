import 'dart:async';

import 'package:excelapp2025/core/favorites/favorites_bloc.dart';
import 'package:excelapp2025/core/services/device_perf_service.dart';
import 'package:excelapp2025/core/favorites/favorites_event.dart';
import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/theme_cubit.dart';
import 'package:excelapp2025/features/discover/bloc/discover_bloc.dart';
import 'package:excelapp2025/features/discover/data/repository/event_repo.dart';
import 'package:excelapp2025/features/home/cubit/index_cubit.dart';
import 'package:excelapp2025/features/home/view/notifications/views/notifications_screen.dart';
import 'package:excelapp2025/features/navigation/main_navigation_screen.dart';
import 'package:excelapp2025/features/profile/bloc/profile_bloc.dart';
import 'package:excelapp2025/features/welcome/view/welcome_screen.dart';
import 'package:excelapp2025/firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

final GlobalKey<ScaffoldMessengerState> _rootMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  bool hasSeenOnboarding = false;
  ThemeMode initialThemeMode = ThemeMode.light;
  SharedPreferences? prefs;
  try {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]).timeout(const Duration(seconds: 2));
  } catch (e) {
    debugPrint('Orientation lock skipped: $e');
  }
  try {
    prefs = await SharedPreferences.getInstance()
        .timeout(const Duration(seconds: 2));
    hasSeenOnboarding = prefs.getBool('hasSeenOnboarding') ?? false;
    initialThemeMode = ThemeCubit.readInitial(prefs);
  } catch (e) {
    debugPrint('SharedPreferences init skipped/failed: $e');
  }
  DevicePerfService.instance
    ..init(prefs: prefs)
    ..onAutoDowngraded = () {
      final messenger = _rootMessengerKey.currentState;
      if (messenger == null) return;
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 92),
          duration: const Duration(seconds: 6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          content: const Text(
            'Switched to Low-Power Mode for smoother scrolling',
          ),
          action: SnackBarAction(
            label: 'Switch back',
            onPressed: () {
              DevicePerfService.instance.setManualTier(PerfTier.high);
            },
          ),
        ),
      );
    };
  unawaited(
    Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)
        .timeout(const Duration(seconds: 4))
        .then<void>((_) {}, onError: (e) {
      debugPrint('Firebase init skipped/failed: $e');
    }),
  );
  runApp(MyApp(
    showOnboarding: !hasSeenOnboarding,
    initialThemeMode: initialThemeMode,
  ));
}

class MyApp extends StatelessWidget {
  final bool showOnboarding;
  final ThemeMode? initialThemeMode;

  const MyApp({
    super.key,
    this.showOnboarding = true,
    this.initialThemeMode,
  });

  @override
  Widget build(BuildContext context) {
    final safeInitialMode = initialThemeMode ?? ThemeMode.light;
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => ThemeCubit(initialMode: safeInitialMode)),
        BlocProvider(create: (_) => IndexCubit()),
        BlocProvider(create: (_) => DiscoverBloc(eventRepo: EventRepo())),
        BlocProvider(create: (_) => FavoritesBloc()..add(LoadFavoritesEvent())),
        BlocProvider(create: (_) => ProfileBloc()),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          final isDark = themeMode == ThemeMode.dark;
          SystemChrome.setSystemUIOverlayStyle(
            (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
                .copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: Colors.transparent,
              systemNavigationBarDividerColor: Colors.transparent,
              systemNavigationBarContrastEnforced: false,
              statusBarIconBrightness:
                  isDark ? Brightness.light : Brightness.dark,
              systemNavigationBarIconBrightness:
                  isDark ? Brightness.light : Brightness.dark,
            ),
          );
          return MaterialApp(
            scaffoldMessengerKey: _rootMessengerKey,
            debugShowCheckedModeBanner: false,
            title: 'Excel 2026',
            theme: ExcelTheme.light(),
            darkTheme: ExcelTheme.dark(),
            themeMode: themeMode,
            // Switch instantaneously so every Theme.of(context).brightness
            // consumer and surface token flips atomically on frame 0 (no
            // mid-lerp grey frames or stale dark/light wallpaper checks).
            themeAnimationDuration: Duration.zero,
            // Never layer `/welcome` underneath `/home`: when onboarding is
            // already completed, `/` itself IS `MainNavigationScreen`!
            home: showOnboarding
                ? const WelcomeScreen()
                : const MainNavigationScreen(),
            routes: {
              '/welcome': (context) => const WelcomeScreen(),
              '/home': (context) => const MainNavigationScreen(),
              '/notifications': (context) => const NotificationsScreen(),
            },
          );
        },
      ),
    );
  }
}
