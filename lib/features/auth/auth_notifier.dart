import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/app_failure.dart';

class AuthState {
  final bool isLoggedIn;
  final String? token;
  final String? role;
  final String? displayCode;
  final bool mustChangePassword;
  final AppFailure? error;
  final bool isLoading;

  const AuthState({
    this.isLoggedIn = false,
    this.token,
    this.role,
    this.displayCode,
    this.mustChangePassword = false,
    this.error,
    this.isLoading = false,
  });

  AuthState copyWith({
    bool? isLoggedIn,
    String? token,
    String? role,
    String? displayCode,
    bool? mustChangePassword,
    AppFailure? error,
    bool? isLoading,
  }) {
    return AuthState(
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
      token: token ?? this.token,
      role: role ?? this.role,
      displayCode: displayCode ?? this.displayCode,
      mustChangePassword: mustChangePassword ?? this.mustChangePassword,
      error: error,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final ApiClient _apiClient;

  AuthNotifier(this._apiClient) : super(const AuthState());

  Future<bool> login(String username, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _apiClient.post(
        '/api/auth/login',
        body: {'username': username, 'password': password},
      );

      final token = response['token'] as String;
      final user = response['user'] as Map<String, dynamic>;

      _apiClient.setToken(token);

      state = state.copyWith(
        isLoggedIn: true,
        token: token,
        role: user['role'] as String?,
        displayCode: user['display_code'] as String?,
        mustChangePassword: user['must_change_password'] as bool? ?? false,
        isLoading: false,
      );
      return true;
    } on AppFailure catch (e) {
      state = state.copyWith(isLoading: false, error: e);
      return false;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: const NetworkFailure('An unexpected error occurred.'),
      );
      return false;
    }
  }

  Future<bool> register({
    required String username,
    required String password,
    required String studentId,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _apiClient.post(
        '/api/auth/register',
        body: {
          'username': username,
          'password': password,
          'studentId': studentId,
        },
      );
      state = state.copyWith(isLoading: false);
      return true;
    } on AppFailure catch (e) {
      state = state.copyWith(isLoading: false, error: e);
      return false;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: const NetworkFailure('An unexpected error occurred.'),
      );
      return false;
    }
  }

  void logout() {
    _apiClient.clearToken();
    state = const AuthState();
  }
}

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());
final authNotifierProvider = StateNotifierProvider<AuthNotifier, AuthState>((
  ref,
) {
  return AuthNotifier(ref.read(apiClientProvider));
});
