import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../logic/format.dart';
import '../../logic/stats.dart';
import '../../services/app_state.dart';
import '../../services/pdf_report.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/pill.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  int _range = 30;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final s = Stats.compute(meds: state.allMeds, allLogs: state.logs, now: DateTime.now(), dayCount: _range);
    final heat = Stats.compute(meds: state.allMeds, allLogs: state.logs, now: DateTime.now(), dayCount: 84);
    final adherence = s.adherence;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistik'),
        actions: [
          IconButton(
            tooltip: 'PDF-Bericht',
            icon: const Icon(Icons.picture_as_pdf_rounded),
            onPressed: () => showReportDialog(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 40),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 7, label: Text('7 Tage')),
                ButtonSegment(value: 30, label: Text('30 Tage')),
                ButtonSegment(value: 90, label: Text('90 Tage')),
              ],
              selected: {_range},
              onSelectionChanged: (v) => setState(() => _range = v.first),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 18, 18, 18),
              decoration: BoxDecoration(color: cs.primaryContainer, borderRadius: BorderRadius.circular(28)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Einnahmetreue', style: t.labelLarge?.copyWith(color: cs.onPrimaryContainer)),
                            Text(
                              adherence == null ? '–' : '${(adherence * 100).round()} %',
                              style: displayFont(
                                TextStyle(
                                  fontSize: 54,
                                  height: 1.05,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -1.5,
                                  color: cs.onPrimaryContainer,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      ProgressRing(
                        key: ValueKey(_range),
                        value: adherence ?? 0,
                        size: 76,
                        stroke: 9,
                        colors: [_adhColor(context, adherence), _adhColor(context, adherence)],
                        track: context.mc.surface.withValues(alpha: .7),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _kv(
                        context,
                        Icons.local_fire_department_rounded,
                        '${s.streak} ${s.streak == 1 ? 'Tag' : 'Tage'}',
                        'aktuelle Serie',
                      ),
                      const SizedBox(width: 8),
                      _kv(
                        context,
                        Icons.emoji_events_rounded,
                        '${s.bestStreak} ${s.bestStreak == 1 ? 'Tag' : 'Tage'}',
                        'beste Serie',
                      ),
                      const SizedBox(width: 8),
                      _kv(
                        context,
                        Icons.timer_outlined,
                        s.avgDelayMinutes == null ? '–' : '${s.avgDelayMinutes!.round()} min',
                        'Ø Abweichung',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ).animate().fadeIn().slideY(begin: .05),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              children: [
                _pill(context, '${s.taken}', 'genommen', context.mc.ok),
                const SizedBox(width: 8),
                _pill(context, '${s.missed}', 'vergessen', context.mc.bad),
                const SizedBox(width: 8),
                _pill(context, '${s.skipped}', 'ausgelassen', cs.outline),
              ],
            ),
          ),
          const SectionTitle('Verlauf'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 20, 16, 8),
                child: SizedBox(height: 200, child: _DailyChart(days: s.days)),
              ),
            ),
          ),
          const SectionTitle('Kalender (12 Wochen)'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _Heatmap(days: heat.days),
          ),
          const SectionTitle('Pro Medikament'),
          if (s.perMed.isEmpty)
            const Padding(padding: EdgeInsets.symmetric(horizontal: 20), child: Text('Noch keine Daten.')),
          for (final (i, m) in s.perMed.indexed)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      PillIcon(color: m.med.color, form: m.med.form, size: 34),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(child: Text(m.med.name, style: t.titleSmall)),
                                Text(
                                  m.adherence == null
                                      ? '${m.asNeeded}× bei Bedarf'
                                      : '${(m.adherence! * 100).round()} %',
                                  style: t.titleSmall?.copyWith(color: _adhColor(context, m.adherence)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            if (m.adherence != null)
                              TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0, end: m.adherence!),
                                duration: Duration(milliseconds: 700 + 80 * i),
                                curve: Curves.easeOutCubic,
                                builder: (context, v, _) => ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    value: v,
                                    minHeight: 8,
                                    color: m.med.color,
                                    backgroundColor: m.med.color.withValues(alpha: .15),
                                  ),
                                ),
                              ),
                            const SizedBox(height: 4),
                            Text(
                              '${m.taken} genommen · ${m.missed} vergessen'
                              '${m.skipped > 0 ? ' · ${m.skipped} ausgelassen' : ''}'
                              '${m.asNeeded > 0 && m.adherence != null ? ' · ${m.asNeeded}× bei Bedarf' : ''}',
                              style: t.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SectionTitle('Wann wird vergessen?'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 20, 16, 8),
                child: SizedBox(height: 160, child: _MissedChart(byHour: s.missedByHour)),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
            child: FilledButton.icon(
              onPressed: () => showReportDialog(context),
              icon: const Icon(Icons.picture_as_pdf_rounded),
              label: const Text('PDF-Bericht für den Arzt erstellen'),
            ),
          ),
        ],
      ),
    );
  }

  Color _adhColor(BuildContext context, double? a) {
    if (a == null) return Theme.of(context).colorScheme.primary;
    if (a >= .9) return context.mc.ok;
    if (a >= .7) return context.mc.warn;
    return context.mc.bad;
  }

  Widget _kv(BuildContext context, IconData icon, String value, String label) => Expanded(
    child: Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(color: context.mc.surface, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: displayFont(Theme.of(context).textTheme.titleMedium).copyWith(fontWeight: FontWeight.w800),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(color: context.mc.muted),
          ),
        ],
      ),
    ),
  );

  Widget _pill(BuildContext context, String v, String l, Color c) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(color: c.withValues(alpha: .12), borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          Text(
            v,
            style: displayFont(Theme.of(context).textTheme.titleLarge).copyWith(color: c, fontWeight: FontWeight.w800),
          ),
          Text(l, style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    ),
  );
}

class _DailyChart extends StatelessWidget {
  const _DailyChart({required this.days});
  final List<DayStat> days;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final maxY = math.max(1, days.fold<int>(0, (a, d) => math.max(a, d.total))).toDouble();
    final n = days.length;
    final step = n <= 7 ? 1 : (n <= 30 ? 5 : 15);
    return BarChart(
      BarChartData(
        maxY: maxY,
        alignment: BarChartAlignment.spaceAround,
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: math.max(1, (maxY / 4).ceilToDouble()),
          getDrawingHorizontalLine: (_) => FlLine(color: cs.outlineVariant.withValues(alpha: .4), strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: math.max(1, (maxY / 4).ceilToDouble()),
              getTitlesWidget: (v, meta) => SideTitleWidget(
                meta: meta,
                child: Text(v.toInt().toString(), style: const TextStyle(fontSize: 10)),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              getTitlesWidget: (v, meta) {
                final i = v.toInt();
                if (i < 0 || i >= n || (n - 1 - i) % step != 0) return const SizedBox.shrink();
                final d = days[i].day;
                return SideTitleWidget(
                  meta: meta,
                  child: Text(n <= 7 ? fmtWeekday(d) : fmtDateShort(d), style: const TextStyle(fontSize: 10)),
                );
              },
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (g, gi, rod, ri) {
              final d = days[g.x];
              return BarTooltipItem(
                '${fmtDateShort(d.day)}\n✓ ${d.taken}  ✗ ${d.missed}  – ${d.skipped}',
                const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
              );
            },
          ),
        ),
        barGroups: [
          for (var i = 0; i < n; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: days[i].total.toDouble(),
                  width: n <= 7 ? 22 : (n <= 30 ? 7 : 2.5),
                  borderRadius: BorderRadius.circular(n <= 30 ? 4 : 1),
                  color: cs.surfaceContainerHighest,
                  rodStackItems: [
                    BarChartRodStackItem(0, days[i].taken.toDouble(), cs.primary),
                    BarChartRodStackItem(
                      days[i].taken.toDouble(),
                      (days[i].taken + days[i].missed).toDouble(),
                      context.mc.bad,
                    ),
                    BarChartRodStackItem(
                      (days[i].taken + days[i].missed).toDouble(),
                      days[i].total.toDouble(),
                      cs.outline.withValues(alpha: .5),
                    ),
                  ],
                ),
              ],
            ),
        ],
      ),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
    );
  }
}

class _MissedChart extends StatelessWidget {
  const _MissedChart({required this.byHour});
  final List<int> byHour;

  @override
  Widget build(BuildContext context) {
    final maxY = math.max(1, byHour.reduce(math.max)).toDouble();
    if (byHour.every((e) => e == 0)) {
      return const Center(child: Text('Keine vergessenen Einnahmen'));
    }
    return BarChart(
      BarChartData(
        maxY: maxY,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 20,
              getTitlesWidget: (v, meta) => v.toInt() % 3 == 0
                  ? SideTitleWidget(
                      meta: meta,
                      child: Text('${v.toInt()}h', style: const TextStyle(fontSize: 10)),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ),
        barGroups: [
          for (var h = 0; h < 24; h++)
            BarChartGroupData(
              x: h,
              barRods: [
                BarChartRodData(
                  toY: byHour[h].toDouble(),
                  width: 7,
                  borderRadius: BorderRadius.circular(3),
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [context.mc.warn, context.mc.bad],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Heatmap extends StatelessWidget {
  const _Heatmap({required this.days});
  final List<DayStat> days;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    // Spalten = Wochen, Zeilen = Wochentage
    final firstWeekday = days.first.day.weekday;
    final cells = <DayStat?>[for (var i = 1; i < firstWeekday; i++) null, ...days];
    final weeks = (cells.length / 7).ceil();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    for (var r = 0; r < 7; r++)
                      SizedBox(
                        height: 20,
                        width: 22,
                        child: Text(r.isEven ? weekdayShort[r] : '', style: const TextStyle(fontSize: 9.5)),
                      ),
                  ],
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final size = math.min(18.0, c.maxWidth / weeks - 2);
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          for (var w = 0; w < weeks; w++)
                            Column(
                              children: [
                                for (var r = 0; r < 7; r++)
                                  Builder(
                                    builder: (context) {
                                      final idx = w * 7 + r;
                                      final d = idx < cells.length ? cells[idx] : null;
                                      final a = d?.adherence;
                                      final color = d == null
                                          ? Colors.transparent
                                          : a == null
                                          ? cs.surfaceContainerHighest
                                          : heatColor(context, a);
                                      return Tooltip(
                                        message: d == null
                                            ? ''
                                            : '${fmtDateShort(d.day)}: ${a == null ? 'nichts geplant' : '${(a * 100).round()} %'}',
                                        child: Container(
                                          margin: const EdgeInsets.symmetric(vertical: 1),
                                          width: size,
                                          height: 18,
                                          decoration: BoxDecoration(
                                            color: color,
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                              ],
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Text('weniger ', style: TextStyle(fontSize: 10)),
                for (final a in [0.0, .5, .8, 1.0])
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 1.5),
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(color: heatColor(context, a), borderRadius: BorderRadius.circular(3)),
                  ),
                const Text(' Treue', style: TextStyle(fontSize: 10)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Kalenderfarbe: vergessen = Rot, sonst von hellem bis kräftigem Akzent.
Color heatColor(BuildContext context, double a) {
  final cs = Theme.of(context).colorScheme;
  if (a < .5) return Color.lerp(context.mc.bad, context.mc.bad.withValues(alpha: .55), a * 2)!;
  return Color.lerp(cs.primaryContainer, cs.primary, (a - .5) * 2)!;
}
