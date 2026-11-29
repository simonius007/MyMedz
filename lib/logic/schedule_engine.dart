import 'dart:math' as math;

import '../models/models.dart';

/// Reine Datumslogik für Einnahmepläne (ohne Flutter-/DB-Abhängigkeiten, gut testbar).
class ScheduleEngine {
  const ScheduleEngine._();

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Kalendertage zwischen zwei Daten, unabhängig von Sommerzeit.
  static int daysBetween(DateTime a, DateTime b) {
    final ua = DateTime.utc(a.year, a.month, a.day);
    final ub = DateTime.utc(b.year, b.month, b.day);
    return ub.difference(ua).inDays;
  }

  static int daysInMonth(int year, int month) => DateTime.utc(year, month + 1, 0).day;

  /// Letzter Tag des Plans (inklusive) unter Berücksichtigung des Ausschleichens.
  static DateTime? effectiveEnd(Schedule s) {
    DateTime? end = s.end == null ? null : dateOnly(s.end!);
    if (s.hasTaper) {
      final total = s.taper.fold<int>(0, (a, t) => a + t.days);
      final te = DateTime(s.start.year, s.start.month, s.start.day + math.max(0, total - 1));
      end = end == null || te.isBefore(end) ? te : end;
    }
    return end;
  }

  /// Dosis an einem bestimmten Tag (null = an diesem Tag keine Einnahme laut Ausschleichplan).
  static double? doseOn(Schedule s, DateTime day) {
    if (!s.hasTaper) return s.dose;
    final offset = daysBetween(s.start, day);
    if (offset < 0) return null;
    var acc = 0;
    for (final step in s.taper) {
      acc += step.days;
      if (offset < acc) return step.dose;
    }
    return null;
  }

  /// Ob ein Kalendertag laut Plan ein Einnahmetag ist (ohne Start/Ende-Prüfung).
  static bool dayMatches(Schedule s, DateTime day) {
    final n = math.max(1, s.interval);
    switch (s.repeat) {
      case RepeatType.daily:
        return true;
      case RepeatType.weekdays:
        return s.weekdays.contains(day.weekday);
      case RepeatType.everyNDays:
        final d = daysBetween(s.start, day);
        return d >= 0 && d % n == 0;
      case RepeatType.everyNWeeks:
        final d = daysBetween(s.start, day);
        return d >= 0 && d % (7 * n) == 0;
      case RepeatType.everyNMonths:
        final months = (day.year - s.start.year) * 12 + day.month - s.start.month;
        if (months < 0 || months % n != 0) return false;
        final targetDay = math.min(s.start.day, daysInMonth(day.year, day.month));
        return day.day == targetDay;
      case RepeatType.everyNHours:
      case RepeatType.asNeeded:
        return false;
    }
  }

  /// Alle geplanten Einnahmen von [med] im Intervall [from, to).
  static List<Occurrence> occurrences(Medication med, DateTime from, DateTime to) {
    final s = med.schedule;
    if (med.archived || s.repeat == RepeatType.asNeeded || !from.isBefore(to)) return const [];
    final start = dateOnly(s.start);
    final end = effectiveEnd(s);
    final result = <Occurrence>[];

    if (s.repeat == RepeatType.everyNHours) {
      final first = s.times.isEmpty ? 480 : s.times.first;
      final anchor = DateTime(start.year, start.month, start.day, first ~/ 60, first % 60);
      final step = Duration(hours: math.max(1, s.interval));
      final endLimit = end == null ? to : _minDate(to, DateTime(end.year, end.month, end.day + 1));
      var k = 0;
      if (from.isAfter(anchor)) {
        k = (from.difference(anchor).inMinutes / step.inMinutes).ceil();
      }
      var at = anchor.add(step * k);
      var guard = 0;
      while (at.isBefore(endLimit) && guard++ < 5000) {
        if (!at.isBefore(from)) {
          final dose = doseOn(s, at);
          if (dose != null) result.add(Occurrence(med, at, dose));
        }
        at = at.add(step);
      }
      return result;
    }

    var day = dateOnly(from).isBefore(start) ? start : dateOnly(from);
    final lastDay = dateOnly(to);
    final times = [...s.times]..sort();
    var guard = 0;
    while (!day.isAfter(lastDay) && guard++ < 3700) {
      if (end != null && day.isAfter(end)) break;
      if (dayMatches(s, day)) {
        final dose = doseOn(s, day);
        if (dose != null) {
          for (final t in times) {
            final at = DateTime(day.year, day.month, day.day, t ~/ 60, t % 60);
            if (!at.isBefore(from) && at.isBefore(to)) result.add(Occurrence(med, at, dose));
          }
        }
      }
      day = DateTime(day.year, day.month, day.day + 1);
    }
    return result;
  }

  /// Alle Einnahmen mehrerer Medikamente, zeitlich sortiert.
  static List<Occurrence> occurrencesFor(Iterable<Medication> meds, DateTime from, DateTime to) {
    final all = <Occurrence>[];
    for (final m in meds) {
      all.addAll(occurrences(m, from, to));
    }
    all.sort((a, b) => a.at.compareTo(b.at));
    return all;
  }

  /// Durchschnittliche geplante Tagesdosis der nächsten [days] Tage (für Vorratsprognose).
  static double averageDailyDose(Medication med, DateTime now, {int days = 28}) {
    final occ = occurrences(med, now, now.add(Duration(days: days)));
    if (occ.isEmpty) return 0;
    return occ.fold<double>(0, (a, o) => a + o.dose) / days;
  }

  /// Geschätzte Reichweite des Vorrats in Tagen.
  static int? stockDaysLeft(Medication med, DateTime now) {
    if (med.stock == null) return null;
    final avg = averageDailyDose(med, now);
    if (avg <= 0) return null;
    return (med.stock! / avg).floor();
  }

  static DateTime _minDate(DateTime a, DateTime b) => a.isBefore(b) ? a : b;
}
