import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/app_failure.dart';
import '../../auth/auth_notifier.dart';

class CounselorAppointmentState {
  final List<Map<String, dynamic>> appointments;
  final bool isLoading;
  final String? error;

  const CounselorAppointmentState({
    this.appointments = const [],
    this.isLoading = false,
    this.error,
  });

  CounselorAppointmentState copyWith({
    List<Map<String, dynamic>>? appointments,
    bool? isLoading,
    String? error,
  }) {
    return CounselorAppointmentState(
      appointments: appointments ?? this.appointments,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class CounselorAppointmentNotifier
    extends StateNotifier<CounselorAppointmentState> {
  final ApiClient _apiClient;

  CounselorAppointmentNotifier(this._apiClient)
    : super(const CounselorAppointmentState());

  Future<void> fetchAssignments({bool silent = false}) async {
    state = state.copyWith(isLoading: silent ? false : true, error: null);
    try {
      final response = await _apiClient.get('/api/appointments/my-assignments');
      final list = (response as List).cast<Map<String, dynamic>>();
      state = state.copyWith(appointments: list, isLoading: false);
    } on AppFailure catch (e) {
      state = state.copyWith(isLoading: false, error: e.message);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'An unexpected error occurred.',
      );
    }
  }

  Future<bool> resolveAppointment(String id, {String? notes}) async {
    try {
      await _apiClient.post(
        '/api/appointments/$id/resolve',
        body: {if (notes != null && notes.isNotEmpty) 'notes': notes},
      );
      await fetchAssignments();
      return true;
    } on AppFailure catch (e) {
      if (kDebugMode) print('Resolve failed: ${e.message}');
      return false;
    } catch (e) {
      return false;
    }
  }
}

final counselorAppointmentProvider =
    StateNotifierProvider<
      CounselorAppointmentNotifier,
      CounselorAppointmentState
    >((ref) {
      final apiClient = ref.read(apiClientProvider);
      final notifier = CounselorAppointmentNotifier(apiClient);

      final authState = ref.read(authNotifierProvider);
      if (authState.isLoggedIn && authState.role == 'counselor') {
        notifier.fetchAssignments();
      }

      return notifier;
    });
