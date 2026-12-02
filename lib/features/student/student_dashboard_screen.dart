import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/appointment_utils.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/widgets/app_page.dart';
import '../../core/widgets/app_states.dart';
import '../../core/widgets/appointment_card.dart';
import '../../core/widgets/live_indicator.dart';
import '../auth/auth_notifier.dart';
import '../appointments/providers/appointment_notifier.dart';

class StudentDashboardScreen extends ConsumerStatefulWidget {
  const StudentDashboardScreen({super.key});

  @override
  ConsumerState<StudentDashboardScreen> createState() =>
      _StudentDashboardScreenState();
}

class _StudentDashboardScreenState
    extends ConsumerState<StudentDashboardScreen> {
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    _pollingTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) {
        ref.read(appointmentProvider.notifier).fetchAppointments(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> _showRequestDialog() async {
    String category = 'Academic';
    var requestedTime = nextFullHour();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Request Appointment'),
              content: SizedBox(
                width: 420,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: category,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: const ['Academic', 'Personal', 'Career']
                          .map(
                            (value) => DropdownMenuItem(
                              value: value,
                              child: Text(value),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => category = value);
                        }
                      },
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.schedule_outlined),
                      title: Text(
                        formatAppointmentDateTimeValue(requestedTime),
                      ),
                      subtitle: const Text('Preferred Date & Time'),
                      onTap: () async {
                        final date = await showDatePicker(
                          context: dialogContext,
                          initialDate: requestedTime,
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(
                            const Duration(days: 90),
                          ),
                        );
                        if (date != null && dialogContext.mounted) {
                          final time = await showTimePicker(
                            context: dialogContext,
                            initialTime: TimeOfDay.fromDateTime(requestedTime),
                          );
                          if (time != null && dialogContext.mounted) {
                            setDialogState(() {
                              requestedTime = nextFullHour(
                                DateTime(
                                  date.year,
                                  date.month,
                                  date.day,
                                  time.hour,
                                  time.minute,
                                ),
                              );
                            });
                          }
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: const Text('Submit Request'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == true && mounted) {
      final appointments = ref.read(appointmentProvider).appointments;
      if (hasDuplicateBooking(appointments, requestedTime)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'You already have an appointment at this date and time.',
            ),
          ),
        );
        return;
      }
      final success = await ref
          .read(appointmentProvider.notifier)
          .requestAppointment(category, requestedTime);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Appointment requested successfully!'
                : 'Failed to request appointment.',
          ),
        ),
      );
    }
  }

  Future<void> _handleCancel(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel Appointment'),
        content: const Text(
          'Are you sure you want to cancel this appointment?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('No'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await ref
          .read(appointmentProvider.notifier)
          .cancelAppointment(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Appointment cancelled.'
                : 'Failed to cancel appointment.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appointmentProvider);
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final now = DateTime.now();
    final upcoming = groupUpcomingAppointments(state.appointments, now);
    final past = groupPastAppointments(state.appointments, now);

    final body = state.isLoading
        ? const Center(child: CircularProgressIndicator())
        : state.error != null && state.appointments.isEmpty
        ? AppErrorState(
            message: state.error!,
            onRetry: () =>
                ref.read(appointmentProvider.notifier).fetchAppointments(),
          )
        : RefreshIndicator(
            onRefresh: () =>
                ref.read(appointmentProvider.notifier).fetchAppointments(),
            child: state.appointments.isEmpty
                ? ListView(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    children: [
                      SizedBox(
                        height: MediaQuery.sizeOf(context).height * 0.55,
                        child: AppEmptyState(
                          icon: Icons.event_available_outlined,
                          message: 'You have no appointments yet.',
                          actionLabel: 'Request Appointment',
                          onAction: _showRequestDialog,
                        ),
                      ),
                    ],
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.lg,
                      AppSpacing.lg,
                      88,
                    ),
                    children: [
                      if (state.error != null) ...[
                        Material(
                          color: colors.danger.softBackground,
                          borderRadius: BorderRadius.circular(AppRadius.medium),
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Text(
                              'Could not refresh: ${state.error}',
                              style: TextStyle(color: colors.danger.foreground),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                      ],
                      if (upcoming.isNotEmpty) ...[
                        Text(
                          'Upcoming',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        ...upcoming.map(
                          (appointment) => AppointmentCard(
                            appointment: appointment,
                            role: AppointmentCardRole.student,
                            onCancel: () =>
                                _handleCancel(appointment['id'].toString()),
                          ),
                        ),
                      ] else ...[
                        AppEmptyState(
                          icon: Icons.event_available_outlined,
                          message: 'No upcoming appointments.',
                          actionLabel: 'Request Appointment',
                          onAction: _showRequestDialog,
                        ),
                      ],
                      if (past.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          'Past',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        ...past.map(
                          (appointment) => AppointmentCard(
                            appointment: appointment,
                            role: AppointmentCardRole.student,
                          ),
                        ),
                      ],
                    ],
                  ),
          );

    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 600;
        return AppPageScaffold(
          title: 'My Appointments',
          actions: [
            LiveIndicator(isLive: state.error == null),
            IconButton(
              tooltip: 'Refresh',
              onPressed: () =>
                  ref.read(appointmentProvider.notifier).fetchAppointments(),
              icon: const Icon(Icons.refresh),
            ),
            IconButton(
              tooltip: 'Logout',
              onPressed: () => ref.read(authNotifierProvider.notifier).logout(),
              icon: const Icon(Icons.logout),
            ),
          ],
          floatingActionButton: narrow
              ? FloatingActionButton.extended(
                  onPressed: _showRequestDialog,
                  icon: const Icon(Icons.add),
                  label: const Text('Request Appointment'),
                )
              : null,
          body: Column(
            children: [
              if (!narrow)
                PageContainer(
                  maxWidth: 800,
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.lg,
                    0,
                  ),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton.icon(
                      onPressed: _showRequestDialog,
                      icon: const Icon(Icons.add),
                      label: const Text('Request Appointment'),
                    ),
                  ),
                ),
              Expanded(
                child: PageContainer(padding: EdgeInsets.zero, child: body),
              ),
            ],
          ),
        );
      },
    );
  }
}
