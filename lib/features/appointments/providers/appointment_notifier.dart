import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/app_failure.dart';
import '../../auth/auth_notifier.dart';

class AppointmentState {
  final List<Map<String, dynamic>> appointments;
  final bool isLoading;
  final String? error;

  const AppointmentState({
    this.appointments = const [],
    this.isLoading = false,
    this.error,
  });

  AppointmentState copyWith({
    List<Map<String, dynamic>>? appointments,
    bool? isLoading,
    String? error,
  }) {
    return AppointmentState(
      appointments: appointments ?? this.appointments,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class AppointmentNotifier extends StateNotifier<AppointmentState> {
  final ApiClient _apiClient;

  AppointmentNotifier(this._apiClient) : super(const AppointmentState());

  Future<void> fetchAppointments({bool silent = false}) async {
    state = state.copyWith(isLoading: silent ? false : true, error: null);
    try {
      final response = await _apiClient.get('/api/appointments');
      // Backend returns a JSON array for students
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

  Future<bool> requestAppointment(
    String category,
    DateTime requestedTime,
  ) async {
    try {
      await _apiClient.post(
        '/api/appointments',
        body: {
          'reasonCategory': category,
          'requestedTime': requestedTime.toIso8601String(),
        },
      );
      await fetchAppointments();
      return true;
    } on AppFailure catch (e) {
      if (kDebugMode) print('Request failed: ${e.message}');
      return false;
    } catch (e) {
      return false;
    }
  }

  Future<bool> cancelAppointment(String id) async {
    try {
      await _apiClient.post('/api/appointments/$id/cancel');
      await fetchAppointments();
      return true;
    } on AppFailure catch (e) {
      if (kDebugMode) print('Cancel failed: ${e.message}');
      return false;
    } catch (e) {
      return false;
    }
  }
}

final appointmentProvider =
    StateNotifierProvider<AppointmentNotifier, AppointmentState>((ref) {
      final apiClient = ref.read(apiClientProvider);
      final notifier = AppointmentNotifier(apiClient);

      // Auto-fetch when provider is initialized and user is logged in
      final authState = ref.read(authNotifierProvider);
      if (authState.isLoggedIn) {
        notifier.fetchAppointments();
      }

      return notifier;
    });
