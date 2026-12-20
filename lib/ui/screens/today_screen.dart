import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../logic/format.dart';
import '../../logic/schedule_engine.dart';
import '../../models/models.dart';
import '../../services/app_state.dart';
import '../sheets/dose_sheet.dart';
import '../sheets/profile_sheet.dart';
import '../theme.dart';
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
    final cs = Theme.of(context).colorScheme;
    final today = ScheduleEngine.dateOnly(DateTime.now());
    final isToday = _day == today;
    final entries = state.entriesFor(_day);
    final taken = entries.where((e) => e.state == EntryState.taken).length;
    final total = entries.length;
    final next = state.nextEntry();
    final profile = state.profile;

    final groups = <DaySlot, List<DoseEntry>>{};
    for (final e in entries) {
      groups.putIfAbsent(DaySlot.of(e.occ.at), () => []).add(e);
    }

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
                  padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${_greeting()}${profile == null ? '' : ', ${profile.name}'}', style: t.headlineSmall),
                            const SizedBox(height: 2),
                            Text(
                              fmtDayHeader(DateTime.now()),
                              style: t.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      Bouncy(
                        onTap: () => showProfileSheet(context),
                        child: CircleAvatar(
                          radius: 22,
                          backgroundColor: cs.primaryContainer,
                          child: Text(profile?.emoji ?? '🙂', style: const TextStyle(fontSize: 20)),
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
              child: _HeroCard(
                taken: taken,
                total: total,
                dayLabel: isToday ? 'heute' : fmtDateShort(_day),
                next: next,
              ),
            ),
            SliverToBoxAdapter(
              child: _WeekStrip(selected: _day, onSelect: (d) => setState(() => _day = d)),
            ),
            if (state.missedOpen.isNotEmpty)
              SliverToBoxAdapter(
                child: _AlertCard(
                  color: context.mc.bad,
                  soft: context.mc.badSoft,
                  strong: context.mc.onBadSoft,
                  icon: Icons.notification_important_rounded,
                  title: '${state.missedOpen.length} vergessene Einnahme${state.missedOpen.length == 1 ? '' : 'n'}',
                  text: 'Antippen, um nachzutragen oder zu bestätigen',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MissedScreen())),
                ).animate().fadeIn().slideX(begin: -.05),
              ),
            for (final m in state.refillNeeded)
              SliverToBoxAdapter(
                child: _AlertCard(
                  color: context.mc.acc,
                  soft: context.mc.accSoft,
                  strong: context.mc.onAccSoft,
                  icon: Icons.inventory_2_rounded,
                  title: '${m.name} geht zur Neige',
                  text:
                      'Noch ${fmtNum(m.stock!)} ${m.unit}'
                      '${ScheduleEngine.stockDaysLeft(m, DateTime.now()) == null ? '' : ' · reicht ca. ${ScheduleEngine.stockDaysLeft(m, DateTime.now())} Tage'}',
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
                    icon: Icons.spa_outlined,
                    title: isToday ? 'Heute nichts geplant' : 'Nichts geplant',
                    text: 'An diesem Tag stehen keine Einnahmen an.',
                  ),
                ),
              for (final slot in DaySlot.values)
                if (groups[slot] != null) ...[
                  SliverToBoxAdapter(
                    child: SectionTitle(
                      slot.label,
                      trailing: Text(
                        '${groups[slot]!.where((e) => e.state == EntryState.taken).length}/${groups[slot]!.length}',
                        style: t.labelLarge?.copyWith(color: cs.onSurfaceVariant),
                      ),
                    ),
                  ),
                  SliverList.list(
                    children: [
                      for (final (i, e) in groups[slot]!.indexed)
                        _DoseTile(entry: e)
                            .animate()
                            .fadeIn(delay: (40 * i).ms, duration: 300.ms)
                            .slideY(begin: .15, curve: Curves.easeOutCubic),
                    ],
                  ),
                ],
              if (state.asNeededMeds.isNotEmpty) ...[
                const SliverToBoxAdapter(child: SectionTitle('Bei Bedarf')),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 140,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [for (final m in state.asNeededMeds) _AsNeededCard(medId: m.id)],
                    ),
                  ),
                ),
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

/// Tageskarte: Fortschrittsring und die nächste Einnahme mit direkter Aktion.
class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.taken, required this.total, required this.dayLabel, required this.next});
  final int taken;
  final int total;
  final String dayLabel;
  final DoseEntry? next;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final mc = context.mc;
    final n = next;
    final now = DateTime.now();
    return SurfaceCard(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        children: [
          ProgressRing(
            value: total == 0 ? 0 : taken / total,
            size: 96,
            stroke: 10,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$taken/$total',
                  style: displayFont(t.titleLarge).copyWith(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(dayLabel, style: t.labelSmall?.copyWith(color: cs.onSurfaceVariant)),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: n == null
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Alles erledigt', style: displayFont(t.titleLarge).copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text('Keine anstehenden Einnahmen', style: t.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ALS NÄCHSTES',
                        style: t.labelSmall?.copyWith(
                          color: cs.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                          letterSpacing: .8,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              n.med.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: displayFont(t.titleLarge).copyWith(fontSize: 20, fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 6),
                          PillIcon(color: n.med.color, form: n.med.form, size: 22),
                        ],
                      ),
                      Text(
                        n.occ.at.isAfter(now)
                            ? '${fmtTime(n.occ.at)} · in ${fmtDuration(n.occ.at.difference(now))}'
                            : 'Jetzt fällig',
                        style: t.bodyMedium?.copyWith(color: mc.onAccSoft, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: mc.acc,
                            foregroundColor: mc.onAcc,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          ),
                          icon: const Icon(Icons.check_rounded, size: 20),
                          label: const Text('Jetzt nehmen'),
                          onPressed: () {
                            // Fällige Einnahme direkt eintragen (wie Wischen), sonst Detail-Sheet mit „vorzeitig“.
                            if (n.state == EntryState.due) {
                              takeWithChecks(context, n.med, scheduledAt: n.occ.at, dose: n.occ.dose);
                            } else {
                              showDoseSheet(context, n);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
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
      padding: const EdgeInsets.fromLTRB(13, 14, 13, 0),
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
                  final dot = entries.isEmpty
                      ? Colors.transparent
                      : missed
                      ? mc.bad
                      : done
                      ? mc.ok
                      : mc.line;
                  return Bouncy(
                    onTap: () => onSelect(d),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      height: 74,
                      decoration: BoxDecoration(
                        color: sel ? cs.primary : mc.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: sel
                              ? cs.primary
                              : d == today
                              ? cs.primary.withValues(alpha: .5)
                              : mc.cardBorder,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            fmtWeekday(d),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: sel ? cs.onPrimary.withValues(alpha: .85) : cs.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${d.day}',
                            style: displayFont(
                              TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: sel ? cs.onPrimary : cs.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: sel && entries.isNotEmpty ? cs.onPrimary : dot,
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

class _AlertCard extends StatelessWidget {
  const _AlertCard({
    required this.color,
    required this.soft,
    required this.strong,
    required this.icon,
    required this.title,
    required this.text,
    this.onTap,
  });
  final Color color;
  final Color soft;
  final Color strong;
  final IconData icon;
  final String title;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Bouncy(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(22)),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: Icon(icon, color: context.mc.onStatus, size: 19),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: t.titleSmall?.copyWith(fontWeight: FontWeight.w800, color: strong),
                    ),
                    Text(text, style: t.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: strong),
            ],
          ),
        ),
      ),
    );
  }
}

/// Runde, getönte Fläche mit Pillengrafik in der Medikamentenfarbe.
class _PillBadge extends StatelessWidget {
  const _PillBadge({required this.med, this.size = 46, this.dim = false});
  final Medication med;
  final double size;
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedOpacity(
      opacity: dim ? .5 : 1,
      duration: const Duration(milliseconds: 300),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: med.color.withValues(alpha: dark ? .22 : .15),
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: PillIcon(color: med.color, form: med.form, size: size * .66),
      ),
    );
  }
}

class _DoseTile extends StatelessWidget {
  const _DoseTile({required this.entry});
  final DoseEntry entry;

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final m = e.med;
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final mc = context.mc;
    final state = context.read<AppState>();
    final done = e.state == EntryState.taken;
    final (Color bg, Color fg, IconData? icon, String label) = switch (e.state) {
      EntryState.taken => (mc.okSoft, mc.onOkSoft, Icons.check_rounded, 'Genommen ${fmtTime(e.log!.takenAt!)}'),
      EntryState.skipped => (mc.surface2, cs.onSurfaceVariant, Icons.remove_rounded, 'Ausgelassen'),
      EntryState.missed => (mc.badSoft, mc.onBadSoft, Icons.priority_high_rounded, 'Vergessen'),
      EntryState.due => (mc.accSoft, mc.onAccSoft, Icons.notifications_active_rounded, 'Jetzt fällig'),
      EntryState.upcoming => (cs.primaryContainer, cs.onPrimaryContainer, null, fmtTime(e.occ.at)),
    };

    final tile = Bouncy(
      onTap: () => showDoseSheet(context, e),
      child: SurfaceCard(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        radius: 22,
        border: e.state == EntryState.due ? Border.all(color: mc.acc, width: 1.5) : null,
        child: Row(
          children: [
            _PillBadge(med: m, dim: done),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    m.name,
                    style: t.titleMedium?.copyWith(
                      decoration: done ? TextDecoration.lineThrough : null,
                      decorationColor: cs.outline,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          [doseText(m, e.occ.dose), if (m.strength?.isNotEmpty ?? false) m.strength!].join(' · '),
                          style: t.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (m.label?.isNotEmpty ?? false) ...[const SizedBox(width: 6), Tag(m.label!, color: m.color)],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[Icon(icon, size: 14, color: fg), const SizedBox(width: 4)],
                  Text(
                    label,
                    style: t.labelSmall?.copyWith(color: fg, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    if (e.state == EntryState.taken) return tile;
    return Dismissible(
      key: ValueKey('${e.occ.key}-${e.state}'),
      background: _swipeBg(mc.ok, mc.onStatus, Icons.check_rounded, 'Genommen', Alignment.centerLeft),
      secondaryBackground: _swipeBg(
        mc.surface2,
        cs.onSurface,
        Icons.skip_next_rounded,
        'Auslassen',
        Alignment.centerRight,
      ),
      confirmDismiss: (dir) async {
        HapticFeedback.lightImpact();
        if (dir == DismissDirection.startToEnd) {
          await takeWithChecks(context, m, scheduledAt: e.occ.at, dose: e.occ.dose);
        } else {
          await state.skip(m, e.occ.at, e.occ.dose);
        }
        return false;
      },
      child: tile,
    );
  }

  Widget _swipeBg(Color c, Color fg, IconData icon, String text, Alignment align) => Container(
    margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
    padding: const EdgeInsets.symmetric(horizontal: 24),
    alignment: align,
    decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(22)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: fg),
        const SizedBox(width: 8),
        Text(
          text,
          style: TextStyle(color: fg, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}

class _AsNeededCard extends StatelessWidget {
  const _AsNeededCard({required this.medId});
  final String medId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final m = state.medById(medId)!;
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final count = state.asNeededLogsOn(DateTime.now()).where((l) => l.medicationId == m.id).length;
    return Bouncy(
      onTap: () => showAsNeededSheet(context, m),
      child: SurfaceCard(
        margin: const EdgeInsets.fromLTRB(4, 0, 4, 8),
        padding: const EdgeInsets.all(14),
        radius: 22,
        child: SizedBox(
          width: 124,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _PillBadge(med: m, size: 38),
                  const Spacer(),
                  Icon(Icons.add_circle_rounded, color: cs.primary),
                ],
              ),
              const Spacer(),
              Text(m.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.titleSmall),
              Text(
                count == 0 ? 'Heute noch nicht' : 'Heute ${count}x',
                style: t.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
