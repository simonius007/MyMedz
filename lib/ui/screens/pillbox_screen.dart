import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../logic/format.dart';
import '../../logic/schedule_engine.dart';
import '../../services/app_state.dart';
import '../sheets/dose_sheet.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/pill.dart';

/// Digitale Wochen-Pillenbox in 3D: 7 Tage × 4 Tageszeiten, Deckel in Tagesfarben,
/// Pillen im Farbcode der Medikamente. Wischen dreht die Box, Tippen öffnet ein Fach.
class PillboxScreen extends StatefulWidget {
  const PillboxScreen({super.key});

  @override
  State<PillboxScreen> createState() => _PillboxScreenState();
}

class _PillboxScreenState extends State<PillboxScreen> with SingleTickerProviderStateMixin {
  int _weekOffset = 0;
  final Set<String> _open = {};
  late final AnimationController _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))
    ..forward();

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  DateTime get _monday {
    final now = DateTime.now();
    final d = ScheduleEngine.dateOnly(now);
    return DateTime(d.year, d.month, d.day - (d.weekday - 1) + 7 * _weekOffset);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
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
      appBar: AppBar(title: const Text('Pillenbox')),
      body: LayoutBuilder(
        builder: (context, viewport) => ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            Center(
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: context.mc.surface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: context.mc.line),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Vorige Woche',
                      onPressed: () => setState(() => _weekOffset--),
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Text(
                      _weekOffset == 0 ? 'Diese Woche' : '${fmtDateShort(days.first)} – ${fmtDateShort(days.last)}',
                      style: t.titleSmall,
                    ),
                    IconButton(
                      tooltip: 'Nächste Woche',
                      onPressed: () => setState(() => _weekOffset++),
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
              ),
            ),
            // Box frontal und fest (keine Drehung), mittig im sichtbaren Bereich.
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: (viewport.maxHeight - 48 - 36).clamp(0, double.infinity)),
              child: Center(
                child: AnimatedBuilder(
                  animation: _intro,
                  builder: (context, child) {
                    final v = Curves.easeOutCubic.transform(_intro.value);
                    return Opacity(
                      opacity: v,
                      child: Transform.scale(scale: 0.94 + 0.06 * v, child: child),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                    child: _box(context, days, grid, today),
                  ),
                ),
              ),
            ),
            Center(
              child: Text('Fach antippen zum Öffnen', style: t.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
            ),
            SectionTitle(
              'Farbcode',
              trailing: Text(
                '${medsInWeek.length} ${medsInWeek.length == 1 ? 'Medikament' : 'Medikamente'}',
                style: t.labelMedium,
              ),
            ),
            if (medsInWeek.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Text('In dieser Woche ist nichts geplant.'),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final m in medsInWeek)
                    Container(
                      padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
                      decoration: BoxDecoration(
                        color: context.mc.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: context.mc.line),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          PillIcon(color: m.color, form: m.form, size: 26),
                          const SizedBox(width: 6),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(m.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                              if (m.label?.isNotEmpty ?? false) Text(m.label!, style: const TextStyle(fontSize: 11)),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SectionTitle('Legende'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  _Legend(color: context.mc.ok, text: 'Alles genommen'),
                  _Legend(color: context.mc.bad, text: 'Etwas vergessen'),
                  _Legend(color: context.mc.acc, text: 'Jetzt fällig'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<List<DoseEntry>> _group(List<DoseEntry> entries) {
    final slots = List.generate(4, (_) => <DoseEntry>[]);
    for (final e in entries) {
      slots[DaySlot.of(e.occ.at).index].add(e);
    }
    return slots;
  }

  Widget _box(BuildContext context, List<DateTime> days, List<List<List<DoseEntry>>> grid, DateTime today) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final mc = context.mc;
    final body = mc.surface;
    final side = dark ? const Color(0xFF0F1A19) : const Color(0xFFE3E1D8);
    const depth = 26.0;

    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        const labelW = 34.0;
        final cellW = (w - labelW - 16 - 3) / 4;
        final cellH = cellW * 0.78;
        // Innenabstand 2×8 + Rahmen 2×1,5 + Kopfzeile 26 + 7 Reihen
        final h = 16 + 3 + 26 + 7 * (cellH + 6) + 2;
        return SizedBox(
          width: w,
          height: h + depth,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Vorderseite (Dicke der Box)
              Positioned(
                left: 0,
                top: h - 1,
                width: w,
                height: depth,
                child: Transform(
                  alignment: Alignment.topCenter,
                  transform: Matrix4.rotationX(-math.pi / 2),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [side, side.darken(.08)],
                      ),
                      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
                    ),
                  ),
                ),
              ),
              // Rechte Seite
              Positioned(
                left: w - 1,
                top: 0,
                width: depth,
                height: h,
                child: Transform(
                  alignment: Alignment.centerLeft,
                  transform: Matrix4.rotationY(math.pi / 2),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [side.darken(.04), side.darken(.12)]),
                      borderRadius: const BorderRadius.horizontal(right: Radius.circular(12)),
                    ),
                  ),
                ),
              ),
              // Linke Seite
              Positioned(
                left: -depth + 1,
                top: 0,
                width: depth,
                height: h,
                child: Transform(
                  alignment: Alignment.centerRight,
                  transform: Matrix4.rotationY(-math.pi / 2),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [side.darken(.12), side.darken(.04)]),
                      borderRadius: const BorderRadius.horizontal(left: Radius.circular(12)),
                    ),
                  ),
                ),
              ),
              // Oberseite mit Fächern
              Positioned(
                left: 0,
                top: 0,
                width: w,
                height: h,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: body,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: dark
                        ? null
                        : [
                            BoxShadow(
                              color: const Color(0xFF15201F).withValues(alpha: .10),
                              blurRadius: 32,
                              offset: const Offset(0, 18),
                            ),
                          ],
                    border: Border.all(color: dark ? mc.line : Colors.white, width: 1.5),
                  ),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 26,
                        child: Row(
                          children: [
                            const SizedBox(width: labelW),
                            for (final s in DaySlot.values)
                              SizedBox(
                                width: cellW,
                                child: Center(
                                  child: Text(
                                    s.label,
                                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: mc.muted),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      for (var d = 0; d < 7; d++)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Row(
                            children: [
                              SizedBox(
                                width: labelW,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      weekdayShort[d],
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                        color: days[d] == today
                                            ? Theme.of(context).colorScheme.primary
                                            : dark
                                            ? dayLidColors[d]
                                            : dayLidColors[d].darken(.22),
                                      ),
                                    ),
                                    Text('${days[d].day}.', style: TextStyle(fontSize: 10, color: mc.muted)),
                                  ],
                                ),
                              ),
                              for (var s = 0; s < 4; s++)
                                SizedBox(
                                  width: cellW,
                                  height: cellH,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 3),
                                    child: _Compartment(
                                      key: ValueKey('${days[d]}-$s'),
                                      entries: grid[d][s],
                                      lidColor: dayLidColors[d],
                                      open: _open.contains('${days[d]}-$s'),
                                      isToday: days[d] == today,
                                      delay: (d * 4 + s) * 25,
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        final key = '${days[d]}-$s';
                                        setState(() => _open.contains(key) ? _open.remove(key) : _open.add(key));
                                        if (grid[d][s].isNotEmpty && !_open.contains(key)) return;
                                        if (grid[d][s].isNotEmpty) {
                                          Future.delayed(const Duration(milliseconds: 350), () {
                                            if (context.mounted) {
                                              _showCompartment(context, days[d], DaySlot.values[s], grid[d][s]);
                                            }
                                          });
                                        }
                                      },
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showCompartment(BuildContext context, DateTime day, DaySlot slot, List<DoseEntry> entries) async {
    await showModalBottomSheet(
      context: context,
      builder: (_) => Consumer<AppState>(
        builder: (context, state, _) {
          final fresh = state.entriesFor(day).where((e) => DaySlot.of(e.occ.at) == slot).toList();
          final open = fresh.where((e) => e.state != EntryState.taken && e.state != EntryState.skipped).toList();
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${fmtWeekdayLong(day)} · ${slot.label}', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  for (final e in fresh)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: PillIcon(color: e.med.color, form: e.med.form, size: 36),
                      title: Text(e.med.name),
                      subtitle: Text('${doseText(e.med, e.occ.dose)} · ${fmtTime(e.occ.at)}'),
                      trailing: switch (e.state) {
                        EntryState.taken => Icon(Icons.check_circle_rounded, color: context.mc.ok),
                        EntryState.skipped => const Icon(Icons.remove_circle_rounded),
                        EntryState.missed => Icon(Icons.error_rounded, color: context.mc.bad),
                        _ => const Icon(Icons.radio_button_unchecked_rounded),
                      },
                      onTap: () => showDoseSheet(context, e),
                    ),
                  if (open.isNotEmpty && !day.isAfter(DateTime.now())) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: context.mc.ok,
                          foregroundColor: context.mc.onStatus,
                        ),
                        icon: const Icon(Icons.done_all_rounded),
                        label: Text(open.length == 1 ? 'Genommen' : 'Alle ${open.length} genommen'),
                        onPressed: () async {
                          for (final e in open) {
                            if (!await takeWithChecks(context, e.med, scheduledAt: e.occ.at, dose: e.occ.dose)) break;
                            if (!context.mounted) return;
                          }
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

class _Compartment extends StatelessWidget {
  const _Compartment({
    super.key,
    required this.entries,
    required this.lidColor,
    required this.open,
    required this.isToday,
    required this.delay,
    required this.onTap,
  });

  final List<DoseEntry> entries;
  final Color lidColor;
  final bool open;
  final bool isToday;
  final int delay;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final remaining = entries.where((e) => e.state != EntryState.taken && e.state != EntryState.skipped).toList();
    final allDone = entries.isNotEmpty && remaining.isEmpty;
    final missed = entries.any((e) => e.state == EntryState.missed);
    final due = entries.any((e) => e.state == EntryState.due);
    final status = missed
        ? context.mc.bad
        : due
        ? context.mc.acc
        : allDone
        ? context.mc.ok
        : null;

    final well = Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? [const Color(0xFF0A1211), const Color(0xFF13201F)]
              : [const Color(0xFFE6E4DC), const Color(0xFFF3F2EC)],
        ),
        border: Border.all(color: status ?? Colors.transparent, width: status == null ? 0 : 2),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final size = math.min(c.maxWidth, c.maxHeight) * 0.42;
          final shown = remaining.take(4).toList();
          return Stack(
            alignment: Alignment.center,
            children: [
              if (allDone) Icon(Icons.check_rounded, color: context.mc.ok.withValues(alpha: .8), size: size),
              for (var i = 0; i < shown.length; i++)
                Positioned(
                  left: c.maxWidth / 2 - size / 2 + (i - (shown.length - 1) / 2) * size * 0.55,
                  top: c.maxHeight / 2 - size / 2 + (i.isEven ? -2 : 3),
                  child: Transform.rotate(
                    angle: (i * 1.3) % 1 - .5,
                    child: PillIcon(color: shown[i].med.color, form: shown[i].med.form, size: size),
                  ),
                ),
              if (remaining.length > 4)
                Positioned(
                  right: 3,
                  bottom: 2,
                  child: Text(
                    '+${remaining.length - 4}',
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
                  ),
                ),
            ],
          );
        },
      ),
    );

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: well),
          // Deckel: klappt um die obere Kante nach oben auf
          Positioned.fill(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: open || allDone ? 1 : 0),
              duration: const Duration(milliseconds: 550),
              curve: Curves.easeOutBack,
              builder: (context, v, _) => Transform(
                alignment: Alignment.topCenter,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.002)
                  ..rotateX(-v * 1.25),
                child: Opacity(
                  opacity: (1 - v * .35).clamp(0, 1),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: dark
                            ? [lidColor.withValues(alpha: .58), lidColor.withValues(alpha: .40)]
                            : [lidColor.withValues(alpha: .78), lidColor.withValues(alpha: .55)],
                      ),
                      border: Border.all(color: Colors.white.withValues(alpha: dark ? .22 : .55), width: 1),
                      boxShadow: isToday && v < .5
                          ? [BoxShadow(color: lidColor.withValues(alpha: .6), blurRadius: 10)]
                          : null,
                    ),
                    child: Stack(
                      children: [
                        // Glanz auf dem Kunststoff
                        Positioned(
                          left: 4,
                          top: 3,
                          right: 14,
                          height: 6,
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .45),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                        if (entries.isNotEmpty)
                          Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (final e in remaining.take(3))
                                  Container(
                                    margin: const EdgeInsets.symmetric(horizontal: 1.5),
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: e.med.color,
                                      border: Border.all(color: Colors.white, width: 1.2),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        if (status != null)
                          Positioned(
                            right: 3,
                            top: 3,
                            child: Container(
                              width: 9,
                              height: 9,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: status,
                                border: Border.all(color: Colors.white, width: 1.2),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: delay.ms, duration: 300.ms).scaleXY(begin: .8, curve: Curves.easeOutBack);
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.text});
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      ),
      const SizedBox(width: 6),
      Text(text, style: TextStyle(fontSize: 12.5, color: context.mc.muted)),
    ],
  );
}
