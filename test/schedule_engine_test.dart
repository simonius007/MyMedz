import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mymedz/logic/dose_rules.dart';
import 'package:mymedz/logic/format.dart';
import 'package:mymedz/logic/schedule_engine.dart';
import 'package:mymedz/logic/stats.dart';
import 'package:mymedz/models/models.dart';
import 'package:mymedz/services/update_service.dart';

Medication med(Schedule s, {double? maxDaily, double? maxPeriod, int? periodDays, double? minHours}) => Medication(
  id: 'm1',
  profileId: 'p1',
  name: 'Test',
  colorValue: 0xFF00FF00,
  schedule: s,
  createdAt: DateTime(2026, 1, 1),
  trackFrom: DateTime(2026, 1, 1),
  maxDailyDose: maxDaily,
  maxPeriodDose: maxPeriod,
  maxPeriodDays: periodDays,
  minHoursBetween: minHours,
);

void main() {
  setUpAll(() => initializeDateFormatting('de'));

  test('täglich zweimal', () {
    final m = med(Schedule(repeat: RepeatType.daily, times: const [480, 1200], start: DateTime(2026, 3, 1)));
    final occ = ScheduleEngine.occurrences(m, DateTime(2026, 3, 1), DateTime(2026, 3, 4));
    expect(occ.length, 6);
    expect(occ.first.at, DateTime(2026, 3, 1, 8));
    expect(occ.last.at, DateTime(2026, 3, 3, 20));
  });

  test('vor Startdatum keine Einnahmen, Enddatum inklusive', () {
    final m = med(
      Schedule(repeat: RepeatType.daily, times: const [480], start: DateTime(2026, 3, 5), end: DateTime(2026, 3, 7)),
    );
    final occ = ScheduleEngine.occurrences(m, DateTime(2026, 3, 1), DateTime(2026, 3, 20));
    expect(occ.map((o) => o.at.day), [5, 6, 7]);
  });

  test('Wochentage', () {
    // 2. März 2026 ist ein Montag
    final m = med(
      Schedule(repeat: RepeatType.weekdays, weekdays: const [1, 3, 5], times: const [480], start: DateTime(2026, 3, 1)),
    );
    final occ = ScheduleEngine.occurrences(m, DateTime(2026, 3, 2), DateTime(2026, 3, 9));
    expect(occ.map((o) => o.at.weekday), [1, 3, 5]);
  });

  test('alle 3 Tage', () {
    final m = med(
      Schedule(repeat: RepeatType.everyNDays, interval: 3, times: const [600], start: DateTime(2026, 3, 1)),
    );
    final occ = ScheduleEngine.occurrences(m, DateTime(2026, 3, 1), DateTime(2026, 3, 11));
    expect(occ.map((o) => o.at.day), [1, 4, 7, 10]);
  });

  test('alle 2 Wochen über Sommerzeitumstellung', () {
    final m = med(
      Schedule(repeat: RepeatType.everyNWeeks, interval: 2, times: const [480], start: DateTime(2026, 3, 16)),
    );
    final occ = ScheduleEngine.occurrences(m, DateTime(2026, 3, 1), DateTime(2026, 5, 1));
    expect(occ.map((o) => '${o.at.month}/${o.at.day}'), ['3/16', '3/30', '4/13', '4/27']);
    expect(occ.every((o) => o.at.hour == 8), isTrue);
  });

  test('alle 2 Monate am 31. -> Monatsende', () {
    final m = med(
      Schedule(repeat: RepeatType.everyNMonths, interval: 2, times: const [480], start: DateTime(2026, 1, 31)),
    );
    final occ = ScheduleEngine.occurrences(m, DateTime(2026, 1, 1), DateTime(2026, 8, 1));
    expect(occ.map((o) => '${o.at.month}/${o.at.day}'), ['1/31', '3/31', '5/31', '7/31']);
    final m2 = med(
      Schedule(repeat: RepeatType.everyNMonths, interval: 1, times: const [480], start: DateTime(2026, 1, 31)),
    );
    final occ2 = ScheduleEngine.occurrences(m2, DateTime(2026, 2, 1), DateTime(2026, 3, 1));
    expect(occ2.single.at, DateTime(2026, 2, 28, 8));
  });

  test('alle 8 Stunden', () {
    final m = med(
      Schedule(repeat: RepeatType.everyNHours, interval: 8, times: const [360], start: DateTime(2026, 3, 1)),
    );
    final occ = ScheduleEngine.occurrences(m, DateTime(2026, 3, 2, 7), DateTime(2026, 3, 3));
    expect(occ.map((o) => o.at.hour), [14, 22]);
  });

  test('Ausschleichen', () {
    final m = med(
      Schedule(
        repeat: RepeatType.daily,
        times: const [480],
        start: DateTime(2026, 3, 1),
        taper: const [TaperStep(days: 2, dose: 3), TaperStep(days: 2, dose: 2), TaperStep(days: 1, dose: 1)],
      ),
    );
    final occ = ScheduleEngine.occurrences(m, DateTime(2026, 2, 1), DateTime(2026, 4, 1));
    expect(occ.map((o) => o.dose), [3, 3, 2, 2, 1]);
    expect(ScheduleEngine.effectiveEnd(m.schedule), DateTime(2026, 3, 5));
  });

  test('Bei Bedarf hat keine geplanten Einnahmen', () {
    final m = med(Schedule(repeat: RepeatType.asNeeded, start: DateTime(2026, 3, 1)));
    expect(ScheduleEngine.occurrences(m, DateTime(2026, 3, 1), DateTime(2026, 4, 1)), isEmpty);
  });

  test('Höchstdosis-Warnungen', () {
    final m = med(
      Schedule(repeat: RepeatType.asNeeded, start: DateTime(2026, 3, 1)),
      maxDaily: 3,
      maxPeriod: 10,
      periodDays: 30,
      minHours: 6,
    );
    final logs = List.generate(
      9,
      (i) => DoseLog(
        id: '$i',
        medicationId: 'm1',
        profileId: 'p1',
        takenAt: DateTime(2026, 3, 1 + i * 2, 8),
        status: LogStatus.taken,
        dose: 1,
      ),
    );
    // 10. Einnahme ok, aber 2 Std. nach der letzten -> Mindestabstand
    var w = DoseRules.check(m, logs, 1, DateTime(2026, 3, 17, 10));
    expect(w.length, 1);
    expect(w.first, contains('Mindestabstand'));
    // 11. Einnahme in 30 Tagen -> Höchstmenge
    w = DoseRules.check(m, logs, 2, DateTime(2026, 3, 20, 10));
    expect(w.any((e) => e.contains('Höchstmenge')), isTrue);
  });

  test('Statistik und Serien', () {
    final m = med(Schedule(repeat: RepeatType.daily, times: const [480], start: DateTime(2026, 3, 1)));
    final logs = [
      for (var d = 1; d <= 10; d++)
        DoseLog(
          id: '$d',
          medicationId: 'm1',
          profileId: 'p1',
          scheduledAt: DateTime(2026, 3, d, 8),
          takenAt: d == 4 ? null : DateTime(2026, 3, d, 8, 10),
          status: d == 4 ? LogStatus.missed : LogStatus.taken,
          dose: 1,
        ),
    ];
    final s = Stats.compute(meds: [m], allLogs: logs, now: DateTime(2026, 3, 10, 20), dayCount: 10);
    expect(s.taken, 9);
    expect(s.missed, 1);
    expect(s.streak, 6);
    expect(s.bestStreak, 6);
    expect(s.missedByHour[8], 1);
    expect(s.avgDelayMinutes, 10);
  });

  test('Update-Versionsvergleich', () {
    expect(UpdateService.isNewer('v0.2.2', 'v0.2.1'), isTrue);
    expect(UpdateService.isNewer('v0.10.0', 'v0.9.9'), isTrue);
    expect(UpdateService.isNewer('0.3', 'v0.2.1'), isTrue);
    expect(UpdateService.isNewer('v0.2.1', 'v0.2.1'), isFalse);
    expect(UpdateService.isNewer('v0.2.0', 'v0.2.1'), isFalse);
    expect(UpdateService.isNewer('latest', 'v0.2.1'), isFalse);
  });

  test('Release-Notizen ohne Markdown', () {
    final t = UpdateService.plainNotes(
      '## Neu in v0.4.1\n\n**Haptik**\n- **Stärker** rütteln\n- `Code` und [Link](https://x)',
    );
    expect(t, 'Neu in v0.4.1\n\nHaptik\n• Stärker rütteln\n• Code und Link');
  });

  test('Nachgenommen zeigt den Tag', () {
    final plan = DateTime(2026, 12, 19, 8);
    expect(fmtTakenShort(DateTime(2026, 12, 19, 9, 5), plan), '09:05');
    expect(fmtTakenShort(DateTime(2026, 12, 21, 7, 30), plan), 'Mo 21.12. 07:30');
    expect(fmtTakenLong(DateTime(2026, 12, 21, 7, 30), plan), 'am Montag, 21.12. um 07:30');
  });
}
