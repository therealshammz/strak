import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:activity_tracker/features/habits/domain/entities/quant_stats.dart';
import 'package:activity_tracker/features/habits/providers/habit_providers.dart';
import 'package:activity_tracker/core/theme/app_colors.dart';
import 'package:activity_tracker/shared/widgets/shared_widgets.dart';

class QuantStatsPage extends ConsumerWidget {
  final String habitId;

  const QuantStatsPage({super.key, required this.habitId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habitAsync = ref.watch(habitDetailProvider(habitId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quantitative Stats'),
      ),
      body: habitAsync.when(
        data: (habit) {
          if (habit == null) {
            return const EmptyState(
              icon: Icons.error,
              title: 'Habit not found',
              subtitle: '',
            );
          }

          final now = DateTime.now();
          final weekStats = QuantStats.compute(
            habit: habit,
            range: QuantRange.week,
            now: now,
            weekStart: 1,
          );
          final monthStats = QuantStats.compute(
            habit: habit,
            range: QuantRange.month,
            now: now,
            weekStart: 1,
          );
          final yearStats = QuantStats.compute(
            habit: habit,
            range: QuantRange.year,
            now: now,
            weekStart: 1,
          );

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildSummaryCards(context, weekStats),
                const SizedBox(height: 24),
                _buildWeeklyChart(context, weekStats),
                const SizedBox(height: 24),
                _buildMonthlyChart(context, monthStats),
                const SizedBox(height: 24),
                _buildYearlyChart(context, yearStats),
              ],
            ),
          );
        },
        loading: () => const LoadingWidget(),
        error: (e, _) => EmptyState(icon: Icons.error, title: 'Error', subtitle: e.toString()),
      ),
    );
  }

  Widget _buildSummaryCards(BuildContext context, QuantStats stats) {
    final totals = stats.totals;
    return Row(
      children: [
        Expanded(
          child: StatCard(
            label: 'Total',
            value: totals.total.toStringAsFixed(1),
            icon: Icons.show_chart,
            color: AppColors.primaryLight,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: StatCard(
            label: 'Today',
            value: stats.today.toStringAsFixed(1),
            icon: Icons.today,
            color: AppColors.secondaryLight,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: StatCard(
            label: 'Avg/Day',
            value: totals.average.toStringAsFixed(1),
            icon: Icons.trending_up,
            color: Colors.green,
          ),
        ),
      ],
    );
  }

  Widget _buildBarChart(BuildContext context, QuantStats stats, Color color, String title) {
    final series = stats.series;
    if (series.isEmpty) {
      return const SizedBox.shrink();
    }

    final maxY = series.reduce((a, b) => a > b ? a : b).toDouble();
    final barMaxY = maxY > 0 ? maxY * 1.2 : 1.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 150,
              child: BarChart(
                BarChartData(
                  maxY: barMaxY,
                  gridData: FlGridData(show: false),
                  titlesData: FlTitlesData(
                    show: true,
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();
                          if (index < 0 || index >= stats.buckets.length) {
                            return const SizedBox.shrink();
                          }
                          final date = stats.buckets[index];
                          return Text(
                            '${date.day}/${date.month}',
                            style: Theme.of(context).textTheme.bodySmall,
                          );
                        },
                        reservedSize: 28,
                      ),
                    ),
                    leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: List.generate(series.length, (index) {
                    return BarChartGroupData(
                      x: index,
                      barRods: [
                        BarChartRodData(
                          toY: series[index].toDouble(),
                          color: color,
                          width: 12,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeeklyChart(BuildContext context, QuantStats stats) {
    return _buildBarChart(context, stats, AppColors.primaryLight, 'Weekly Progress');
  }

  Widget _buildMonthlyChart(BuildContext context, QuantStats stats) {
    return _buildBarChart(context, stats, AppColors.secondaryLight, 'Monthly Progress');
  }

  Widget _buildYearlyChart(BuildContext context, QuantStats stats) {
    return _buildBarChart(context, stats, Colors.purple, 'Yearly Progress');
  }
}
