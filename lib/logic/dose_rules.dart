import '../models/models.dart';
import 'format.dart';

/// Prüft optionale Höchstdosen und Mindestabstände.
class DoseRules {
  const DoseRules._();

  /// Warnungen für eine neue Einnahme von [dose] um [at].
  /// [logs] = bisherige Einträge dieses Medikaments.
  static List<String> check(Medication med, List<DoseLog> logs, double dose, DateTime at) {
    final taken = logs.where((l) => l.status == LogStatus.taken && l.takenAt != null).toList();
    final warnings = <String>[];
    final u = med.unit;

    if (med.maxDailyDose != null) {
      final dayStart = DateTime(at.year, at.month, at.day);
      final dayEnd = DateTime(at.year, at.month, at.day + 1);
      final sum = taken
          .where((l) => !l.takenAt!.isBefore(dayStart) && l.takenAt!.isBefore(dayEnd))
          .fold<double>(0, (a, l) => a + l.dose);
      if (sum + dose > med.maxDailyDose! + 1e-9) {
        warnings.add(
          'Tageshöchstdosis überschritten: ${fmtNum(sum + dose)} von max. '
          '${fmtNum(med.maxDailyDose!)} $u heute.',
        );
      }
    }

    if (med.maxPeriodDose != null && med.maxPeriodDays != null) {
      final from = at.subtract(Duration(days: med.maxPeriodDays!));
      final sum = taken
          .where((l) => l.takenAt!.isAfter(from) && !l.takenAt!.isAfter(at))
          .fold<double>(0, (a, l) => a + l.dose);
      if (sum + dose > med.maxPeriodDose! + 1e-9) {
        warnings.add(
          'Höchstmenge überschritten: ${fmtNum(sum + dose)} von max. '
          '${fmtNum(med.maxPeriodDose!)} $u in ${med.maxPeriodDays} Tagen.',
        );
      }
    }

    if (med.minHoursBetween != null) {
      final before = taken.where((l) => !l.takenAt!.isAfter(at)).toList()
        ..sort((a, b) => b.takenAt!.compareTo(a.takenAt!));
      if (before.isNotEmpty) {
        final diff = at.difference(before.first.takenAt!);
        final min = Duration(minutes: (med.minHoursBetween! * 60).round());
        if (diff < min) {
          warnings.add(
            'Mindestabstand von ${fmtNum(med.minHoursBetween!)} h nicht eingehalten '
            '(letzte Einnahme vor ${fmtDuration(diff)}).',
          );
        }
      }
    }
    return warnings;
  }

  /// Frühester Zeitpunkt für die nächste Einnahme (Mindestabstand), sonst null.
  static DateTime? nextAllowed(Medication med, List<DoseLog> logs) {
    if (med.minHoursBetween == null) return null;
    final taken = logs.where((l) => l.status == LogStatus.taken && l.takenAt != null).toList()
      ..sort((a, b) => b.takenAt!.compareTo(a.takenAt!));
    if (taken.isEmpty) return null;
    return taken.first.takenAt!.add(Duration(minutes: (med.minHoursBetween! * 60).round()));
  }
}
