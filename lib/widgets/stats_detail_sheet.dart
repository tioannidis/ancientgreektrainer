import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../l10n/grammar_labels.dart';
import '../logic/stats.dart';

class StatsDetailSheet extends StatelessWidget {
  final Stats stats;
  final ScrollController? controller;

  const StatsDetailSheet({super.key, required this.stats, this.controller});

  List<Widget> _typeRows(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final entries = stats.typeStats.entries.toList()
      ..sort((a, b) {
        final byPct = a.value.pct.compareTo(b.value.pct);
        return byPct != 0 ? byPct : b.value.total.compareTo(a.value.total);
      });
    return [
      for (final e in entries)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(declensionLabel(l10n, e.key))),
                  Text('${e.value.pct}%',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, color: cs.primary)),
                ],
              ),
              const SizedBox(height: 4),
              LinearProgressIndicator(
                value: e.value.total > 0 ? e.value.pct / 100 : 0,
                minHeight: 6,
                borderRadius: BorderRadius.circular(3),
              ),
              const SizedBox(height: 2),
              Text(l10n.statsAnswers(e.value.total),
                  style: TextStyle(
                      fontSize: 11, color: cs.onSurfaceVariant)),
            ],
          ),
        ),
    ];
  }

  Widget _chart(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final today = DateTime.now();
    final days = List.generate(30, (i) {
      final d = today.subtract(Duration(days: 29 - i));
      return (i, stats.history[dayKey(d)]?.answers ?? 0);
    });
    final maxAnswers = days.fold<int>(0, (m, e) => e.$2 > m ? e.$2 : m);
    return SizedBox(
      height: 160,
      child: BarChart(
        BarChartData(
          maxY: maxAnswers == 0 ? 1 : (maxAnswers * 1.15).roundToDouble(),
          gridData: const FlGridData(show: false),
          titlesData: const FlTitlesData(show: false),
          borderData: FlBorderData(show: false),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (group, groupIndex, rod, rodIndex) =>
                  rod.toY == 0
                      ? null
                      : BarTooltipItem(
                          rod.toY.round().toString(),
                          TextStyle(
                            color: cs.onInverseSurface,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
            ),
          ),
          barGroups: [
            for (final (i, count) in days)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: count.toDouble(),
                    width: 5,
                    borderRadius: BorderRadius.circular(2),
                    color: count > 0 ? cs.primary : cs.surfaceContainerHighest,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final hasData = stats.typeStats.isNotEmpty || stats.history.isNotEmpty;
    return ListView(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(l10n.statsDetailTitle,
                  style: Theme.of(context).textTheme.titleMedium),
            ),
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
        if (!hasData)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(l10n.statsEmpty,
                style: TextStyle(color: cs.onSurfaceVariant)),
          )
        else ...[
          Text(l10n.statsByTypeSection,
              style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ..._typeRows(context),
          const SizedBox(height: 16),
          Text(l10n.statsHistorySection,
              style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          _chart(context),
        ],
      ],
    );
  }
}

Future<void> showStatsDetailSheet(BuildContext context, Stats stats) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      builder: (ctx, controller) =>
          StatsDetailSheet(stats: stats, controller: controller),
    ),
  );
}
