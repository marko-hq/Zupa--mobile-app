import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';
import '../models/user.dart';
import '../services/api_service.dart';

// ─── Theme Provider ───────────────────────────────────────────────────────

class ThemeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    Future.microtask(_load);
    return ThemeMode.dark;
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(kSharedPrefThemeKey);
    if (saved == 'light') {
      state = ThemeMode.light;
    } else if (saved == 'system') {
      state = ThemeMode.system;
    } else {
      state = ThemeMode.dark;
    }
  }

  Future<void> setTheme(ThemeMode mode) async {
    state = mode;
    final prefs = await SharedPreferences.getInstance();
    switch (mode) {
      case ThemeMode.light:
        await prefs.setString(kSharedPrefThemeKey, 'light');
      case ThemeMode.system:
        await prefs.setString(kSharedPrefThemeKey, 'system');
      case ThemeMode.dark:
        await prefs.setString(kSharedPrefThemeKey, 'dark');
    }
  }

  void toggle() {
    setTheme(state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);
  }
}

final themeNotifierProvider =
    NotifierProvider<ThemeNotifier, ThemeMode>(ThemeNotifier.new);

final themeModeProvider = Provider<ThemeMode>((ref) {
  return ref.watch(themeNotifierProvider);
});

// ─── User Preferences Provider ────────────────────────────────────────────

class PreferencesState {
  final UserPreferences? preferences;
  final bool isLoading;
  final String? error;

  const PreferencesState({
    this.preferences,
    this.isLoading = false,
    this.error,
  });

  PreferencesState copyWith({
    UserPreferences? preferences,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) =>
      PreferencesState(
        preferences: preferences ?? this.preferences,
        isLoading: isLoading ?? this.isLoading,
        error: clearError ? null : (error ?? this.error),
      );
}

class PreferencesNotifier extends Notifier<PreferencesState> {
  final _api = ApiService();

  @override
  PreferencesState build() => const PreferencesState();

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final prefs = await _api.getPreferences().timeout(
        const Duration(seconds: 10),
        onTimeout: () => throw 'Request timed out',
      );
      state = state.copyWith(preferences: prefs, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> update(Map<String, dynamic> data) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final prefs = await _api.updatePreferences(data);
      state = state.copyWith(preferences: prefs, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }
}

final preferencesProvider =
    NotifierProvider<PreferencesNotifier, PreferencesState>(
        PreferencesNotifier.new);
