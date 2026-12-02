import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/widgets/app_page.dart';
import '../../core/widgets/app_states.dart';
import '../auth/auth_notifier.dart';
import 'providers/analytics_notifier.dart';

class AnalyticsDashboardScreen extends ConsumerStatefulWidget {
  const AnalyticsDashboardScreen({super.key});

  @override
  ConsumerState<AnalyticsDashboardScreen> createState() =>
      _AnalyticsDashboardScreenState();
}

class _AnalyticsDashboardScreenState
    extends ConsumerState<AnalyticsDashboardScreen> {
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(analyticsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () =>
                ref.read(analyticsProvider.notifier).fetchAnalytics(),
            tooltip: 'Refresh',
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authNotifierProvider.notifier).logout(),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.error != null
          ? AppErrorState(
              message: state.error!,
              onRetry: () =>
                  ref.read(analyticsProvider.notifier).fetchAnalytics(),
            )
          : RefreshIndicator(
              onRefresh: () =>
                  ref.read(analyticsProvider.notifier).fetchAnalytics(),
              child: PageContainer(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    _SummaryCard(total: state.totalAppointments),
                    const SizedBox(height: AppSpacing.lg),
                    _ChartCard(
                      title: 'Appointments by Status',
                      child: _StatusPieChart(data: state.byStatus),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _ChartCard(
                      title: 'Appointments by Category',
                      child: _CategoryBarChart(data: state.byCategory),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _ChartCard(
                      title: 'Recent Activity (Last 7 Days)',
                      child: _RecentActivityLineChart(
                        data: state.recentActivity,
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final int total;
  const _SummaryCard({required this.total});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: colors.info.softBackground,
                borderRadius: BorderRadius.circular(AppRadius.medium),
              ),
              child: Icon(
                Icons.event_note,
                color: colors.info.foreground,
                size: 32,
              ),
            ),
            const SizedBox(width: AppSpacing.lg),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total Appointments',
                  style: TextStyle(color: colors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  total.toString(),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  final String title;
  final Widget child;
  const _ChartCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(height: 200, child: child),
          ],
        ),
      ),
    );
  }
}

class _StatusPieChart extends StatelessWidget {
  final List<Map<String, dynamic>> data;
  const _StatusPieChart({required this.data});

  Color _getColor(BuildContext context, String status) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    switch (status) {
      case 'pending':
        return colors.warning.foreground;
      case 'confirmed':
        return colors.success.foreground;
      case 'rescheduled':
        return colors.info.foreground;
      case 'cancelled':
        return colors.neutral.foreground;
      case 'resolved':
        return colors.success.foreground;
      case 'permanent_failure_manual_review':
        return colors.danger.foreground;
      default:
        return colors.neutral.foreground;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const Center(child: Text('No data available'));

    final sections = data.map((e) {
      return PieChartSectionData(
        value: (e['count'] as num).toDouble(),
        title: e['status'].toString().replaceAll('_', ' ').toUpperCase(),
        color: _getColor(context, e['status'] as String),
        radius: 60,
        titleStyle: TextStyle(
          fontWeight: FontWeight.bold,
          color: Theme.of(context).colorScheme.onPrimary,
        ),
      );
    }).toList();

    return PieChart(PieChartData(sections: sections, centerSpaceRadius: 40));
  }
}

class _CategoryBarChart extends StatelessWidget {
  final List<Map<String, dynamic>> data;
  const _CategoryBarChart({required this.data});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const Center(child: Text('No data available'));
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;

    final bars = data.asMap().entries.map((e) {
      return BarChartGroupData(
        x: e.key,
        barRods: [
          BarChartRodData(
            toY: (e.value['count'] as num).toDouble(),
            color: colors.info.foreground,
            width: 20,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        ],
      );
    }).toList();

    return BarChart(
      BarChartData(
        barGroups: bars,
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: true, reservedSize: 30),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index >= 0 && index < data.length) {
                  return Text(
                    data[index]['reason_category'].toString().substring(0, 3),
                    style: Theme.of(context).textTheme.labelSmall,
                  );
                }
                return const Text('');
              },
            ),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
        ),
        borderData: FlBorderData(show: false),
        gridData: const FlGridData(show: true, horizontalInterval: 1),
      ),
    );
  }
}

class _RecentActivityLineChart extends StatelessWidget {
  final List<Map<String, dynamic>> data;
  const _RecentActivityLineChart({required this.data});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const Center(child: Text('No data available'));
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;

    final spots = data.asMap().entries.map((e) {
      return FlSpot(e.key.toDouble(), (e.value['count'] as num).toDouble());
    }).toList();

    return LineChart(
      LineChartData(
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: colors.success.foreground,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: colors.success.softBackground,
            ),
          ),
        ],
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: true, reservedSize: 30),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index >= 0 && index < data.length) {
                  final dateStr = data[index]['date'] as String;
                  return Text(
                    formatChartDate(dateStr),
                    style: Theme.of(context).textTheme.labelSmall,
                  );
                }
                return const Text('');
              },
            ),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
        ),
        borderData: FlBorderData(show: false),
        gridData: const FlGridData(show: true, horizontalInterval: 1),
      ),
    );
  }
}
