import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../logic/format.dart';
import '../../logic/schedule_engine.dart';
import '../../models/models.dart';
import '../../services/app_state.dart';
import '../sheets/dose_sheet.dart';
import '../theme.dart';
import '../widgets/blister.dart';
import '../widgets/common.dart';
import '../widgets/pill.dart';

/// Übersicht aller vergessenen Einnahmen – nachtragen, kommentieren, bestätigen.
class MissedScreen extends StatefulWidget {
  const MissedScreen({super.key});

  @override
  State<MissedScreen> createState() => _MissedScreenState();
}

class _MissedScreenState extends State<MissedScreen> {
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    // Nur unbestätigte Vorfälle; selbst als „vergessen“ markierte oder bestätigte zählen nur noch in der Statistik.
    final list = state.missedOpen..sort((a, b) => b.scheduledAt!.compareTo(a.scheduledAt!));
    final byDay = <DateTime, List<DoseLog>>{};
    for (final l in list) {
      byDay.putIfAbsent(ScheduleEngine.dateOnly(l.scheduledAt!), () => []).add(l);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Vergessene Einnahmen'),
        actions: [
          if (state.missedOpen.isNotEmpty)
            TextButton(onPressed: state.acknowledgeAll, child: const Text('Alle bestätigen')),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Hier landen Einnahmen, die nicht bestätigt wurden. Trag sie nach oder bestätige sie als vergessen.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ),
          if (list.isEmpty)
            const EmptyState(
              icon: Icons.verified_rounded,
              title: 'Nichts vergessen!',
              text: 'Weiter so – alle Einnahmen sind erledigt.',
            ),
          for (final day in byDay.keys) ...[
            SectionTitle(fmtDayHeader(day)),
            for (final (i, l) in byDay[day]!.indexed)
              _MissedTile(log: l).animate().fadeIn(delay: (30 * i).ms).slideX(begin: .05),
          ],
        ],
      ),
    );
  }
}

class _MissedTile extends StatelessWidget {
  const _MissedTile({required this.log});
  final DoseLog log;

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final m = state.medById(log.medicationId);
    if (m == null) return const SizedBox.shrink();
    final t = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                BlisterCup(
                  state: CupState.missed,
                  size: 44,
                  pill: PillIcon(color: m.color, form: m.form, size: 26),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m.name, style: displayFont(t.titleMedium)),
                      Text(
                        '${doseText(m, log.dose)} · geplant ${fmtTime(log.scheduledAt!)}'.toUpperCase(),
                        style: monoFont(TextStyle(fontSize: 11.5, color: context.mc.muted)),
                      ),
                    ],
                  ),
                ),
                Tag('offen', color: context.mc.bad),
              ],
            ),
            if (log.note?.isNotEmpty ?? false) ...[
              const SizedBox(height: 8),
              Text('Notiz: ${log.note}', style: t.bodySmall),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: context.mc.acc, foregroundColor: context.mc.onAcc),
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Nachtragen'),
                  onPressed: () async {
                    final at = await pickDateTime(context, log.scheduledAt!);
                    if (at == null || !context.mounted) return;
                    await takeWithChecks(context, m, scheduledAt: log.scheduledAt, dose: log.dose, at: at);
                  },
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.edit_note_rounded, size: 18),
                  label: const Text('Notiz'),
                  onPressed: () async {
                    final c = TextEditingController(text: log.note);
                    final note = await showDialog<String>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Notiz'),
                        content: TextField(
                          controller: c,
                          autofocus: true,
                          decoration: const InputDecoration(hintText: 'z. B. unterwegs, Übelkeit …'),
                        ),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Abbrechen')),
                          FilledButton(
                            onPressed: () => Navigator.pop(ctx, c.text.trim()),
                            child: const Text('Speichern'),
                          ),
                        ],
                      ),
                    );
                    if (note != null) await state.acknowledge(log, note: note);
                  },
                ),
                TextButton(onPressed: () => state.acknowledge(log), child: const Text('Vergessen bestätigen')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
