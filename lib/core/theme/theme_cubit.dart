import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persisted light/dark theme controller for the Excel 2026 Multiverse app.
class ThemeCubit extends Cubit<ThemeMode> {
  static const String _prefKey = 'excel_theme_mode';

  ThemeCubit({ThemeMode initialMode = ThemeMode.light}) : super(initialMode);

  bool get isDark => state == ThemeMode.dark;

  Future<void> toggle() => setMode(isDark ? ThemeMode.light : ThemeMode.dark);

  Future<void> setMode(ThemeMode mode) async {
    if (state == mode) return;
    emit(mode);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, mode == ThemeMode.dark ? 'dark' : 'light');
    } catch (_) {
      // Non-fatal: theme still switches immediately in memory.
    }
  }

  static ThemeMode readInitial(SharedPreferences? prefs) {
    final saved = prefs?.getString(_prefKey);
    return saved == 'dark' ? ThemeMode.dark : ThemeMode.light;
  }
}
