import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/widgets/app_page.dart';
import '../../core/widgets/app_states.dart';
import '../../core/widgets/app_status.dart';
import '../auth/auth_notifier.dart';
import 'providers/admin_overview_notifier.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(adminOverviewProvider);
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final overview = state.overview;
    final appointmentData =
        _asMap(overview?['appointments']) ?? const <String, dynamic>{};
    final users = _asMapList(overview?['users']);
    final team = _asMapList(overview?['team']);
    final appointments =
        _asMapList(overview?['recentAppointments']);
    final activity = _asMapList(overview?['recentAudit']);
    final statusCounts = _asMapList(appointmentData['byStatus']);
    final categoryCounts = _asMapList(appointmentData['byCategory']);
    final activityCounts =
        _asMapList(appointmentData['recentActivity']);

    final totalAppointments = _toInt(appointmentData['total']);
    final pendingAppointments = _countFor(statusCounts, 'pending');
    final needsReview = _toInt(appointmentData['needingReview']);
    final activeCounselors =
        _activeUserCount(users, 'counselor');
    final activeStaff = _activeUserCount(users, 'intake_staff');

    final body = state.isLoading && overview == null
        ? const Center(child: CircularProgressIndicator())
        : state.error != null && overview == null
            ? AppErrorState(
                message: state.error!,
                onRetry: () =>
                    ref.read(adminOverviewProvider.notifier).fetchOverview(),
              )
            : RefreshIndicator(
                onRefresh: () => ref
                    .read(adminOverviewProvider.notifier)
                    .fetchOverview(),
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  children: [
                    if (state.error != null) ...[
                      _Notice(
                        message:
                            'Could not refresh the overview. Showing the last loaded data.',
                        color: colors.danger,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                    _WelcomeHeader(
                      onManageAccounts: () => context.push('/accounts'),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    _SectionHeading(
                      title: 'System at a glance',
                      action: TextButton.icon(
                        onPressed: () => context.push('/analytics'),
                        icon: const Icon(Icons.insights_outlined),
                        label: const Text('View analytics'),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final columns = constraints.maxWidth >= 900
                            ? 4
                            : constraints.maxWidth >= 520
                                ? 2
                                : 1;
                        final width =
                            (constraints.maxWidth -
                                (AppSpacing.md * (columns - 1))) /
                            columns;
                        return Wrap(
                          spacing: AppSpacing.md,
                          runSpacing: AppSpacing.md,
                          children: [
                            SizedBox(
                              width: width,
                              child: _MetricCard(
                                title: 'Appointments',
                                value: totalAppointments,
                                icon: Icons.event_note_outlined,
                                color: colors.info,
                              ),
                            ),
                            SizedBox(
                              width: width,
                              child: _MetricCard(
                                title: 'Pending',
                                value: pendingAppointments,
                                icon: Icons.schedule_outlined,
                                color: colors.warning,
                              ),
                            ),
                            SizedBox(
                              width: width,
                              child: _MetricCard(
                                title: 'Need review',
                                value: needsReview,
                                icon: Icons.report_problem_outlined,
                                color: colors.danger,
                              ),
                            ),
                            SizedBox(
                              width: width,
                              child: _MetricCard(
                                title: 'Active team',
                                value: activeCounselors + activeStaff,
                                detail:
                                    '$activeCounselors counselors · $activeStaff intake staff',
                                icon: Icons.groups_outlined,
                                color: colors.success,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    _SectionHeading(
                      title: 'Appointment overview',
                      action: TextButton(
                        onPressed: () => context.push('/analytics'),
                        child: const Text('Open analytics'),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final compact = constraints.maxWidth < 680;
                        final statusCard = _BreakdownCard(
                          title: 'By status',
                          rows: statusCounts,
                          labelKey: 'status',
                          colors: colors,
                        );
                        final categoryCard = _BreakdownCard(
                          title: 'By category',
                          rows: categoryCounts,
                          labelKey: 'reason_category',
                          colors: colors,
                        );
                        if (compact) {
                          return Column(
                            children: [
                              statusCard,
                              const SizedBox(height: AppSpacing.md),
                              categoryCard,
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: statusCard),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(child: categoryCard),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    _ActivityTrendCard(rows: activityCounts),
                    const SizedBox(height: AppSpacing.xl),
                    _SectionHeading(
                      title: 'Team',
                      action: TextButton.icon(
                        onPressed: () => context.push('/accounts'),
                        icon: const Icon(Icons.manage_accounts_outlined),
                        label: const Text('Manage accounts'),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _TeamCard(team: team),
                    const SizedBox(height: AppSpacing.xl),
                    _SectionHeading(
                      title: 'Recent appointments',
                      action: TextButton(
                        onPressed: () => context.push('/analytics'),
                        child: const Text('View reports'),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _RecentAppointmentsCard(appointments: appointments),
                    const SizedBox(height: AppSpacing.xl),
                    _SectionHeading(
                      title: 'Recent system activity',
                      action: TextButton(
                        onPressed: () => context.push('/audit'),
                        child: const Text('Open audit log'),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _RecentActivityCard(activity: activity),
                    const SizedBox(height: AppSpacing.xxl),
                  ],
                ),
              );

    return AppPageScaffold(
      title: 'Admin dashboard',
      actions: [
        IconButton(
          tooltip: 'Refresh overview',
          onPressed: () =>
              ref.read(adminOverviewProvider.notifier).fetchOverview(),
          icon: const Icon(Icons.refresh),
        ),
        IconButton(
          tooltip: 'Logout',
          onPressed: () => _confirmLogout(context, ref),
          icon: const Icon(Icons.logout),
          color: colors.danger.foreground,
        ),
      ],
      body: PageContainer(
        maxWidth: 1120,
        padding: EdgeInsets.zero,
        child: body,
      ),
    );
  }
}

class _WelcomeHeader extends StatelessWidget {
  final VoidCallback onManageAccounts;

  const _WelcomeHeader({required this.onManageAccounts});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final content = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Counseling center overview',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Monitor appointments, team workload, and recent system activity from one place.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            );
            final action = FilledButton.icon(
              onPressed: onManageAccounts,
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text('Manage accounts'),
            );
            if (constraints.maxWidth < 620) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  content,
                  const SizedBox(height: AppSpacing.lg),
                  action,
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: content),
                const SizedBox(width: AppSpacing.lg),
                action,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final int value;
  final String? detail;
  final IconData icon;
  final AppSemanticColor color;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.detail,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.softBackground,
                borderRadius: BorderRadius.circular(AppRadius.medium),
              ),
              child: Icon(icon, color: color.foreground),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.bodyMedium),
                  Text(
                    '$value',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  if (detail != null)
                    Text(
                      detail!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String title;
  final Widget? action;

  const _SectionHeading({required this.title, this.action});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: AppSpacing.sm,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        if (action != null) action!,
      ],
    );
  }
}

class _BreakdownCard extends StatelessWidget {
  final String title;
  final List<Map<String, dynamic>> rows;
  final String labelKey;
  final AppColors colors;

  const _BreakdownCard({
    required this.title,
    required this.rows,
    required this.labelKey,
    required this.colors,
  });

  AppSemanticColor _colorFor(String label) {
    switch (label) {
      case 'pending':
        return colors.warning;
      case 'confirmed':
      case 'resolved':
        return colors.success;
      case 'rescheduled':
        return colors.info;
      case 'permanent_failure_manual_review':
      case 'transient_failure':
        return colors.danger;
      default:
        return colors.neutral;
    }
  }

  @override
  Widget build(BuildContext context) {
    final sorted = [...rows]
      ..sort((a, b) => _toInt(b['count']).compareTo(_toInt(a['count'])));
    final maxCount = sorted.fold<int>(
      0,
      (max, row) => _toInt(row['count']) > max ? _toInt(row['count']) : max,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.md),
            if (sorted.isEmpty)
              const Text('No data available.')
            else
              ...sorted.map((row) {
                final label = row[labelKey]?.toString() ?? 'Unknown';
                final semantic = _colorFor(label);
                final count = _toInt(row['count']);
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              AppStatus.fromRaw(label).label,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                          Text(
                            '$count',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: semantic.foreground,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      ClipRRect(
                        borderRadius:
                            BorderRadius.circular(AppRadius.pill),
                        child: LinearProgressIndicator(
                          value: maxCount == 0 ? 0 : count / maxCount,
                          minHeight: 8,
                          backgroundColor: semantic.softBackground,
                          color: semantic.foreground,
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _ActivityTrendCard extends StatelessWidget {
  final List<Map<String, dynamic>> rows;

  const _ActivityTrendCard({required this.rows});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    if (rows.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.lg),
          child: Text('No appointment activity recorded in the last 7 days.'),
        ),
      );
    }
    final maxCount = rows.fold<int>(
      0,
      (max, row) => _toInt(row['count']) > max ? _toInt(row['count']) : max,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Appointment requests · last 7 days',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              height: 110,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: rows.map((row) {
                  final count = _toInt(row['count']);
                  final fraction =
                      maxCount == 0 ? 0.0 : count / maxCount;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text('$count',
                              style: Theme.of(context).textTheme.labelSmall),
                          const SizedBox(height: AppSpacing.xs),
                          Container(
                            height: 64 * fraction + 4,
                            decoration: BoxDecoration(
                              color: colors.info.foreground,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(AppRadius.small),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            _shortDate(row['date']),
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _shortDate(dynamic value) {
    if (value == null) return '—';
    final date = DateTime.tryParse(value.toString());
    if (date == null) return '—';
    return formatChartDate(date.toIso8601String());
  }
}

class _TeamCard extends StatelessWidget {
  final List<Map<String, dynamic>> team;

  const _TeamCard({required this.team});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final members = [...team]
      ..sort((a, b) {
        final aActive = a['is_active'] == true;
        final bActive = b['is_active'] == true;
        if (aActive != bActive) return aActive ? -1 : 1;
        return (a['username'] ?? '').toString().compareTo(
              (b['username'] ?? '').toString(),
            );
      });
    if (members.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.lg),
          child: Text('No counselor or intake staff accounts found.'),
        ),
      );
    }
    return Card(
      child: Column(
        children: members
            .map(
              (member) => ListTile(
                leading: CircleAvatar(
                  backgroundColor: colors.info.softBackground,
                  child: Icon(
                    member['role'] == 'counselor'
                        ? Icons.support_agent
                        : Icons.assignment_ind_outlined,
                    color: colors.info.foreground,
                  ),
                ),
                title: Text(member['username']?.toString() ?? 'Unknown'),
                subtitle: Text(
                  [
                    member['role'] == 'counselor'
                        ? 'Counselor'
                        : 'Intake staff',
                    if (member['counseling_field'] != null)
                      member['counseling_field'].toString(),
                    '${_toInt(member['active_assignments'])} active appointments',
                  ].join(' · '),
                ),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: member['is_active'] == true
                        ? colors.success.softBackground
                        : colors.neutral.softBackground,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    member['is_active'] == true ? 'Active' : 'Inactive',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: member['is_active'] == true
                          ? colors.success.foreground
                          : colors.neutral.foreground,
                    ),
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _RecentAppointmentsCard extends StatelessWidget {
  final List<Map<String, dynamic>> appointments;

  const _RecentAppointmentsCard({required this.appointments});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    if (appointments.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.lg),
          child: Text('No appointments have been requested yet.'),
        ),
      );
    }
    return Card(
      child: Column(
        children: appointments.map((appointment) {
          final rawDate = appointment['requested_time']?.toString();
          return ListTile(
            leading: Icon(
              Icons.event_note_outlined,
              color: colors.textSecondary,
            ),
            title: Text(
              '${appointment['reason_category'] ?? 'Counseling'} appointment',
            ),
            subtitle: Text(
              [
                if (rawDate != null)
                  formatAppointmentDateTime(rawDate)
                else
                  'Time unavailable',
                if (appointment['counselor_username'] != null)
                  'Counselor: ${appointment['counselor_username']}',
              ].join(' · '),
            ),
            trailing: StatusBadge(
              status: appointment['status']?.toString(),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _RecentActivityCard extends StatelessWidget {
  final List<Map<String, dynamic>> activity;

  const _RecentActivityCard({required this.activity});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    if (activity.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.lg),
          child: Text('No audit activity found.'),
        ),
      );
    }
    return Card(
      child: Column(
        children: activity.map((entry) {
          final timestamp = entry['created_at']?.toString();
          final parsed = timestamp == null
              ? null
              : DateTime.tryParse(timestamp)?.toLocal();
          return ListTile(
            leading: Icon(Icons.history, color: colors.info.foreground),
            title: Text(
              (entry['action'] ?? 'Activity')
                  .toString()
                  .replaceAll('_', ' '),
            ),
            subtitle: Text(
              [
                entry['username']?.toString() ?? 'System',
                if (entry['resource_type'] != null)
                  entry['resource_type'].toString(),
                if (parsed != null)
                  formatAppointmentDateTimeValue(parsed),
              ].join(' · '),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  final String message;
  final AppSemanticColor color;

  const _Notice({required this.message, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color.softBackground,
        borderRadius: BorderRadius.circular(AppRadius.medium),
      ),
      child: Text(
        message,
        style: TextStyle(color: color.foreground),
      ),
    );
  }
}

Map<String, dynamic>? _asMap(dynamic value) {
  return value is Map<String, dynamic> ? value : null;
}

List<Map<String, dynamic>> _asMapList(dynamic value) {
  if (value is! List) return const [];
  return value.whereType<Map<String, dynamic>>().toList();
}

int _toInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

int _countFor(List<Map<String, dynamic>> rows, String status) {
  for (final row in rows) {
    if (row['status'] == status) return _toInt(row['count']);
  }
  return 0;
}

int _activeUserCount(List<Map<String, dynamic>> users, String role) {
  for (final user in users) {
    if (user['role'] == role && user['is_active'] == true) {
      return _toInt(user['count']);
    }
  }
  return 0;
}
