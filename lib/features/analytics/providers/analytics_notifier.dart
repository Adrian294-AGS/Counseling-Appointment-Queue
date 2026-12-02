import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/app_failure.dart';
import '../../auth/auth_notifier.dart';

class AnalyticsState {
  final int totalAppointments;
  final List<Map<String, dynamic>> byStatus;
  final List<Map<String, dynamic>> byCategory;
  final List<Map<String, dynamic>> recentActivity;
  final bool isLoading;
  final String? error;

  const AnalyticsState({
    this.totalAppointments = 0,
    this.byStatus = const [],
    this.byCategory = const [],
    this.recentActivity = const [],
    this.isLoading = false,
    this.error,
  });

  AnalyticsState copyWith({
    int? totalAppointments,
    List<Map<String, dynamic>>? byStatus,
    List<Map<String, dynamic>>? byCategory,
    List<Map<String, dynamic>>? recentActivity,
    bool? isLoading,
    String? error,
  }) {
    return AnalyticsState(
      totalAppointments: totalAppointments ?? this.totalAppointments,
      byStatus: byStatus ?? this.byStatus,
      byCategory: byCategory ?? this.byCategory,
      recentActivity: recentActivity ?? this.recentActivity,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class AnalyticsNotifier extends StateNotifier<AnalyticsState> {
  final ApiClient _apiClient;

  AnalyticsNotifier(this._apiClient) : super(const AnalyticsState());

  Future<void> fetchAnalytics() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _apiClient.get('/api/analytics/summary');
      state = state.copyWith(
        totalAppointments: response['totalAppointments'] as int? ?? 0,
        byStatus:
            (response['byStatus'] as List?)?.cast<Map<String, dynamic>>() ?? [],
        byCategory:
            (response['byCategory'] as List?)?.cast<Map<String, dynamic>>() ??
            [],
        recentActivity:
            (response['recentActivity'] as List?)
                ?.cast<Map<String, dynamic>>() ??
            [],
        isLoading: false,
      );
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

final analyticsProvider =
    StateNotifierProvider<AnalyticsNotifier, AnalyticsState>((ref) {
      final apiClient = ref.read(apiClientProvider);
      final notifier = AnalyticsNotifier(apiClient);

      final authState = ref.read(authNotifierProvider);
      if (authState.isLoggedIn &&
          (authState.role == 'intake_staff' || authState.role == 'counselor')) {
        notifier.fetchAnalytics();
      }

      return notifier;
    });
