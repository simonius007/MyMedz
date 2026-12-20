import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../logic/format.dart';
import '../../logic/schedule_engine.dart';
import '../../models/models.dart';
import '../../services/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/pill.dart';
import 'med_detail_screen.dart';
import 'med_editor_screen.dart';

class MedsScreen extends StatefulWidget {
  const MedsScreen({super.key});

  @override
  State<MedsScreen> createState() => _MedsScreenState();
}

class _MedsScreenState extends State<MedsScreen> {
  bool _archived = false;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final list = _archived ? state.archivedMeds : state.meds;
    return Scaffold(
      appBar: AppBar(title: const Text('Medz')),
      floatingActionButton: MedzFab(
        heroTag: 'fab-meds',
        label: 'Neu',
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MedEditorScreen())),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 110),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: false, label: Text('Aktiv (${state.meds.length})')),
                ButtonSegment(value: true, label: Text('Archiv (${state.archivedMeds.length})')),
              ],
              selected: {_archived},
              onSelectionChanged: (s) => setState(() => _archived = s.first),
            ),
          ),
          if (list.isEmpty)
            EmptyState(
              icon: _archived ? Icons.inventory_2_outlined : Icons.medication_outlined,
              title: _archived ? 'Archiv ist leer' : 'Noch keine Medikamente',
              text: _archived
                  ? 'Abgesetzte Medikamente landen hier – mit ihrer Historie.'
                  : 'Tippe auf „Neu“, um dein erstes Medikament anzulegen.',
            ),
          for (final (i, m) in list.indexed)
            MedCard(med: m).animate().fadeIn(delay: (40 * i).ms).slideY(begin: .1, curve: Curves.easeOutCubic),
        ],
      ),
    );
  }
}

class MedCard extends StatelessWidget {
  const MedCard({super.key, required this.med});
  final Medication med;

  @override
  Widget build(BuildContext context) {
    final m = med;
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final daysLeft = ScheduleEngine.stockDaysLeft(m, DateTime.now());
    final end = ScheduleEngine.effectiveEnd(m.schedule);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Bouncy(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MedDetailScreen(medId: m.id))),
        child: SurfaceCard(
          padding: EdgeInsets.zero,
          radius: 24,
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: m.color.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? .22 : .14),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      alignment: Alignment.center,
                      child: Hero(
                        tag: 'pill-${m.id}',
                        child: PillIcon(color: m.color, form: m.form, size: 38),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  m.name,
                                  style: displayFont(t.titleMedium).copyWith(fontSize: 18),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (m.strength?.isNotEmpty ?? false) ...[
                                const SizedBox(width: 6),
                                Text(m.strength!, style: t.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                              ],
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(scheduleSummary(m.schedule), style: t.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              if (m.label?.isNotEmpty ?? false) Tag(m.label!, color: m.color),
                              if (m.stock != null)
                                Tag(
                                  '${fmtNum(m.stock!)} ${m.unit}${daysLeft == null ? '' : ' · ~$daysLeft Tg.'}',
                                  color: m.needsRefill ? context.mc.warn : cs.onSurfaceVariant,
                                  icon: Icons.inventory_2_rounded,
                                ),
                              if (end != null)
                                Tag('bis ${fmtDateShort(end)}', color: cs.onSurfaceVariant, icon: Icons.flag_rounded),
                              if (m.maxDailyDose != null || m.maxPeriodDose != null)
                                Tag('Limit', color: context.mc.bad, icon: Icons.speed_rounded),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
