import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/widgets/app_page.dart';
import '../../core/widgets/app_states.dart';
import '../auth/auth_notifier.dart';
import 'providers/audit_notifier.dart';

class AuditLogScreen extends ConsumerStatefulWidget {
  const AuditLogScreen({super.key});

  @override
  ConsumerState<AuditLogScreen> createState() => _AuditLogScreenState();
}

class _AuditLogScreenState extends ConsumerState<AuditLogScreen> {
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(auditLogProvider);

    final body = state.isLoading
        ? const Center(child: CircularProgressIndicator())
        : state.error != null
        ? AppErrorState(
            message: state.error!,
            onRetry: () => ref.read(auditLogProvider.notifier).fetchLogs(),
          )
        : state.logs.isEmpty
        ? RefreshIndicator(
            onRefresh: () => ref.read(auditLogProvider.notifier).fetchLogs(),
            child: ListView(
              children: const [
                SizedBox(height: 180),
                AppEmptyState(
                  icon: Icons.history_outlined,
                  message: 'No audit logs found.',
                ),
              ],
            ),
          )
        : RefreshIndicator(
            onRefresh: () => ref.read(auditLogProvider.notifier).fetchLogs(),
            child: PageContainer(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: ListView.builder(
                padding: EdgeInsets.zero,
                itemCount: state.logs.length,
                itemBuilder: (context, index) =>
                    _AuditLogCard(log: state.logs[index]),
              ),
            ),
          );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Audit Log'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(auditLogProvider.notifier).fetchLogs(),
            tooltip: 'Refresh',
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authNotifierProvider.notifier).logout(),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: body,
    );
  }
}

class _AuditLogCard extends StatelessWidget {
  final Map<String, dynamic> log;
  const _AuditLogCard({required this.log});

  AppSemanticColor _actionColor(BuildContext context, String action) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    switch (action) {
      case 'CREATE':
        return colors.success;
      case 'UPDATE':
      case 'ASSIGN_COUNSELOR':
        return colors.info;
      case 'DELETE':
        return colors.danger;
      case 'LOGIN':
        return colors.warning;
      default:
        return colors.neutral;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final action = log['action'] as String? ?? 'UNKNOWN';
    final actionColor = _actionColor(context, action);
    final rawTimestamp = log['created_at'] as String?;
    final timestamp = rawTimestamp == null
        ? 'Time unavailable'
        : formatAuditDateTime(rawTimestamp);
    final details = log['details'];
    String detailsText = '';
    if (details is Map) {
      detailsText = details.entries
          .map((entry) => '${entry.key}: ${entry.value}')
          .join(', ');
    } else if (details is String) {
      detailsText = details;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.sm,
              children: [
                Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: actionColor.softBackground,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    action.replaceAll('_', ' '),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: actionColor.foreground,
                    ),
                  ),
                ),
                Text(
                  '${log['resource_type']} #${log['resource_id']}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.lg,
              runSpacing: AppSpacing.sm,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.person_outline,
                      size: 18,
                      color: colors.textSecondary,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      log['username']?.toString() ?? 'Unknown User',
                      style: TextStyle(color: colors.textSecondary),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.schedule_outlined,
                      size: 18,
                      color: colors.textSecondary,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      timestamp,
                      style: TextStyle(color: colors.textSecondary),
                    ),
                  ],
                ),
              ],
            ),
            if (detailsText.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: colors.neutral.softBackground,
                  borderRadius: BorderRadius.circular(AppRadius.small),
                ),
                child: Text(
                  detailsText,
                  style: TextStyle(color: colors.neutral.foreground),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
