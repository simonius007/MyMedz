import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../logic/format.dart';
import '../../logic/schedule_engine.dart';
import '../../models/models.dart';
import '../../services/app_state.dart';
import '../theme.dart';
import '../widgets/blister.dart';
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
      appBar: AppBar(
        title: const Text('Medz'),
        titleTextStyle: displayFont(
          TextStyle(fontSize: 30, letterSpacing: -1, color: Theme.of(context).colorScheme.onSurface),
        ),
      ),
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
                ButtonSegment(value: false, label: Text('Aktiv · ${state.meds.length}')),
                ButtonSegment(value: true, label: Text('Archiv · ${state.archivedMeds.length}')),
              ],
              showSelectedIcon: false,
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
    final cs = Theme.of(context).colorScheme;
    final mc = context.mc;
    final daysLeft = ScheduleEngine.stockDaysLeft(m, DateTime.now());
    final end = ScheduleEngine.effectiveEnd(m.schedule);
    final details = [
      if (m.strength?.isNotEmpty ?? false) m.strength!,
      m.form.label,
      if (m.label?.isNotEmpty ?? false) m.label!,
    ].join(' · ').toUpperCase();
    // Vorrat als Mini-Blister mit 10 Fächern (Anteil grob über Reichweite bzw. Warnschwelle).
    double? ratio;
    if (m.stock != null) {
      if (m.refillThreshold != null && m.refillThreshold! > 0) {
        ratio = m.stock! / (m.refillThreshold! * 4);
      } else if (daysLeft != null) {
        ratio = daysLeft / 30;
      } else {
        ratio = m.stock! > 0 ? 1 : 0;
      }
      ratio = ratio.clamp(0, 1);
    }
    final filled = ratio == null ? 0 : (ratio * 10).ceil();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Bouncy(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MedDetailScreen(medId: m.id))),
        child: SurfaceCard(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          border: m.needsRefill ? Border.all(color: mc.ring) : null,
          child: Column(
            children: [
              Row(
                children: [
                  Hero(
                    tag: 'pill-${m.id}',
                    child: BlisterCup(
                      state: CupState.open,
                      size: 50,
                      pill: PillIcon(color: m.color, form: m.form, size: 30),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m.name,
                          style: displayFont(TextStyle(fontSize: 18, color: cs.onSurface)),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          details,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: monoFont(TextStyle(fontSize: 11, color: mc.muted, letterSpacing: .3)),
                        ),
                        const SizedBox(height: 3),
                        Text(scheduleSummary(m.schedule), style: TextStyle(fontSize: 12.5, color: mc.muted)),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: mc.muted),
                ],
              ),
              if (m.stock != null || end != null || m.maxDailyDose != null || m.maxPeriodDose != null) ...[
                const SizedBox(height: 10),
                PerfLines(
                  top: true,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 9, left: 4),
                    child: Row(
                      children: [
                        if (m.stock != null)
                          for (var i = 0; i < 10; i++)
                            Padding(
                              padding: const EdgeInsets.only(right: 3),
                              child: BlisterCup(state: i < filled ? CupState.open : CupState.taken, size: 11),
                            ),
                        const Spacer(),
                        Flexible(
                          flex: 6,
                          child: Text(
                            [
                              if (m.stock != null)
                                '${fmtNum(m.stock!)} ${m.unit}${daysLeft == null ? '' : ' · ~$daysLeft Tg.'}',
                              if (end != null) 'bis ${fmtDateShort(end)}',
                              if (m.maxDailyDose != null || m.maxPeriodDose != null) 'Limit',
                            ].join(' · '),
                            textAlign: TextAlign.right,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: m.needsRefill ? FontWeight.w700 : FontWeight.w400,
                              color: m.needsRefill ? mc.acc : mc.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
