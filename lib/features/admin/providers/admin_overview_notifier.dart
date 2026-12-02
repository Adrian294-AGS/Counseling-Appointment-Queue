import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/app_failure.dart';
import '../../auth/auth_notifier.dart';

class AdminOverviewState {
  final Map<String, dynamic>? overview;
  final bool isLoading;
  final String? error;

  const AdminOverviewState({
    this.overview,
    this.isLoading = false,
    this.error,
  });

  AdminOverviewState copyWith({
    Map<String, dynamic>? overview,
    bool? isLoading,
    String? error,
  }) {
    return AdminOverviewState(
      overview: overview ?? this.overview,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class AdminOverviewNotifier extends StateNotifier<AdminOverviewState> {
  AdminOverviewNotifier(this._ref) : super(const AdminOverviewState());

  final Ref _ref;

  Future<void> fetchOverview({bool silent = false}) async {
    state = state.copyWith(isLoading: !silent, error: null);
    try {
      final response = await _ref
          .read(apiClientProvider)
          .get('/api/admin/overview') as Map<String, dynamic>;
      state = state.copyWith(overview: response, isLoading: false);
    } on AppFailure catch (error) {
      state = state.copyWith(isLoading: false, error: error.message);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        error: 'Could not load the admin overview.',
      );
    }
  }
}

final adminOverviewProvider =
    StateNotifierProvider<AdminOverviewNotifier, AdminOverviewState>((ref) {
  final notifier = AdminOverviewNotifier(ref);
  if (ref.read(authNotifierProvider).role == 'admin') {
    notifier.fetchOverview();
  }
  return notifier;
});
