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
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-today',
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MedEditorScreen())),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Medikament'),
      ),
      body: RefreshIndicator(
        onRefresh: () => state.refresh(),
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: GradientHeader(
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 12, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${_greeting()}${profile == null ? '' : ', ${profile.name}'}',
                                    style: t.headlineSmall?.copyWith(color: Colors.white),
                                  ),
                                  Text(
                                    fmtDayHeader(DateTime.now()),
                                    style: t.bodyMedium?.copyWith(color: Colors.white70),
                                  ),
                                ],
                              ),
                            ),
                            Bouncy(
                              onTap: () => showProfileSheet(context),
                              child: CircleAvatar(
                                radius: 20,
                                backgroundColor: Colors.white.withValues(alpha: .22),
                                child: Text(profile?.emoji ?? '🙂', style: const TextStyle(fontSize: 20)),
                              ),
                            ),
                            IconButton(
                              color: Colors.white,
                              icon: const Icon(Icons.settings_rounded),
                              onPressed: () =>
                                  Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            ProgressRing(
                              value: total == 0 ? 0 : taken / total,
                              size: 104,
                              stroke: 11,
                              colors: const [Colors.white, Color(0xFFFFE5F7)],
                              track: Colors.white.withValues(alpha: .2),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text('$taken/$total', style: t.titleLarge?.copyWith(color: Colors.white)),
                                  Text(
                                    isToday ? 'heute' : fmtDateShort(_day),
                                    style: t.labelSmall?.copyWith(color: Colors.white70),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(child: _NextCard(next: next)),
                            const SizedBox(width: 8),
                          ],
                        ),
                      ],
                    ),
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
                  color: badColor,
                  icon: Icons.notification_important_rounded,
                  title: '${state.missedOpen.length} vergessene Einnahme${state.missedOpen.length == 1 ? '' : 'n'}',
                  text: 'Antippen, um nachzutragen oder zu bestätigen',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MissedScreen())),
                ).animate().fadeIn().slideX(begin: -.05),
              ),
            for (final m in state.refillNeeded)
              SliverToBoxAdapter(
                child: _AlertCard(
                  color: warnColor,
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
                  emoji: '💊',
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
                    emoji: '🌿',
                    title: isToday ? 'Heute nichts geplant' : 'Nichts geplant',
                    text: 'An diesem Tag stehen keine Einnahmen an.',
                  ),
                ),
              for (final slot in DaySlot.values)
                if (groups[slot] != null) ...[
                  SliverToBoxAdapter(
                    child: SectionTitle(
                      '${slot.emoji}  ${slot.label}',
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
                const SliverToBoxAdapter(child: SectionTitle('🩹  Bei Bedarf')),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 132,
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

class _NextCard extends StatelessWidget {
  const _NextCard({required this.next});
  final DoseEntry? next;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final n = next;
    final now = DateTime.now();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .16),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: .25)),
      ),
      child: n == null
          ? Text('Keine anstehenden Einnahmen 🎉', style: t.titleSmall?.copyWith(color: Colors.white))
          : Row(
              children: [
                PillIcon(color: n.med.color, form: n.med.form, size: 36),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Als Nächstes', style: t.labelSmall?.copyWith(color: Colors.white70)),
                      Text(
                        n.med.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        n.occ.at.isAfter(now)
                            ? '${fmtTime(n.occ.at)} · in ${fmtDuration(n.occ.at.difference(now))}'
                            : 'Jetzt fällig',
                        style: t.bodySmall?.copyWith(color: Colors.white),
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
    final today = ScheduleEngine.dateOnly(DateTime.now());
    final days = [for (var i = -5; i <= 1; i++) DateTime(today.year, today.month, today.day + i)];
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 0),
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
                      ? badColor
                      : done
                      ? okColor
                      : cs.outlineVariant;
                  return Bouncy(
                    onTap: () => onSelect(d),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOutCubic,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: sel ? cs.primary : Theme.of(context).cardTheme.color,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: sel
                            ? [
                                BoxShadow(
                                  color: cs.primary.withValues(alpha: .35),
                                  blurRadius: 14,
                                  offset: const Offset(0, 6),
                                ),
                              ]
                            : null,
                      ),
                      child: Column(
                        children: [
                          Text(
                            fmtWeekday(d),
                            style: TextStyle(
                              fontSize: 11,
                              color: sel ? cs.onPrimary.withValues(alpha: .8) : cs.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${d.day}',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: sel ? cs.onPrimary : cs.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: d == today && !sel ? cs.primary : (sel && entries.isNotEmpty ? Colors.white : dot),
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
  const _AlertCard({required this.color, required this.icon, required this.title, required this.text, this.onTap});
  final Color color;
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
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: color.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: .35)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: t.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                    Text(text, style: t.bodySmall),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: color),
            ],
          ),
        ),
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
    final state = context.read<AppState>();
    final done = e.state == EntryState.taken;
    final (Color sc, IconData si, String st) = switch (e.state) {
      EntryState.taken => (okColor, Icons.check_circle_rounded, 'Genommen ${fmtTime(e.log!.takenAt!)}'),
      EntryState.skipped => (cs.outline, Icons.remove_circle_rounded, 'Ausgelassen'),
      EntryState.missed => (badColor, Icons.error_rounded, 'Vergessen'),
      EntryState.due => (warnColor, Icons.notifications_active_rounded, 'Jetzt fällig'),
      EntryState.upcoming => (cs.primary, Icons.schedule_rounded, fmtTime(e.occ.at)),
    };

    final tile = Bouncy(
      onTap: () => showDoseSheet(context, e),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(22),
          border: e.state == EntryState.due ? Border.all(color: warnColor.withValues(alpha: .6), width: 1.5) : null,
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: .04), blurRadius: 12, offset: const Offset(0, 4)),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 6,
              height: 46,
              decoration: BoxDecoration(color: m.color, borderRadius: BorderRadius.circular(4)),
            ),
            const SizedBox(width: 12),
            AnimatedOpacity(
              opacity: done ? .45 : 1,
              duration: const Duration(milliseconds: 300),
              child: PillIcon(color: m.color, form: m.form, size: 42),
            ),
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
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Icon(si, color: sc, size: 22),
                const SizedBox(height: 2),
                Text(
                  st,
                  style: t.labelSmall?.copyWith(color: sc, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (e.state == EntryState.taken) return tile;
    return Dismissible(
      key: ValueKey('${e.occ.key}-${e.state}'),
      background: _swipeBg(okColor, Icons.check_rounded, 'Genommen', Alignment.centerLeft),
      secondaryBackground: _swipeBg(cs.outline, Icons.skip_next_rounded, 'Auslassen', Alignment.centerRight),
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

  Widget _swipeBg(Color c, IconData icon, String text, Alignment align) => Container(
    margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
    padding: const EdgeInsets.symmetric(horizontal: 24),
    alignment: align,
    decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(22)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Colors.white),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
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
    final count = state.asNeededLogsOn(DateTime.now()).where((l) => l.medicationId == m.id).length;
    return Bouncy(
      onTap: () => showAsNeededSheet(context, m),
      child: Container(
        width: 150,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [m.color.withValues(alpha: .22), m.color.withValues(alpha: .08)],
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: m.color.withValues(alpha: .35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                PillIcon(color: m.color, form: m.form, size: 34),
                const Spacer(),
                Icon(Icons.add_circle_rounded, color: m.color.darken(.05)),
              ],
            ),
            const Spacer(),
            Text(m.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.titleSmall),
            Text(count == 0 ? 'Heute noch nicht' : 'Heute ${count}x', style: t.bodySmall),
          ],
        ),
      ),
    );
  }
}
