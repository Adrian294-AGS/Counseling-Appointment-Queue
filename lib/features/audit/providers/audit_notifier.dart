import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/app_failure.dart';
import '../../auth/auth_notifier.dart';

class AuditLogState {
  final List<Map<String, dynamic>> logs;
  final bool isLoading;
  final String? error;

  const AuditLogState({
    this.logs = const [],
    this.isLoading = false,
    this.error,
  });

  AuditLogState copyWith({
    List<Map<String, dynamic>>? logs,
    bool? isLoading,
    String? error,
  }) {
    return AuditLogState(
      logs: logs ?? this.logs,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class AuditLogNotifier extends StateNotifier<AuditLogState> {
  final ApiClient _apiClient;

  AuditLogNotifier(this._apiClient) : super(const AuditLogState());

  Future<void> fetchLogs() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _apiClient.get('/api/audit');
      final list = (response as List).cast<Map<String, dynamic>>();
      state = state.copyWith(logs: list, isLoading: false);
    } on AppFailure catch (e) {
      state = state.copyWith(isLoading: false, error: e.message);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'An unexpected error occurred.',
      );
    }
  }
}

final auditLogProvider = StateNotifierProvider<AuditLogNotifier, AuditLogState>(
  (ref) {
    final apiClient = ref.read(apiClientProvider);
    final notifier = AuditLogNotifier(apiClient);

    final authState = ref.read(authNotifierProvider);
    if (authState.isLoggedIn &&
        (authState.role == 'intake_staff' || authState.role == 'counselor')) {
      notifier.fetchLogs();
    }

    return notifier;
  },
);
