import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/config/session.dart';

class AuthUser {
  AuthUser({required this.id, required this.name, required this.email});

  final int id;
  final String name;
  final String email;

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
        id: json['id'] as int,
        name: json['name'] as String,
        email: json['email'] as String,
      );
}

class AuthState {
  const AuthState({this.user, this.loading = false, this.error});

  final AuthUser? user;
  final bool loading;
  final String? error;

  AuthState copyWith({AuthUser? user, bool? loading, String? error, bool clearError = false}) {
    return AuthState(
      user: user ?? this.user,
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    _restoreSession();
    return const AuthState(loading: true);
  }

  Future<void> _restoreSession() async {
    final store = ref.read(sessionStoreProvider);
    final token = await store.readToken();
    if (token == null) {
      state = const AuthState();
      return;
    }
    ref.read(authTokenProvider.notifier).state = token;
    try {
      final res = await ref.read(apiClientProvider).get('/auth/me');
      state = AuthState(user: AuthUser.fromJson(res['user'] as Map<String, dynamic>));
    } catch (_) {
      await store.clear();
      ref.read(authTokenProvider.notifier).state = null;
      state = const AuthState();
    }
  }

  Future<void> register(String name, String email, String password) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final res = await ref.read(apiClientProvider).post('/auth/register', {
        'name': name,
        'email': email,
        'password': password,
      });
      await _onSuccess(res);
    } on ApiException catch (e) {
      state = state.copyWith(loading: false, error: e.message);
    }
  }

  Future<void> login(String email, String password) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final res = await ref.read(apiClientProvider).post('/auth/login', {
        'email': email,
        'password': password,
      });
      await _onSuccess(res);
    } on ApiException catch (e) {
      state = state.copyWith(loading: false, error: e.message);
    }
  }

  Future<void> logout() async {
    try {
      await ref.read(apiClientProvider).post('/auth/logout', {});
    } catch (_) {}
    await ref.read(sessionStoreProvider).clear();
    ref.read(authTokenProvider.notifier).state = null;
    state = const AuthState();
  }

  Future<void> _onSuccess(Map<String, dynamic> res) async {
    final token = res['token'] as String;
    await ref.read(sessionStoreProvider).saveToken(token);
    ref.read(authTokenProvider.notifier).state = token;
    state = AuthState(user: AuthUser.fromJson(res['user'] as Map<String, dynamic>));
  }
}

final authProvider = NotifierProvider<AuthController, AuthState>(AuthController.new);
