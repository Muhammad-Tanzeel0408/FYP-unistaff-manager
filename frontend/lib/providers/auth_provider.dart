import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';
import 'dart:convert';

class AuthNotifier extends StateNotifier<AuthState> {
  final ApiService _apiService;
  final StorageService _storageService;

  AuthNotifier(this._apiService, this._storageService) : super(AuthState.initial()) {
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    final token = await _storageService.getToken();
    final userJson = await _storageService.getUser();
    
    if (token != null && userJson != null) {
      try {
        final user = User.fromJson(jsonDecode(userJson));
        state = AuthState.authenticated(user);
      } catch (e) {
        await _storageService.clearAll();
        state = AuthState.unauthenticated();
      }
    } else {
      state = AuthState.unauthenticated();
    }
  }

  Future<bool> login(String email, String password) async {
    try {
      state = AuthState.loading();
      final response = await _apiService.login(email, password);
      
      final token = response['accessToken'] as String;
      final user = User.fromJson(response['user'] as Map<String, dynamic>);
      
      await _storageService.saveToken(token);
      await _storageService.saveUser(jsonEncode(user.toJson()));
      
      state = AuthState.authenticated(user);
      return true;
    } catch (e) {
      state = AuthState.error(e.toString());
      return false;
    }
  }

  Future<void> logout() async {
    await _storageService.clearAll();
    state = AuthState.unauthenticated();
  }
}

class AuthState {
  final bool isLoading;
  final User? user;
  final String? error;
  final bool isAuthenticated;

  AuthState({
    required this.isLoading,
    this.user,
    this.error,
    required this.isAuthenticated,
  });

  factory AuthState.initial() {
    return AuthState(
      isLoading: true,
      isAuthenticated: false,
    );
  }

  factory AuthState.loading() {
    return AuthState(
      isLoading: true,
      isAuthenticated: false,
    );
  }

  factory AuthState.authenticated(User user) {
    return AuthState(
      isLoading: false,
      user: user,
      isAuthenticated: true,
    );
  }

  factory AuthState.unauthenticated() {
    return AuthState(
      isLoading: false,
      isAuthenticated: false,
    );
  }

  factory AuthState.error(String error) {
    return AuthState(
      isLoading: false,
      error: error,
      isAuthenticated: false,
    );
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.read(apiServiceProvider), ref.read(storageServiceProvider));
});

final apiServiceProvider = Provider<ApiService>((ref) => ApiService());
final storageServiceProvider = Provider<StorageService>((ref) => StorageService());

