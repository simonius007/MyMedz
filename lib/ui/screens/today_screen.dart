import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../logic/format.dart';
import '../../logic/schedule_engine.dart';
import '../../models/models.dart';
import '../../services/app_state.dart';
import '../sheets/dose_sheet.dart';
import '../sheets/profile_sheet.dart';
import '../theme.dart';
import '../widgets/blister.dart';
import '../widgets/common.dart';
import '../widgets/pill.dart';
import 'med_editor_screen.dart';
import 'missed_screen.dart';
import 'settings_screen.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  DateTime _day = ScheduleEngine.dateOnly(DateTime.now());

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 5) return 'Gute Nacht';
    if (h < 11) return 'Guten Morgen';
    if (h < 17) return 'Hallo';
    if (h < 22) return 'Guten Abend';
    return 'Gute Nacht';
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final t = Theme.of(context).textTheme;
    final mc = context.mc;
    final today = ScheduleEngine.dateOnly(DateTime.now());
    final isToday = _day == today;
    final entries = state.entriesFor(_day);
    final taken = entries.where((e) => e.state == EntryState.taken).length;
    final next = state.nextEntry();
    final profile = state.profile;

    return Scaffold(
      floatingActionButton: MedzFab(
        heroTag: 'fab-today',
        label: 'Medikament',
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MedEditorScreen())),
      ),
      body: RefreshIndicator(
        onRefresh: () => state.refresh(),
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 8, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              fmtDayHeader(DateTime.now()).toUpperCase().replaceFirst(',', ' ·'),
                              style: printLabel(context),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${_greeting()}${profile == null ? '' : ', ${profile.name}'}',
                              style: displayFont(
                                TextStyle(fontSize: 30, height: 1.08, letterSpacing: -1, color: t.bodyLarge?.color),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Bouncy(
                        onTap: () => showProfileSheet(context),
                        child: CircleAvatar(
                          radius: 21,
                          backgroundColor: mc.sel,
                          child: Text(profile?.emoji ?? '🙂', style: const TextStyle(fontSize: 19)),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Einstellungen',
                        icon: const Icon(Icons.settings_outlined),
                        onPressed: () =>
                            Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: _WeekStrip(selected: _day, onSelect: (d) => setState(() => _day = d)),
            ),
            if (state.missedOpen.isNotEmpty)
              SliverToBoxAdapter(
                child: _AlertCard(
                  title: '${state.missedOpen.length} vergessene Einnahme${state.missedOpen.length == 1 ? '' : 'n'}',
                  action: 'Nachtragen',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MissedScreen())),
                ).animate().fadeIn().slideX(begin: -.04),
              ),
            for (final m in state.refillNeeded)
              SliverToBoxAdapter(
                child: _AlertCard(
                  title: '${m.name}: noch ${fmtNum(m.stock!)} ${m.unit}',
                  subtitle: ScheduleEngine.stockDaysLeft(m, DateTime.now()) == null
                      ? null
                      : 'reicht ca. ${ScheduleEngine.stockDaysLeft(m, DateTime.now())} Tage',
                  action: 'Nachfüllen',
                  onTap: () => refillDialog(context, state, m),
                ),
              ),
            if (state.meds.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.medication_outlined,
                  title: 'Noch keine Medikamente',
                  text: 'Füge dein erstes Medikament hinzu – mit Farbe, Label und Einnahmeplan.',
                  action: FilledButton.icon(
                    onPressed: () =>
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const MedEditorScreen())),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Medikament hinzufügen'),
                  ),
                ),
              )
            else ...[
              if (entries.isEmpty)
                SliverToBoxAdapter(
                  child: EmptyState(
                    icon: Icons.event_available_outlined,
                    title: isToday ? 'Heute nichts geplant' : 'Nichts geplant',
                    text: 'An diesem Tag stehen keine Einnahmen an.',
                  ),
                )
              else
                SliverToBoxAdapter(
                  child: FoilPanel(
                    margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                    padding: const EdgeInsets.fromLTRB(10, 12, 10, 8),
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(6, 0, 6, 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'TAGESSTREIFEN · ${fmtWeekday(_day).toUpperCase()} ${fmtDateShort(_day)}',
                                  style: printLabel(context),
                                ),
                              ),
                              Text('$taken / ${entries.length}', style: printLabel(context)),
                            ],
                          ),
                        ),
                        BlisterGrid(
                          children: [
                            for (final (i, e) in entries.indexed)
                              _DoseCell(
                                entry: e,
                                canHold: isToday || _day.isBefore(today),
                              ).animate().fadeIn(delay: (30 * i).ms, duration: 260.ms),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              if (entries.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Fach antippen für Details · gedrückt halten zum Durchdrücken',
                      textAlign: TextAlign.center,
                      style: t.bodySmall?.copyWith(color: mc.muted),
                    ),
                  ),
                ),
              if (isToday && next != null) SliverToBoxAdapter(child: _NextCard(next: next)),
              if (state.asNeededMeds.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 22, 22, 8),
                    child: Text('BEI BEDARF', style: printLabel(context)),
                  ),
                ),
                SliverList.list(children: [for (final m in state.asNeededMeds) _AsNeededCard(medId: m.id)]),
              ],
            ],
            const SliverToBoxAdapter(child: SizedBox(height: 110)),
          ],
        ),
      ),
    );
  }
}

Future<void> refillDialog(BuildContext context, AppState state, Medication med) async {
  final c = TextEditingController();
  final v = await showDialog<double>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('${med.name} nachfüllen'),
      content: TextField(
        controller: c,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(hintText: 'Menge, z. B. 30', suffixText: med.unit),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Abbrechen')),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, double.tryParse(c.text.replaceAll(',', '.'))),
          child: const Text('Hinzufügen'),
        ),
      ],
    ),
  );
  if (v != null && v > 0) await state.refill(med, v);
}

CupState cupStateOf(EntryState s) => switch (s) {
  EntryState.taken => CupState.taken,
  EntryState.skipped => CupState.skipped,
  EntryState.missed => CupState.missed,
  EntryState.due => CupState.due,
  EntryState.upcoming => CupState.open,
};

/// Ein Fach im Tagesstreifen: Näpfchen, Uhrzeit, Name.
class _DoseCell extends StatelessWidget {
  const _DoseCell({required this.entry, required this.canHold});
  final DoseEntry entry;
  final bool canHold;

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final mc = context.mc;
    final cs = Theme.of(context).colorScheme;
    final done = e.state == EntryState.taken;
    final hold = canHold && e.state != EntryState.taken && e.state != EntryState.skipped;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
      child: Column(
        children: [
          BlisterCup(
            state: cupStateOf(e.state),
            size: 62,
            pill: PillIcon(color: e.med.color, form: e.med.form, size: 36),
            onTap: () => showDoseSheet(context, e),
            onHold: hold
                ? () => takeWithChecks(context, e.med, scheduledAt: e.occ.at, dose: e.occ.dose, haptic: false)
                : null,
          ),
          const SizedBox(height: 4),
          Text(
            done && e.log?.takenAt != null
                ? '✓ ${fmtTime(e.log!.takenAt!)}'
                      '${sameDay(e.log!.takenAt!, e.occ.at) ? '' : '\n${fmtWeekday(e.log!.takenAt!)} ${fmtDateShort(e.log!.takenAt!)}'}'
                : fmtTime(e.occ.at),
            textAlign: TextAlign.center,
            style: monoFont(
              TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: switch (e.state) {
                  EntryState.due || EntryState.missed => mc.acc,
                  EntryState.taken || EntryState.skipped => mc.muted,
                  EntryState.upcoming => cs.onSurface,
                },
              ),
            ),
          ),
          Text(
            e.med.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: mc.muted,
              decoration: done ? TextDecoration.lineThrough : null,
              decorationColor: mc.muted,
            ),
          ),
        ],
      ),
    );
  }
}

/// Nächste Einnahme mit direkter Aktion (Signalrot = jetzt handeln).
class _NextCard extends StatelessWidget {
  const _NextCard({required this.next});
  final DoseEntry next;

  @override
  Widget build(BuildContext context) {
    final mc = context.mc;
    final n = next;
    final now = DateTime.now();
    final m = n.med;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      decoration: BoxDecoration(color: mc.accSoft, borderRadius: BorderRadius.circular(22)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  n.occ.at.isAfter(now)
                      ? '${fmtTime(n.occ.at)} · IN ${fmtDuration(n.occ.at.difference(now)).toUpperCase()}'
                      : 'JETZT FÄLLIG · ${fmtTime(n.occ.at)}',
                  style: printLabel(context, color: mc.onAccSoft, size: 11),
                ),
                const SizedBox(height: 2),
                Text(
                  [m.name, if (m.strength?.isNotEmpty ?? false) m.strength!].join(' '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: displayFont(TextStyle(fontSize: 19, color: mc.onAccSoft, height: 1.15)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: mc.acc,
              foregroundColor: mc.onAcc,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            ),
            onPressed: () {
              // Fällige Einnahme direkt eintragen, sonst Detail-Sheet mit „vorzeitig“.
              if (n.state == EntryState.due) {
                takeWithChecks(context, m, scheduledAt: n.occ.at, dose: n.occ.dose);
              } else {
                showDoseSheet(context, n);
              }
            },
            child: const Text('Jetzt nehmen'),
          ),
        ],
      ),
    );
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({required this.selected, required this.onSelect});
  final DateTime selected;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final mc = context.mc;
    final today = ScheduleEngine.dateOnly(DateTime.now());
    final days = [for (var i = -5; i <= 1; i++) DateTime(today.year, today.month, today.day + i)];
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
      child: Row(
        children: [
          for (final d in days)
            Expanded(
              child: Builder(
                builder: (context) {
                  final sel = d == selected;
                  final entries = state.entriesFor(d);
                  final missed = entries.any((e) => e.state == EntryState.missed);
                  final done =
                      entries.isNotEmpty &&
                      entries.every((e) => e.state == EntryState.taken || e.state == EntryState.skipped);
                  final fg = sel ? cs.surface : cs.onSurface;
                  return Bouncy(
                    onTap: () => onSelect(d),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 2.5),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: sel ? cs.onSurface : mc.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: sel ? cs.onSurface : (d == today ? cs.onSurface : mc.line)),
                      ),
                      child: Column(
                        children: [
                          Text(
                            fmtWeekday(d).toUpperCase().replaceAll('.', ''),
                            style: monoFont(TextStyle(fontSize: 10, letterSpacing: 1, color: sel ? fg : mc.muted)),
                          ),
                          Text('${d.day}', style: displayFont(TextStyle(fontSize: 17, color: fg))),
                          const SizedBox(height: 3),
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: entries.isEmpty
                                  ? Colors.transparent
                                  : missed
                                  ? mc.acc
                                  : done
                                  ? fg
                                  : (sel ? fg.withValues(alpha: .35) : mc.line),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// Hinweis mit rotem Punkt: hier ist etwas zu tun.
class _AlertCard extends StatelessWidget {
  const _AlertCard({required this.title, required this.action, this.subtitle, this.onTap});
  final String title;
  final String? subtitle;
  final String action;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final mc = context.mc;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Bouncy(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: mc.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: mc.ring),
          ),
          child: Row(
            children: [
              const ActionDot(),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    if (subtitle != null) Text(subtitle!, style: TextStyle(fontSize: 12.5, color: mc.muted)),
                  ],
                ),
              ),
              Text(
                action,
                style: TextStyle(color: mc.acc, fontWeight: FontWeight.w700, fontSize: 13.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AsNeededCard extends StatelessWidget {
  const _AsNeededCard({required this.medId});
  final String medId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final m = state.medById(medId)!;
    final mc = context.mc;
    final count = state.asNeededLogsOn(DateTime.now()).where((l) => l.medicationId == m.id).length;
    return SurfaceCard(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
      child: Row(
        children: [
          BlisterCup(
            state: CupState.open,
            size: 42,
            pill: PillIcon(color: m.color, form: m.form, size: 24),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  [m.name, if (m.strength?.isNotEmpty ?? false) m.strength!].join(' '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
                Text('HEUTE $count×', style: monoFont(TextStyle(fontSize: 11.5, color: mc.muted))),
              ],
            ),
          ),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              visualDensity: VisualDensity.compact,
            ),
            onPressed: () => showAsNeededSheet(context, m),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Einnahme'),
          ),
        ],
      ),
    );
  }
}
