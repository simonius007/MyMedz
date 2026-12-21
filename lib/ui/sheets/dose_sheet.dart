import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../logic/dose_rules.dart';
import '../../logic/format.dart';
import '../../models/models.dart';
import '../../services/app_state.dart';
import '../theme.dart';
import '../widgets/blister.dart';
import '../widgets/common.dart';
import '../widgets/pill.dart';

/// Einnahme eintragen inkl. Prüfung der Höchstdosis. Gibt true zurück, wenn gespeichert.
Future<bool> takeWithChecks(
  BuildContext context,
  Medication med, {
  DateTime? scheduledAt,
  required double dose,
  DateTime? at,
  String? note,
  // false, wenn schon eine eigene Vibration läuft (Durchdrücken im Blister):
  // ein zusätzlicher System-Klick würde sie sonst sofort abbrechen.
  bool haptic = true,
}) async {
  final state = context.read<AppState>();
  final when = at ?? DateTime.now();
  final warnings = await state.checkTake(med, dose, when, scheduledAt: scheduledAt);
  if (warnings.isNotEmpty) {
    if (!context.mounted) return false;
    HapticFeedback.heavyImpact();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: Icon(Icons.warning_amber_rounded, color: context.mc.warn, size: 40),
        title: const Text('Achtung'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final w in warnings)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('• '),
                    Expanded(child: Text(w)),
                  ],
                ),
              ),
            const SizedBox(height: 4),
            Text(
              'Im Zweifel bitte Arzt oder Apotheke fragen.',
              style: Theme.of(c).textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Abbrechen')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: context.mc.warn, foregroundColor: context.mc.onStatus),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Trotzdem eintragen'),
          ),
        ],
      ),
    );
    if (ok != true) return false;
  }
  await state.take(med, scheduledAt: scheduledAt, at: when, dose: dose, note: note);
  if (haptic) HapticFeedback.mediumImpact();
  return true;
}

/// Detail-Sheet für eine geplante Einnahme.
Future<void> showDoseSheet(BuildContext context, DoseEntry e) => showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  builder: (_) => _DoseSheet(entry: e),
);

class _DoseSheet extends StatefulWidget {
  const _DoseSheet({required this.entry});
  final DoseEntry entry;

  @override
  State<_DoseSheet> createState() => _DoseSheetState();
}

class _DoseSheetState extends State<_DoseSheet> {
  late double _dose = widget.entry.log?.dose ?? widget.entry.occ.dose;

  @override
  Widget build(BuildContext context) {
    final e = widget.entry;
    final m = e.med;
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final state = context.read<AppState>();
    final (statusText, statusColor) = switch (e.state) {
      EntryState.taken => (
        sameDay(e.log!.takenAt!, e.occ.at)
            ? 'Genommen ${fmtTakenLong(e.log!.takenAt!, e.occ.at)}'
            : 'Nachgenommen ${fmtTakenLong(e.log!.takenAt!, e.occ.at)}',
        cs.onSurface,
      ),
      EntryState.skipped => ('Übersprungen', context.mc.muted),
      EntryState.missed => ('Vergessen', context.mc.acc),
      EntryState.due => ('Jetzt fällig', context.mc.acc),
      EntryState.upcoming => ('Geplant', context.mc.muted),
    };

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 0, 24, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                BlisterCup(
                  state: switch (e.state) {
                    EntryState.taken => CupState.taken,
                    EntryState.skipped => CupState.skipped,
                    EntryState.missed => CupState.missed,
                    EntryState.due => CupState.due,
                    EntryState.upcoming => CupState.open,
                  },
                  size: 76,
                  pill: PillIcon(color: m.color, form: m.form, size: 46),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${fmtTime(e.occ.at)} · ${statusText.toUpperCase()}',
                        style: printLabel(context, color: statusColor, size: 11),
                      ),
                      Text(
                        [m.name, if (m.strength?.isNotEmpty ?? false) m.strength!].join(' '),
                        style: displayFont(TextStyle(fontSize: 24, height: 1.1, color: cs.onSurface)),
                      ),
                      Text(
                        [fmtDayHeader(e.occ.at), if (m.label?.isNotEmpty ?? false) m.label!].join(' · '),
                        style: t.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _DoseStepper(value: _dose, unit: m.unit, onChanged: (v) => setState(() => _dose = v)),
            if (e.log?.note?.isNotEmpty ?? false) ...[
              const SizedBox(height: 8),
              Text('Notiz: ${e.log!.note}', style: t.bodySmall),
            ],
            const SizedBox(height: 20),
            if (e.state != EntryState.taken) ...[
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: context.mc.acc,
                    foregroundColor: context.mc.onAcc,
                    minimumSize: const Size.fromHeight(54),
                  ),
                  icon: const Icon(Icons.check_rounded),
                  label: Text(
                    e.occ.at.isAfter(DateTime.now()) ? 'Durchdrücken · vorzeitig genommen' : 'Durchdrücken · genommen',
                  ),
                  onPressed: () async {
                    if (await takeWithChecks(context, m, scheduledAt: e.occ.at, dose: _dose) && context.mounted) {
                      Navigator.pop(context);
                      toast(context, '${m.name} eingetragen');
                    }
                  },
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.schedule_rounded),
                      label: const Text('Andere Zeit'),
                      onPressed: () async {
                        final at = await pickDateTime(context, e.occ.at);
                        if (at == null || !context.mounted) return;
                        if (await takeWithChecks(context, m, scheduledAt: e.occ.at, dose: _dose, at: at) &&
                            context.mounted) {
                          Navigator.pop(context);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (e.state != EntryState.skipped)
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.skip_next_rounded),
                        label: const Text('Auslassen'),
                        onPressed: () async {
                          await state.skip(m, e.occ.at, _dose);
                          if (context.mounted) Navigator.pop(context);
                        },
                      ),
                    ),
                ],
              ),
            ],
            // Direkt als „vergessen“ markieren (gilt damit als bestätigt).
            if (!e.occ.at.isAfter(DateTime.now()) && !(e.log?.status == LogStatus.missed && e.log!.acknowledged)) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.mc.acc,
                    side: BorderSide(color: context.mc.ring),
                  ),
                  icon: const Icon(Icons.event_busy_rounded),
                  label: Text(e.state == EntryState.missed ? 'Vergessen bestätigen' : 'Vergessen'),
                  onPressed: () async {
                    await state.markMissed(m, e.occ.at, _dose);
                    if (context.mounted) {
                      Navigator.pop(context);
                      toast(context, '${m.name} als vergessen vermerkt', icon: Icons.event_busy_rounded);
                    }
                  },
                ),
              ),
            ],
            if (e.log != null) ...[
              const SizedBox(height: 10),
              TextButton.icon(
                icon: const Icon(Icons.undo_rounded),
                label: const Text('Eintrag zurücksetzen'),
                onPressed: () async {
                  await state.undo(e.log!);
                  if (context.mounted) Navigator.pop(context);
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DoseStepper extends StatelessWidget {
  const _DoseStepper({required this.value, required this.unit, required this.onChanged});
  final double value;
  final String unit;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(color: context.mc.sel, borderRadius: BorderRadius.circular(18)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: value > 0.25 ? () => onChanged(value - (value <= 1 ? .25 : .5)) : null,
            icon: const Icon(Icons.remove_rounded),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
            child: Text(
              '${fmtNum(value)} $unit',
              key: ValueKey(value),
              style: monoFont(TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: cs.onSurface)),
            ),
          ),
          IconButton(onPressed: () => onChanged(value + (value < 1 ? .25 : .5)), icon: const Icon(Icons.add_rounded)),
        ],
      ),
    );
  }
}

Future<DateTime?> pickDateTime(BuildContext context, DateTime initial) async {
  final now = DateTime.now();
  final date = await showDatePicker(
    context: context,
    initialDate: initial.isAfter(now) ? now : initial,
    firstDate: now.subtract(const Duration(days: 365)),
    lastDate: now,
  );
  if (date == null || !context.mounted) return null;
  final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(initial));
  if (time == null) return null;
  return DateTime(date.year, date.month, date.day, time.hour, time.minute);
}

/// Sheet für Bedarfsmedikation.
Future<void> showAsNeededSheet(BuildContext context, Medication m) => showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  builder: (_) => _AsNeededSheet(med: m),
);

class _AsNeededSheet extends StatefulWidget {
  const _AsNeededSheet({required this.med});
  final Medication med;

  @override
  State<_AsNeededSheet> createState() => _AsNeededSheetState();
}

class _AsNeededSheetState extends State<_AsNeededSheet> {
  late double _dose = widget.med.schedule.dose;
  final _note = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final m = widget.med;
    final state = context.watch<AppState>();
    final t = Theme.of(context).textTheme;
    final logs = state.logsOf(m.id).where((l) => l.status == LogStatus.taken).toList();
    final next = DoseRules.nextAllowed(m, logs);
    final now = DateTime.now();
    final last = logs.isEmpty ? null : logs.first;
    final today = state.asNeededLogsOn(now).where((l) => l.medicationId == m.id).fold<double>(0, (a, l) => a + l.dose);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 0, 24, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BlisterCup(
              state: CupState.open,
              size: 76,
              pill: PillIcon(color: m.color, form: m.form, size: 46),
            ),
            const SizedBox(height: 10),
            Text(m.name, style: displayFont(TextStyle(fontSize: 24, color: Theme.of(context).colorScheme.onSurface))),
            const SizedBox(height: 4),
            Text(
              [
                if (last != null) 'Zuletzt: ${fmtDateShort(last.takenAt!)} ${fmtTime(last.takenAt!)}',
                'Heute: ${fmtNum(today)}${m.maxDailyDose != null ? ' / max. ${fmtNum(m.maxDailyDose!)}' : ''} ${m.unit}',
              ].join(' · '),
              style: t.bodyMedium,
              textAlign: TextAlign.center,
            ),
            if (next != null && next.isAfter(now)) ...[
              const SizedBox(height: 10),
              Tag(
                'Nächste Einnahme frühestens ${fmtTime(next)} (in ${fmtDuration(next.difference(now))})',
                color: context.mc.acc,
                icon: Icons.hourglass_top_rounded,
              ),
            ],
            const SizedBox(height: 16),
            _DoseStepper(value: _dose, unit: m.unit, onChanged: (v) => setState(() => _dose = v)),
            const SizedBox(height: 12),
            TextField(
              controller: _note,
              decoration: const InputDecoration(hintText: 'Notiz (z. B. Grund) – optional'),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                icon: const Icon(Icons.check_rounded),
                label: const Text('Jetzt eingenommen'),
                onPressed: () async {
                  final ok = await takeWithChecks(
                    context,
                    m,
                    dose: _dose,
                    note: _note.text.trim().isEmpty ? null : _note.text.trim(),
                  );
                  if (ok && context.mounted) {
                    Navigator.pop(context);
                    toast(context, '${m.name} eingetragen');
                  }
                },
              ),
            ).animate().fadeIn(),
          ],
        ),
      ),
    );
  }
}
