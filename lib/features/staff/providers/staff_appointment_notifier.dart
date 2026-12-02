import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/app_failure.dart';
import '../../auth/auth_notifier.dart';

class StaffAppointmentState {
  final List<Map<String, dynamic>> queue;
  final bool isLoading;
  final String? error;

  const StaffAppointmentState({
    this.queue = const [],
    this.isLoading = false,
    this.error,
  });

  StaffAppointmentState copyWith({
    List<Map<String, dynamic>>? queue,
    bool? isLoading,
    String? error,
  }) {
    return StaffAppointmentState(
      queue: queue ?? this.queue,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class StaffAppointmentNotifier extends StateNotifier<StaffAppointmentState> {
  final ApiClient _apiClient;

  StaffAppointmentNotifier(this._apiClient)
    : super(const StaffAppointmentState());

  Future<void> fetchQueue({bool silent = false}) async {
    state = state.copyWith(isLoading: silent ? false : true, error: null);
    try {
      final response = await _apiClient.get(
        '/api/appointments',
        queryParams: {'status': 'pending'},
      );
      final appointments = (response as List).cast<Map<String, dynamic>>();
      appointments.sort((a, b) {
        final aTime = DateTime.tryParse(a['requested_time'] as String? ?? '');
        final bTime = DateTime.tryParse(b['requested_time'] as String? ?? '');
        if (aTime == null || bTime == null) return 0;
        return aTime.compareTo(bTime);
      });
      state = state.copyWith(queue: appointments, isLoading: false);
    } on AppFailure catch (error) {
      state = state.copyWith(isLoading: false, error: error.message);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        error: 'An unexpected error occurred.',
      );
    }
  }

  Future<bool> assignCounselor(String appointmentId) async {
    try {
      // TODO: Replace placeholder counselor ID 3 with a counselor picker.
      await _apiClient.post(
        '/api/appointments/$appointmentId/assign',
        body: const {'counselorId': 3},
      );
      await fetchQueue(silent: true);
      return true;
    } on AppFailure catch (error) {
      if (kDebugMode) print('Assign failed: ${error.message}');
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> cancelAppointment(String appointmentId) async {
    try {
      await _apiClient.post('/api/appointments/$appointmentId/cancel');
      await fetchQueue(silent: true);
      return true;
    } on AppFailure catch (error) {
      if (kDebugMode) print('Cancel failed: ${error.message}');
      return false;
    } catch (_) {
      return false;
    }
  }
}

final staffAppointmentProvider =
    StateNotifierProvider<StaffAppointmentNotifier, StaffAppointmentState>((
      ref,
    ) {
      final notifier = StaffAppointmentNotifier(ref.read(apiClientProvider));
      final authState = ref.read(authNotifierProvider);
      if (authState.isLoggedIn && authState.role == 'intake_staff') {
        notifier.fetchQueue();
      }
      return notifier;
    });
