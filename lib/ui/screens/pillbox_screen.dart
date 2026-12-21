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

/// Wochen-Pillenbox als ein großer Blister: 7 Tage × 4 Tageszeiten, frontal und ohne Drehen.
/// Tippen öffnet ein Fach, gedrückt halten drückt alle offenen Einnahmen darin durch.
class PillboxScreen extends StatefulWidget {
  const PillboxScreen({super.key});

  @override
  State<PillboxScreen> createState() => _PillboxScreenState();
}

/// ISO-Kalenderwoche.
int isoWeek(DateTime d) {
  final thursday = d.add(Duration(days: 4 - d.weekday));
  final jan1 = DateTime(thursday.year);
  return 1 + thursday.difference(jan1).inDays ~/ 7;
}

class _PillboxScreenState extends State<PillboxScreen> {
  int _weekOffset = 0;

  DateTime get _monday {
    final d = ScheduleEngine.dateOnly(DateTime.now());
    return DateTime(d.year, d.month, d.day - (d.weekday - 1) + 7 * _weekOffset);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final t = Theme.of(context).textTheme;
    final mc = context.mc;
    final monday = _monday;
    final days = [for (var i = 0; i < 7; i++) DateTime(monday.year, monday.month, monday.day + i)];
    final grid = [for (final d in days) _group(state.entriesFor(d))];
    final medsInWeek = {
      for (final g in grid)
        for (final s in g)
          for (final e in s) e.med.id: e.med,
    }.values.toList();
    final today = ScheduleEngine.dateOnly(DateTime.now());

    return Scaffold(
      appBar: AppBar(title: const Text('Pillenbox'), titleTextStyle: _bigTitle(context)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(color: mc.sel, borderRadius: BorderRadius.circular(999)),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Vorige Woche',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(() => _weekOffset--),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: _weekOffset == 0 ? null : () => setState(() => _weekOffset = 0),
                    child: Text(
                      'KW ${isoWeek(monday)} · ${days.first.day}.–${fmtDateShort(days.last)}'
                      '${_weekOffset == 0 ? '' : '  ↺'}',
                      textAlign: TextAlign.center,
                      style: monoFont(t.titleSmall).copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Nächste Woche',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(() => _weekOffset++),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          FoilPanel(
            padding: const EdgeInsets.fromLTRB(6, 12, 6, 6),
            child: LayoutBuilder(
              builder: (context, c) {
                const labelW = 44.0;
                final cellW = (c.maxWidth - labelW) / 4;
                final cup = (cellW - 18).clamp(28.0, 48.0);
                return Column(
                  children: [
                    Row(
                      children: [
                        const SizedBox(width: labelW),
                        for (final s in DaySlot.values)
                          SizedBox(
                            width: cellW,
                            child: Text(
                              s.label.toUpperCase(),
                              textAlign: TextAlign.center,
                              style: printLabel(context, size: 9.5),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    for (var d = 0; d < 7; d++)
                      _dayRow(
                        context,
                        days[d],
                        grid[d],
                        days[d] == today,
                        d < 6,
                        labelW,
                        cellW,
                        cup,
                      ).animate().fadeIn(delay: (d * 35).ms, duration: 260.ms),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 14,
            runSpacing: 6,
            children: [
              _Legend(state: CupState.open, text: 'offen'),
              _Legend(state: CupState.taken, text: 'genommen'),
              _Legend(state: CupState.missed, text: 'vergessen'),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Fach antippen zum Öffnen · gedrückt halten zum Durchdrücken',
            textAlign: TextAlign.center,
            style: t.bodySmall?.copyWith(color: mc.muted),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(child: Text('FARBCODE', style: printLabel(context))),
              Text(
                '${medsInWeek.length} ${medsInWeek.length == 1 ? 'Medikament' : 'Medikamente'}',
                style: t.labelMedium?.copyWith(color: mc.muted),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (medsInWeek.isEmpty) Text('In dieser Woche ist nichts geplant.', style: TextStyle(color: mc.muted)),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in medsInWeek)
                Container(
                  padding: const EdgeInsets.fromLTRB(6, 5, 14, 5),
                  decoration: BoxDecoration(
                    color: mc.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: mc.line),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PillIcon(color: m.color, form: m.form, size: 24),
                      const SizedBox(width: 6),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(m.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                          if (m.label?.isNotEmpty ?? false)
                            Text(m.label!, style: TextStyle(fontSize: 11, color: mc.muted)),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dayRow(
    BuildContext context,
    DateTime day,
    List<List<DoseEntry>> slots,
    bool isToday,
    bool perfBelow,
    double labelW,
    double cellW,
    double cup,
  ) {
    final mc = context.mc;
    final cs = Theme.of(context).colorScheme;
    final label = SizedBox(
      width: labelW,
      child: Padding(
        padding: const EdgeInsets.only(left: 8),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '${weekdayShort[day.weekday - 1].toUpperCase()}\n',
                style: TextStyle(fontWeight: isToday ? FontWeight.w800 : FontWeight.w600),
              ),
              TextSpan(text: '${day.day}.'),
            ],
          ),
          style: monoFont(TextStyle(fontSize: 11.5, height: 1.25, color: isToday ? cs.onSurface : mc.muted)),
        ),
      ),
    );
    final row = Row(
      children: [
        label,
        for (var s = 0; s < 4; s++)
          SizedBox(
            width: cellW,
            child: PerfLines(
              left: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Center(child: _slotCup(context, day, DaySlot.values[s], slots[s], cup)),
              ),
            ),
          ),
      ],
    );
    if (isToday) {
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 2),
        decoration: BoxDecoration(color: mc.surface, borderRadius: BorderRadius.circular(16)),
        // Rahmen als Vordergrund, damit er keine Breite kostet (sonst Überlauf in der Zeile).
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cs.onSurface, width: 1.5),
        ),
        child: row,
      );
    }
    return PerfLines(bottom: perfBelow, child: row);
  }

  Widget _slotCup(BuildContext context, DateTime day, DaySlot slot, List<DoseEntry> entries, double size) {
    if (entries.isEmpty) return BlisterCup(state: CupState.empty, size: size * .8);
    final open = entries.where((e) => e.state != EntryState.taken && e.state != EntryState.skipped).toList();
    final CupState st;
    if (open.isEmpty) {
      st = entries.every((e) => e.state == EntryState.skipped) ? CupState.skipped : CupState.taken;
    } else if (open.any((e) => e.state == EntryState.missed)) {
      st = CupState.missed;
    } else if (open.any((e) => e.state == EntryState.due)) {
      st = CupState.due;
    } else {
      st = CupState.open;
    }
    final first = (open.isEmpty ? entries : open).first.med;
    final canTake = open.isNotEmpty && !day.isAfter(DateTime.now());
    return Stack(
      clipBehavior: Clip.none,
      children: [
        BlisterCup(
          state: st,
          size: size,
          pill: PillIcon(color: first.color, form: first.form, size: size * .58),
          onTap: () => _showCompartment(context, day, slot),
          onHold: canTake ? () => _takeAll(context, open, haptic: false) : null,
        ),
        if (open.length > 1)
          Positioned(
            right: 0,
            top: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.onSurface,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${open.length}',
                style: monoFont(
                  TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.surface),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _takeAll(BuildContext context, List<DoseEntry> open, {bool haptic = true}) async {
    for (final e in open) {
      if (!await takeWithChecks(context, e.med, scheduledAt: e.occ.at, dose: e.occ.dose, haptic: haptic)) break;
      if (!context.mounted) return;
    }
  }

  List<List<DoseEntry>> _group(List<DoseEntry> entries) {
    final slots = List.generate(4, (_) => <DoseEntry>[]);
    for (final e in entries) {
      slots[DaySlot.of(e.occ.at).index].add(e);
    }
    return slots;
  }

  Future<void> _showCompartment(BuildContext context, DateTime day, DaySlot slot) async {
    await showModalBottomSheet(
      context: context,
      builder: (_) => Consumer<AppState>(
        builder: (context, state, _) {
          final mc = context.mc;
          final fresh = state.entriesFor(day).where((e) => DaySlot.of(e.occ.at) == slot).toList();
          final open = fresh.where((e) => e.state != EntryState.taken && e.state != EntryState.skipped).toList();
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${fmtWeekdayLong(day).toUpperCase()} · ${slot.label.toUpperCase()}',
                    style: printLabel(context),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    fresh.length == 1 ? '1 Einnahme' : '${fresh.length} Einnahmen',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  SurfaceCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (final (i, e) in fresh.indexed) ...[
                          if (i > 0) const Divider(),
                          ListTile(
                            leading: BlisterCup(
                              state: switch (e.state) {
                                EntryState.taken => CupState.taken,
                                EntryState.skipped => CupState.skipped,
                                EntryState.missed => CupState.missed,
                                EntryState.due => CupState.due,
                                EntryState.upcoming => CupState.open,
                              },
                              size: 38,
                              pill: PillIcon(color: e.med.color, form: e.med.form, size: 22),
                            ),
                            title: Text(e.med.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                            subtitle: Text(
                              [
                                fmtTime(e.occ.at),
                                doseText(e.med, e.occ.dose),
                                if (e.state == EntryState.taken && e.log?.takenAt != null)
                                  sameDay(e.log!.takenAt!, e.occ.at)
                                      ? 'genommen ${fmtTime(e.log!.takenAt!)}'
                                      : 'nachgenommen ${fmtTakenShort(e.log!.takenAt!, e.occ.at)}',
                              ].join(' · '),
                              style: monoFont(TextStyle(fontSize: 12, color: mc.muted)),
                            ),
                            trailing: Icon(Icons.chevron_right_rounded, color: mc.muted),
                            onTap: () => showDoseSheet(context, e),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (open.isNotEmpty && !day.isAfter(DateTime.now())) ...[
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: mc.acc, foregroundColor: mc.onAcc),
                        child: Text(open.length == 1 ? 'Durchdrücken · genommen' : 'Alle ${open.length} genommen'),
                        onPressed: () async {
                          await _takeAll(context, open);
                          if (context.mounted) Navigator.pop(context);
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

TextStyle _bigTitle(BuildContext context) =>
    displayFont(TextStyle(fontSize: 30, color: Theme.of(context).colorScheme.onSurface, letterSpacing: -1));

class _Legend extends StatelessWidget {
  const _Legend({required this.state, required this.text});
  final CupState state;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      BlisterCup(
        state: state,
        size: 18,
        pill: const PillIcon(color: Colors.white, form: MedForm.oval, size: 11),
      ),
      const SizedBox(width: 4),
      Text(text, style: TextStyle(fontSize: 12.5, color: context.mc.muted)),
    ],
  );
}
