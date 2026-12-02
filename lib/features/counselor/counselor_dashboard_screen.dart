import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_page.dart';
import '../../core/widgets/app_states.dart';
import '../../core/widgets/appointment_card.dart';
import '../../core/widgets/live_indicator.dart';
import '../auth/auth_notifier.dart';
import 'providers/counselor_appointment_notifier.dart';

class CounselorDashboardScreen extends ConsumerStatefulWidget {
  const CounselorDashboardScreen({super.key});

  @override
  ConsumerState<CounselorDashboardScreen> createState() =>
      _CounselorDashboardScreenState();
}

class _CounselorDashboardScreenState
    extends ConsumerState<CounselorDashboardScreen> {
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    _pollingTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) {
        ref
            .read(counselorAppointmentProvider.notifier)
            .fetchAssignments(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      ref.read(authNotifierProvider.notifier).logout();
    }
  }

  Future<void> _handleResolve(Map<String, dynamic> appointment) async {
    final status = appointment['status'] as String?;
    if (status == 'resolved' || status == 'cancelled') {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This appointment is already in a terminal state.'),
        ),
      );
      return;
    }

    final notesController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Resolve Appointment'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Mark this appointment as resolved?'),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: notesController,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Add notes (optional)...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Mark Resolved'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final success = await ref
          .read(counselorAppointmentProvider.notifier)
          .resolveAppointment(
            appointment['id'].toString(),
            notes: notesController.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Appointment marked as resolved.'
                : 'Failed to resolve appointment.',
          ),
        ),
      );
    }
    notesController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(counselorAppointmentProvider);
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final appointments = [...state.appointments];
    appointments.sort((a, b) {
      final aTime = DateTime.tryParse(a['requested_time'] as String? ?? '');
      final bTime = DateTime.tryParse(b['requested_time'] as String? ?? '');
      if (aTime == null || bTime == null) return 0;
      return bTime.compareTo(aTime);
    });

    final body = state.isLoading
        ? const Center(child: CircularProgressIndicator())
        : state.error != null && state.appointments.isEmpty
        ? AppErrorState(
            message: state.error!,
            onRetry: () => ref
                .read(counselorAppointmentProvider.notifier)
                .fetchAssignments(),
          )
        : state.appointments.isEmpty
        ? RefreshIndicator(
            onRefresh: () => ref
                .read(counselorAppointmentProvider.notifier)
                .fetchAssignments(),
            child: ListView(
              children: const [
                SizedBox(height: 180),
                AppEmptyState(
                  icon: Icons.assignment_outlined,
                  message: 'No appointments assigned to you yet.',
                ),
              ],
            ),
          )
        : RefreshIndicator(
            onRefresh: () => ref
                .read(counselorAppointmentProvider.notifier)
                .fetchAssignments(),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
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
                ...appointments.map(
                  (appointment) => AppointmentCard(
                    appointment: appointment,
                    role: AppointmentCardRole.counselor,
                    onResolve: () => _handleResolve(appointment),
                  ),
                ),
              ],
            ),
          );

    return AppPageScaffold(
      title: 'My Assigned Appointments',
      actions: [
        LiveIndicator(isLive: state.error == null),
        IconButton(
          tooltip: 'Refresh',
          onPressed: () => ref
              .read(counselorAppointmentProvider.notifier)
              .fetchAssignments(),
          icon: const Icon(Icons.refresh),
        ),
        PopupMenuButton<String>(
          tooltip: 'More',
          icon: const Icon(Icons.more_vert),
          onSelected: (route) => context.push(route),
          itemBuilder: (context) => const [
            PopupMenuItem(value: '/accounts', child: Text('Manage accounts')),
            PopupMenuItem(value: '/analytics', child: Text('Analytics')),
            PopupMenuItem(value: '/audit', child: Text('Audit Log')),
          ],
        ),
        IconButton(
          tooltip: 'Logout',
          onPressed: _confirmLogout,
          icon: const Icon(Icons.logout),
          color: colors.danger.foreground,
        ),
      ],
      body: PageContainer(padding: EdgeInsets.zero, child: body),
    );
  }
}
