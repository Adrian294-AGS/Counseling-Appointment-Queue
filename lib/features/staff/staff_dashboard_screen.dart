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
import 'providers/staff_appointment_notifier.dart';

class StaffDashboardScreen extends ConsumerStatefulWidget {
  const StaffDashboardScreen({super.key});

  @override
  ConsumerState<StaffDashboardScreen> createState() =>
      _StaffDashboardScreenState();
}

class _StaffDashboardScreenState extends ConsumerState<StaffDashboardScreen> {
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    _pollingTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) {
        ref.read(staffAppointmentProvider.notifier).fetchQueue(silent: true);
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

  Future<void> _assign(Map<String, dynamic> appointment) async {
    final success = await ref
        .read(staffAppointmentProvider.notifier)
        .assignCounselor(appointment['id'].toString());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Appointment assigned successfully!'
              : 'Failed to assign appointment.',
        ),
      ),
    );
  }

  Future<void> _cancel(Map<String, dynamic> appointment) async {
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
    if (confirmed != true) return;

    final success = await ref
        .read(staffAppointmentProvider.notifier)
        .cancelAppointment(appointment['id'].toString());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success ? 'Appointment cancelled.' : 'Failed to cancel appointment.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(staffAppointmentProvider);
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;

    final body = state.isLoading
        ? const Center(child: CircularProgressIndicator())
        : state.error != null && state.queue.isEmpty
        ? AppErrorState(
            message: state.error!,
            onRetry: () =>
                ref.read(staffAppointmentProvider.notifier).fetchQueue(),
          )
        : state.queue.isEmpty
        ? RefreshIndicator(
            onRefresh: () =>
                ref.read(staffAppointmentProvider.notifier).fetchQueue(),
            child: ListView(
              children: const [
                SizedBox(height: 180),
                AppEmptyState(
                  icon: Icons.queue_outlined,
                  message: 'No pending appointments.',
                ),
              ],
            ),
          )
        : RefreshIndicator(
            onRefresh: () =>
                ref.read(staffAppointmentProvider.notifier).fetchQueue(),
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
                ...state.queue.map(
                  (appointment) => AppointmentCard(
                    appointment: appointment,
                    role: AppointmentCardRole.staff,
                    onAssign: () => _assign(appointment),
                    onCancel: () => _cancel(appointment),
                  ),
                ),
              ],
            ),
          );

    return AppPageScaffold(
      title: 'Intake Staff Dashboard',
      actions: [
        LiveIndicator(isLive: state.error == null),
        IconButton(
          tooltip: 'Refresh',
          onPressed: () =>
              ref.read(staffAppointmentProvider.notifier).fetchQueue(),
          icon: const Icon(Icons.refresh),
        ),
        PopupMenuButton<String>(
          tooltip: 'More',
          icon: const Icon(Icons.more_vert),
          onSelected: (route) => context.push(route),
          itemBuilder: (context) => const [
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
