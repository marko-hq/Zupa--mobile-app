import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../core/constants.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import '../utils/fingerprint.dart';
import 'workspace_provider.dart';
import 'posts_provider.dart';
import 'prompt_provider.dart';
import 'preferences_provider.dart';
import 'dashboard_provider.dart';
import 'content_ideas_provider.dart';

class AuthState {
  final User? user;
  final String? token;
  final bool isLoading;
  final String? error;

  const AuthState({
    this.user,
    this.token,
    this.isLoading = false,
    this.error,
  });

  AuthState copyWith({
    User? user,
    String? token,
    bool? isLoading,
    String? error,
    bool clearToken = false,
    bool clearUser = false,
    bool clearError = false,
  }) =>
      AuthState(
        user: clearUser ? null : (user ?? this.user),
        token: clearToken ? null : (token ?? this.token),
        isLoading: isLoading ?? this.isLoading,
        error: clearError ? null : (error ?? this.error),
      );
}

class AuthNotifier extends Notifier<AuthState> {
  final _api = ApiService();
  final _storage = const FlutterSecureStorage();
  final _fingerprint = FingerprintService();

  @override
  AuthState build() {
    _api.onUnauthorized = logout;
    Future.microtask(_initialize);
    return const AuthState(isLoading: true);
  }

  Future<void> _initialize() async {
    try {
      final token = await _storage.read(key: kSecureStorageTokenKey);
      if (token != null) {
        setApiToken(token);
        final user = await _api.getMe();
        state = AuthState(user: user, token: token);
      } else {
        state = const AuthState();
      }
    } catch (_) {
      await _storage.delete(key: kSecureStorageTokenKey);
      setApiToken(null);
      state = const AuthState();
    }
  }

  Future<void> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final data = await _api.login(
        email: email,
        password: password,
        rememberMe: rememberMe,
      );
      final token = data['access_token'] as String;
      final user = User.fromJson(data['user'] as Map<String, dynamic>);

      await _storage.write(key: kSecureStorageTokenKey, value: token);
      setApiToken(token);

      state = AuthState(user: user, token: token);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> loginWithGoogle(String code) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final data = await _api.googleCallback(code);
      final token = data['access_token'] as String;
      final user = User.fromJson(data['user'] as Map<String, dynamic>);

      await _storage.write(key: kSecureStorageTokenKey, value: token);
      setApiToken(token);

      state = AuthState(user: user, token: token);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> register({
    required String email,
    required String password,
    required String fullName,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _api.register(email: email, password: password, fullName: fullName);
      state = state.copyWith(isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> logout() async {
    state = state.copyWith(isLoading: true);
    try {
      await _api.logout();
    } catch (_) {}
    await _storage.delete(key: kSecureStorageTokenKey);
    setApiToken(null);
    // Clear all provider state to prevent stale data on re-login
    ref.invalidate(workspaceProvider);
    ref.invalidate(postsProvider);
    ref.invalidate(generationProvider);
    ref.invalidate(promptProvider);
    ref.invalidate(preferencesProvider);
    ref.invalidate(dashboardProvider);
    ref.invalidate(contentIdeasProvider);
    state = const AuthState();
  }

  Future<void> refreshUser() async {
    try {
      final user = await _api.getMe();
      state = state.copyWith(user: user);
    } catch (_) {}
  }

  Future<void> updateProfile({String? fullName, String? avatarUrl}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await _api.updateMe(fullName: fullName, avatarUrl: avatarUrl);
      state = state.copyWith(user: user, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<String?> submitFingerprint() async {
    try {
      final fp = await _fingerprint.getFingerprint();
      final result = await _api.submitFingerprint(fp);
      return result['trial_status'] as String?;
    } catch (_) {
      return null;
    }
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);

final authStateProvider = Provider<AuthState>((ref) => ref.watch(authProvider));

final currentUserProvider = Provider<User?>((ref) => ref.watch(authProvider).user);
