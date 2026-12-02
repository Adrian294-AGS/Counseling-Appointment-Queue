import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import '../utils/date_time_utils.dart';
import 'app_status.dart';

enum AppointmentCardRole { student, counselor, staff }

class AppointmentCard extends StatelessWidget {
  final Map<String, dynamic> appointment;
  final AppointmentCardRole role;
  final VoidCallback? onCancel;
  final VoidCallback? onResolve;
  final VoidCallback? onAssign;

  const AppointmentCard({
    super.key,
    required this.appointment,
    required this.role,
    this.onCancel,
    this.onResolve,
    this.onAssign,
  });

  IconData _categoryIcon(String? category) {
    switch (category?.toLowerCase()) {
      case 'personal':
        return Icons.favorite_outline;
      case 'career':
        return Icons.work_outline;
      default:
        return Icons.school_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final category = appointment['reason_category'] as String? ?? 'Counseling';
    final status = appointment['status'] as String?;
    final rawTime = appointment['requested_time'] as String?;
    final dateText = rawTime == null
        ? 'Time unavailable'
        : formatAppointmentDateTime(rawTime);
    final studentId = appointment['student_id']?.toString();
    final lastError = appointment['last_error']?.toString();
    final notes = appointment['notes']?.toString();

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(_categoryIcon(category), color: colors.textSecondary),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    '$category Counseling',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                StatusBadge(status: status),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.schedule_outlined,
                  size: 20,
                  color: colors.textSecondary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    dateText,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            if (role != AppointmentCardRole.student &&
                studentId != null &&
                studentId.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Icon(
                    Icons.person_outline,
                    size: 18,
                    color: colors.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Student: $studentId',
                      style: TextStyle(color: colors.textSecondary),
                    ),
                  ),
                ],
              ),
            ],
            if (role == AppointmentCardRole.counselor &&
                notes != null &&
                notes.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: colors.info.softBackground,
                  borderRadius: BorderRadius.circular(AppRadius.small),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.notes_outlined,
                      size: 18,
                      color: colors.info.foreground,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        notes,
                        style: TextStyle(color: colors.info.foreground),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (lastError != null &&
                lastError.isNotEmpty &&
                role != AppointmentCardRole.student) ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: colors.danger.softBackground,
                  borderRadius: BorderRadius.circular(AppRadius.small),
                ),
                child: Text(
                  'Last error: $lastError',
                  style: TextStyle(
                    color: colors.danger.foreground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            if (lastError != null &&
                lastError.isNotEmpty &&
                role == AppointmentCardRole.student) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                "We're having trouble confirming this appointment.",
                style: TextStyle(
                  color: colors.danger.foreground,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (role == AppointmentCardRole.student &&
                onCancel != null &&
                {
                  'pending',
                  'confirmed',
                  'rescheduled',
                }.contains(status?.toLowerCase())) ...[
              const SizedBox(height: AppSpacing.md),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton(
                  onPressed: onCancel,
                  child: const Text('Cancel Appointment'),
                ),
              ),
            ],
            if (role == AppointmentCardRole.counselor &&
                onResolve != null &&
                {
                  'confirmed',
                  'rescheduled',
                }.contains(status?.toLowerCase())) ...[
              const SizedBox(height: AppSpacing.md),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton.icon(
                  onPressed: onResolve,
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Mark as Resolved'),
                ),
              ),
            ],
            if (role == AppointmentCardRole.staff) ...[
              const SizedBox(height: AppSpacing.md),
              LayoutBuilder(
                builder: (context, constraints) {
                  final buttons = [
                    ElevatedButton(
                      onPressed: onAssign,
                      child: const Text('Assign Counselor'),
                    ),
                    OutlinedButton(
                      onPressed: onCancel,
                      child: const Text('Cancel'),
                    ),
                  ];
                  if (constraints.maxWidth < 480) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        buttons[0],
                        const SizedBox(height: AppSpacing.sm),
                        buttons[1],
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: buttons[0]),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(child: buttons[1]),
                    ],
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
