import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../domain/entities/analytics_service.dart';
import '../../../activities/providers/activity_providers.dart';
import '../../../activities/domain/entities/completion.dart';
import '../../../procrastination/domain/entities/behaviour_engine.dart';
import '../../../../core/providers.dart';
import '../../../../shared/widgets/shared_widgets.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  int _selectedRange = 0; // 0: week, 1: month, 2: all time

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final completions = ref.watch(completionListProvider);
    final activities = ref.watch(activityListProvider);
    final categories = ref.watch(categoryListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics'),
      ),
      body: completions.when(
        data: (compList) => activities.when(
          data: (actList) => categories.when(
            data: (catList) {
              final (start, label) = _getDateRange();
              final analyticsService = ref.read(analyticsServiceProvider);
              final categoryNames = <String, String>{};
              for (final cat in catList) {
                categoryNames[cat.id] = cat.name;
              }

              final data = analyticsService.compute(
                activities: actList,
                completions: compList,
                categoryNames: categoryNames,
                startDate: start,
              );

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildRangeSelector(theme),
                  const SizedBox(height: 16),
                  _buildOverviewCards(context, data),
                  const SizedBox(height: 20),
                  _buildCompletionChart(context, compList, start),
                  const SizedBox(height: 20),
                  _buildCategoryBreakdown(context, data),
                  const SizedBox(height: 20),
                  _buildInsightsCard(context, data),
                  const SizedBox(height: 20),
                  _buildProcrastinationCard(context, data),
                  const SizedBox(height: 20),
                  _buildBehaviourInsightsCard(context, compList),
                  const SizedBox(height: 80),
                ],
              );
            },
            loading: () => const LoadingWidget(),
            error: (e, _) => EmptyState(icon: Icons.error, title: 'Error', subtitle: e.toString()),
          ),
          loading: () => const LoadingWidget(),
          error: (e, _) => EmptyState(icon: Icons.error, title: 'Error', subtitle: e.toString()),
        ),
        loading: () => const LoadingWidget(),
        error: (e, _) => EmptyState(icon: Icons.error, title: 'Error', subtitle: e.toString()),
      ),
    );
  }

  Widget _buildRangeSelector(ThemeData theme) {
    return SegmentedButton<int>(
      segments: const [
        ButtonSegment(value: 0, label: Text('Week')),
        ButtonSegment(value: 1, label: Text('Month')),
        ButtonSegment(value: 2, label: Text('All')),
      ],
      selected: {_selectedRange},
      onSelectionChanged: (v) => setState(() => _selectedRange = v.first),
    );
  }

  Widget _buildOverviewCards(BuildContext context, AnalyticsData data) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: StatCard(label: 'Completed', value: '${data.activitiesCompleted}', icon: Icons.check_circle_outline, color: Colors.green)),
            const SizedBox(width: 12),
            Expanded(child: StatCard(label: 'Completion Rate', value: '${(data.completionRate * 100).toInt()}%', icon: Icons.pie_chart_outline, color: Colors.blue)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: StatCard(label: 'Focus Time', value: _formatDuration(data.totalActualTime), icon: Icons.timer_outlined, color: Colors.orange)),
            const SizedBox(width: 12),
            Expanded(child: StatCard(label: 'Streak', value: '${data.currentStreak}d', icon: Icons.local_fire_department, color: Colors.deepOrange)),
          ],
        ),
      ],
    );
  }

  Widget _buildCompletionChart(BuildContext context, List<Completion> completions, DateTime start) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final days = _selectedRange == 0 ? 7 : _selectedRange == 1 ? 30 : 90;
    final dailyCounts = <String, int>{};

    for (var i = 0; i < days; i++) {
      final day = now.subtract(Duration(days: days - 1 - i));
      final key = DateFormat('MM/dd').format(day);
      dailyCounts[key] = 0;
    }

    for (final c in completions) {
      if (c.completedAt.isAfter(start)) {
        final key = DateFormat('MM/dd').format(c.completedAt);
        if (dailyCounts.containsKey(key)) {
          dailyCounts[key] = dailyCounts[key]! + 1;
        }
      }
    }

    final spots = <FlSpot>[];
    final labels = <String>[];
    var index = 0;
    for (final entry in dailyCounts.entries) {
      spots.add(FlSpot(index.toDouble(), entry.value.toDouble()));
      labels.add(entry.key);
      index++;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Daily Completions', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 20),
            SizedBox(
              height: 200,
              child: spots.isEmpty
                  ? const Center(child: Text('No data'))
                  : LineChart(
                      LineChartData(
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          horizontalInterval: 1,
                          getDrawingHorizontalLine: (value) => FlLine(
                            color: theme.dividerColor,
                            strokeWidth: 0.5,
                          ),
                        ),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              interval: (days / 7).ceilToDouble(),
                              getTitlesWidget: (value, meta) {
                                final idx = value.toInt();
                                if (idx < 0 || idx >= labels.length) return const SizedBox.shrink();
                                return Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(labels[idx], style: theme.textTheme.bodySmall),
                                );
                              },
                            ),
                          ),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              interval: 1,
                              reservedSize: 28,
                              getTitlesWidget: (value, meta) {
                                return Text('${value.toInt()}', style: theme.textTheme.bodySmall);
                              },
                            ),
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                        lineBarsData: [
                          LineChartBarData(
                            spots: spots,
                            isCurved: true,
                            curveSmoothness: 0.3,
                            color: theme.colorScheme.primary,
                            barWidth: 2.5,
                            isStrokeCapRound: true,
                            dotData: const FlDotData(show: false),
                            belowBarData: BarAreaData(
                              show: true,
                              color: theme.colorScheme.primary.withValues(alpha: 0.1),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryBreakdown(BuildContext context, AnalyticsData data) {
    final theme = Theme.of(context);

    if (data.categoryCompletionCounts.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Category Breakdown', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: PieChart(
                PieChartData(
                  sections: data.categoryCompletionCounts.entries.map((entry) {
                    final idx = data.categoryCompletionCounts.keys.toList().indexOf(entry.key);
                    final colors = [
                      Colors.blue, Colors.purple, Colors.pink, Colors.red,
                      Colors.orange, Colors.amber, Colors.green, Colors.teal,
                    ];
                    return PieChartSectionData(
                      value: entry.value.toDouble(),
                      title: '$entry.value',
                      color: colors[idx % colors.length],
                      radius: 60,
                      titleStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    );
                  }).toList(),
                  sectionsSpace: 2,
                  centerSpaceRadius: 40,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: data.categoryCompletionCounts.entries.map((entry) {
                final idx = data.categoryCompletionCounts.keys.toList().indexOf(entry.key);
                final colors = [
                  Colors.blue, Colors.purple, Colors.pink, Colors.red,
                  Colors.orange, Colors.amber, Colors.green, Colors.teal,
                ];
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 10, height: 10, decoration: BoxDecoration(color: colors[idx % colors.length], shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    Text(entry.key, style: theme.textTheme.bodySmall),
                  ],
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInsightsCard(BuildContext context, AnalyticsData data) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Insights', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            _insightRow(context, Icons.wb_sunny, 'Most productive', data.mostProductiveDay),
            _insightRow(context, Icons.nightlight, 'Least productive', data.leastProductiveDay),
            _insightRow(context, Icons.trending_up, 'Longest streak', '${data.longestStreak} days'),
            _insightRow(context, Icons.schedule, 'Avg completion', '${(data.averageCompletion * 100).toInt()}%'),
            _insightRow(context, Icons.speed, 'Time variance', '${data.timeVariance > 0 ? '+' : ''}${data.timeVariance.toStringAsFixed(0)}%'),
          ],
        ),
      ),
    );
  }

  Widget _insightRow(BuildContext context, IconData icon, String label, String value) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.primary),
          const SizedBox(width: 12),
          Text(label, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const Spacer(),
          Text(value, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildProcrastinationCard(BuildContext context, AnalyticsData data) {
    final theme = Theme.of(context);
    final score = data.averageProcrastinationScore;
    final color = score <= 25 ? Colors.green : score <= 50 ? Colors.orange : Colors.red;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Procrastination Score', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            Row(
              children: [
                SizedBox(
                  width: 80,
                  height: 80,
                  child: CircularProgressIndicator(
                    value: score / 100,
                    strokeWidth: 8,
                    backgroundColor: color.withValues(alpha: 0.15),
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${score.toStringAsFixed(0)}/100',
                        style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        _getProcrastinationLabel(score),
                        style: theme.textTheme.bodyMedium?.copyWith(color: color),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Lower is better',
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _getProcrastinationLabel(double score) {
    if (score <= 15) return 'Excellent';
    if (score <= 30) return 'Good';
    if (score <= 50) return 'Moderate';
    if (score <= 70) return 'High';
    return 'Critical';
  }

  Widget _buildBehaviourInsightsCard(
    BuildContext context,
    List<Completion> completions,
  ) {
    final theme = Theme.of(context);
    final engine = ref.read(behaviourEngineProvider);

    final insights = engine.analyze(
      completions: completions,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Behavioral Patterns',
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            if (insights.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, size: 18, color: theme.colorScheme.onSurfaceVariant),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Not enough data yet. Keep tracking activities to see patterns.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              ...insights.map((insight) => _behaviourInsightRow(context, insight)),
          ],
        ),
      ),
    );
  }

  Widget _behaviourInsightRow(BuildContext context, BehaviourInsight insight) {
    final theme = Theme.of(context);
    final icon = switch (insight.category) {
      'duration' => Icons.timer_outlined,
      'timing' => Icons.schedule,
      'deadline' => Icons.event_available,
      'consistency' => Icons.repeat,
      'procrastination' => Icons.trending_up,
      'productivity' => Icons.bolt,
      _ => Icons.lightbulb_outline,
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 18, color: theme.colorScheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              insight.message,
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration d) {
    if (d.inHours > 0) return '${d.inHours}h ${d.inMinutes % 60}m';
    return '${d.inMinutes}m';
  }

  (DateTime, String) _getDateRange() {
    final now = DateTime.now();
    switch (_selectedRange) {
      case 0:
        return (now.subtract(const Duration(days: 7)), 'This Week');
      case 1:
        return (DateTime(now.year, now.month, 1), 'This Month');
      default:
        return (now.subtract(const Duration(days: 365)), 'Past Year');
    }
  }
}
