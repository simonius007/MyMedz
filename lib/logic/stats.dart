import '../models/models.dart';
import 'schedule_engine.dart';

class DayStat {
  DayStat(this.day);
  final DateTime day;
  int taken = 0;
  int missed = 0;
  int skipped = 0;
  int get total => taken + missed + skipped;
  double? get adherence => total == 0 ? null : taken / total;
}

class MedStat {
  MedStat(this.med);
  final Medication med;
  int taken = 0;
  int missed = 0;
  int skipped = 0;
  int asNeeded = 0;
  int get total => taken + missed + skipped;
  double? get adherence => total == 0 ? null : taken / total;
}

class StatsResult {
  StatsResult({
    required this.days,
    required this.perMed,
    required this.missedByHour,
    required this.streak,
    required this.bestStreak,
    required this.avgDelayMinutes,
  });

  final List<DayStat> days;
  final List<MedStat> perMed;
  final List<int> missedByHour; // 24 Einträge
  final int streak;
  final int bestStreak;
  final double? avgDelayMinutes;

  int get taken => days.fold(0, (a, d) => a + d.taken);
  int get missed => days.fold(0, (a, d) => a + d.missed);
  int get skipped => days.fold(0, (a, d) => a + d.skipped);
  double? get adherence {
    final t = taken + missed + skipped;
    return t == 0 ? null : taken / t;
  }
}

class Stats {
  const Stats._();

  /// Berechnet Statistiken über die letzten [dayCount] Tage bis [now].
  /// [allLogs] sollte alle Einträge enthalten (für die Serien-Berechnung).
  static StatsResult compute({
    required List<Medication> meds,
    required List<DoseLog> allLogs,
    required DateTime now,
    required int dayCount,
  }) {
    final today = ScheduleEngine.dateOnly(now);
    final from = DateTime(today.year, today.month, today.day - dayCount + 1);
    final medById = {for (final m in meds) m.id: m};

    final days = List.generate(dayCount, (i) => DayStat(DateTime(from.year, from.month, from.day + i)));
    final perMed = {for (final m in meds) m.id: MedStat(m)};
    final missedByHour = List.filled(24, 0);
    var delaySum = 0.0;
    var delayCount = 0;

    for (final l in allLogs) {
      final t = l.scheduledAt ?? l.takenAt;
      if (t == null || t.isBefore(from) || t.isAfter(now)) continue;
      final idx = ScheduleEngine.daysBetween(from, t);
      if (idx < 0 || idx >= dayCount) continue;
      final ms = perMed[l.medicationId];
      if (l.scheduledAt == null) {
        if (l.status == LogStatus.taken) ms?.asNeeded++;
        continue;
      }
      final d = days[idx];
      switch (l.status) {
        case LogStatus.taken:
          d.taken++;
          ms?.taken++;
          if (l.takenAt != null) {
            delaySum += l.takenAt!.difference(l.scheduledAt!).inMinutes.abs();
            delayCount++;
          }
        case LogStatus.missed:
          d.missed++;
          ms?.missed++;
          missedByHour[l.scheduledAt!.hour]++;
        case LogStatus.skipped:
          d.skipped++;
          ms?.skipped++;
      }
    }

    // Serien: Tage in Folge ohne vergessene Einnahme (Tage ohne Plan unterbrechen nicht).
    final missedDays = <DateTime>{};
    final activeDays = <DateTime>{};
    DateTime? firstDay;
    for (final l in allLogs) {
      if (l.scheduledAt == null || !medById.containsKey(l.medicationId)) continue;
      final d = ScheduleEngine.dateOnly(l.scheduledAt!);
      activeDays.add(d);
      if (l.status == LogStatus.missed) missedDays.add(d);
      if (firstDay == null || d.isBefore(firstDay)) firstDay = d;
    }
    var streak = 0;
    var best = 0;
    var run = 0;
    if (firstDay != null) {
      var d = firstDay;
      while (!d.isAfter(today)) {
        if (missedDays.contains(d)) {
          run = 0;
        } else if (activeDays.contains(d)) {
          run++;
        }
        if (run > best) best = run;
        d = DateTime(d.year, d.month, d.day + 1);
      }
      streak = run;
    }

    final list = perMed.values.where((m) => m.total > 0 || m.asNeeded > 0).toList()
      ..sort((a, b) => (a.adherence ?? 2).compareTo(b.adherence ?? 2));

    return StatsResult(
      days: days,
      perMed: list,
      missedByHour: missedByHour,
      streak: streak,
      bestStreak: best,
      avgDelayMinutes: delayCount == 0 ? null : delaySum / delayCount,
    );
  }
}
