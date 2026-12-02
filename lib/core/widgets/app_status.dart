import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

enum AppStatusKind { success, warning, info, danger, neutral }

class AppStatus {
  final String label;
  final AppStatusKind kind;
  final IconData icon;

  const AppStatus({
    required this.label,
    required this.kind,
    required this.icon,
  });

  static AppStatus fromRaw(String? rawStatus) {
    switch ((rawStatus ?? '').toLowerCase().trim()) {
      case 'confirmed':
        return const AppStatus(
          label: 'Confirmed',
          kind: AppStatusKind.success,
          icon: Icons.check_circle_outline,
        );
      case 'pending':
        return const AppStatus(
          label: 'Pending',
          kind: AppStatusKind.warning,
          icon: Icons.schedule_outlined,
        );
      case 'rescheduled':
        return const AppStatus(
          label: 'Rescheduled',
          kind: AppStatusKind.info,
          icon: Icons.update_outlined,
        );
      case 'cancelled':
        return const AppStatus(
          label: 'Cancelled',
          kind: AppStatusKind.neutral,
          icon: Icons.cancel_outlined,
        );
      case 'resolved':
        return const AppStatus(
          label: 'Completed',
          kind: AppStatusKind.success,
          icon: Icons.task_alt_outlined,
        );
      case 'permanent_failure_manual_review':
        return const AppStatus(
          label: 'Needs review',
          kind: AppStatusKind.danger,
          icon: Icons.report_problem_outlined,
        );
      default:
        final raw = (rawStatus ?? '').trim();
        final humanized = raw.isEmpty
            ? 'Unknown'
            : raw
                  .replaceAll('_', ' ')
                  .split(' ')
                  .where((word) => word.isNotEmpty)
                  .map(
                    (word) =>
                        '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}',
                  )
                  .join(' ');
        return AppStatus(
          label: humanized,
          kind: AppStatusKind.neutral,
          icon: Icons.help_outline,
        );
    }
  }
}

class StatusBadge extends StatelessWidget {
  final String? status;

  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final mapped = AppStatus.fromRaw(status);
    final AppSemanticColor semantic;
    switch (mapped.kind) {
      case AppStatusKind.success:
        semantic = colors.success;
      case AppStatusKind.warning:
        semantic = colors.warning;
      case AppStatusKind.info:
        semantic = colors.info;
      case AppStatusKind.danger:
        semantic = colors.danger;
      case AppStatusKind.neutral:
        semantic = colors.neutral;
    }

    return Semantics(
      label: 'Status: ${mapped.label}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: semantic.softBackground,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(mapped.icon, size: 16, color: semantic.foreground),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                mapped.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: semantic.foreground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
