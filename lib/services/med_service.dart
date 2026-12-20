import 'dart:math' as math;

import 'package:uuid/uuid.dart';

import '../data/db.dart';
import '../logic/dose_rules.dart';
import '../logic/format.dart';
import '../logic/schedule_engine.dart';
import '../models/models.dart';
import 'home_widget_service.dart';
import 'notifications.dart';
import 'settings.dart';

const _uuid = Uuid();
String newId() => _uuid.v4();

/// Geschäftslogik, die sowohl von der UI als auch vom Hintergrund-Handler
/// der Benachrichtigungen benutzt wird.
class MedService {
  MedService._(this.db, this.settings);
  final AppDatabase db;
  final Settings settings;

  static Future<MedService> create() async => MedService._(await AppDatabase.open(), await Settings.load());

  Notifications get _n => Notifications.instance;

  static const profileColors = [0xFF6750F5, 0xFF0EA5E9, 0xFF10B981, 0xFFF59E0B, 0xFFEC4899, 0xFFEF4444];

  Future<Profile> ensureProfile() async {
    final list = await db.profiles();
    if (list.isEmpty) {
      final p = Profile(id: newId(), name: 'Ich', colorValue: profileColors.first, emoji: '🙂');
      await db.upsertProfile(p);
      settings.activeProfileId = p.id;
      return p;
    }
    final active = list.where((p) => p.id == settings.activeProfileId);
    if (active.isEmpty) {
      settings.activeProfileId = list.first.id;
      return list.first;
    }
    return active.first;
  }

  /// Einnahme bestätigen. Gibt Warnungen (Höchstdosis, Mindestabstand) zurück.
  /// Bei [dryRun] wird nur geprüft und nichts gespeichert.
  Future<List<String>> takeDose(
    Medication med, {
    DateTime? scheduledAt,
    required DateTime takenAt,
    required double dose,
    String? note,
    bool dryRun = false,
    bool notifyWarnings = false,
  }) async {
    final logs = await db.logs(medicationId: med.id);
    final existing = scheduledAt == null ? null : await db.logFor(med.id, scheduledAt);
    final others = logs.where((l) => existing == null || l.id != existing.id).toList();
    final warnings = DoseRules.check(med, others, dose, takenAt);
    if (dryRun) return warnings;

    await db.upsertLog(
      DoseLog(
        id: existing?.id ?? newId(),
        medicationId: med.id,
        profileId: med.profileId,
        scheduledAt: scheduledAt,
        takenAt: takenAt,
        status: LogStatus.taken,
        dose: dose,
        note: note ?? existing?.note,
        acknowledged: true,
      ),
    );

    if (med.stock != null) {
      final wasTaken = existing?.status == LogStatus.taken;
      final delta = wasTaken ? dose - existing!.dose : dose;
      final updated = med.copyWith(stock: math.max(0, med.stock! - delta));
      await db.upsertMedication(updated);
      await _checkRefill(updated);
    }
    if (scheduledAt != null) await _n.clearDose(med.id, scheduledAt);
    if (notifyWarnings && warnings.isNotEmpty) {
      await _n.alert('warn${med.id}', '⚠️ ${med.name}', warnings.join('\n'));
    }
    await refreshWidget();
    return warnings;
  }

  Future<void> skipDose(Medication med, DateTime scheduledAt, double dose, {String? note}) =>
      _closeDose(med, scheduledAt, dose, LogStatus.skipped, note: note);

  /// Vom Nutzer selbst als „vergessen“ markiert: gilt als bestätigt und landet
  /// daher nicht in der Liste der offenen Vorfälle (zählt aber in der Statistik).
  Future<void> markMissed(Medication med, DateTime scheduledAt, double dose, {String? note}) =>
      _closeDose(med, scheduledAt, dose, LogStatus.missed, note: note);

  Future<void> _closeDose(Medication med, DateTime scheduledAt, double dose, LogStatus status, {String? note}) async {
    final existing = await db.logFor(med.id, scheduledAt);
    if (existing?.status == LogStatus.taken && med.stock != null) {
      await db.upsertMedication(med.copyWith(stock: med.stock! + existing!.dose));
    }
    await db.upsertLog(
      DoseLog(
        id: existing?.id ?? newId(),
        medicationId: med.id,
        profileId: med.profileId,
        scheduledAt: scheduledAt,
        status: status,
        dose: dose,
        note: note ?? existing?.note,
        acknowledged: true,
      ),
    );
    await _n.clearDose(med.id, scheduledAt);
    await refreshWidget();
  }

  /// Eintrag zurücknehmen (Vorrat wird ggf. zurückgebucht).
  Future<void> undoLog(DoseLog log) async {
    if (log.status == LogStatus.taken) {
      final med = await db.medication(log.medicationId);
      if (med?.stock != null) await db.upsertMedication(med!.copyWith(stock: med.stock! + log.dose));
    }
    await db.deleteLog(log.id);
    await refreshWidget();
  }

  Future<void> _checkRefill(Medication med) async {
    if (!med.needsRefill) return;
    final days = ScheduleEngine.stockDaysLeft(med, DateTime.now());
    await _n.alert(
      'refill${med.id}',
      '📦 ${med.name} bald leer',
      'Noch ${fmtNum(med.stock!)} ${med.unit} übrig${days == null ? '' : ' (reicht ca. $days Tage)'}. Zeit zum Nachfüllen!',
    );
  }

  /// Markiert nicht bestätigte, vergangene Einnahmen als „vergessen“.
  Future<int> sweepMissed() async {
    final now = DateTime.now();
    final to = now.subtract(Duration(minutes: settings.graceMinutes));
    final meds = (await db.medications()).where((m) => !m.archived && !m.isAsNeeded);
    var count = 0;
    for (final m in meds) {
      var from = m.trackFrom;
      final limit = now.subtract(const Duration(days: 60));
      if (from.isBefore(limit)) from = limit;
      final occ = ScheduleEngine.occurrences(m, from, to);
      if (occ.isEmpty) continue;
      final logged = (await db.logs(
        medicationId: m.id,
        from: from,
        to: to,
      )).where((l) => l.scheduledAt != null).map((l) => l.scheduledAt!.millisecondsSinceEpoch).toSet();
      for (final o in occ) {
        if (logged.contains(o.at.millisecondsSinceEpoch)) continue;
        await db.insertMissedIgnore(
          DoseLog(
            id: newId(),
            medicationId: m.id,
            profileId: m.profileId,
            scheduledAt: o.at,
            status: LogStatus.missed,
            dose: o.dose,
          ),
        );
        count++;
      }
    }
    return count;
  }

  Future<void> reschedule() async {
    final meds = await db.medications();
    final profiles = {for (final p in await db.profiles()) p.id: p};
    final now = DateTime.now();
    final logged = (await db.logs(from: now.subtract(const Duration(days: 1)), to: now.add(const Duration(days: 7))))
        .where((l) => l.scheduledAt != null)
        .map((l) => '${l.medicationId}@${l.scheduledAt!.millisecondsSinceEpoch}')
        .toSet();
    await _n.rescheduleAll(
      meds: meds,
      profiles: profiles,
      alreadyLogged: logged,
      graceMinutes: settings.graceMinutes,
      followUp: settings.followUp,
    );
  }

  Future<void> refill(Medication med, double amount) async {
    await db.upsertMedication(med.copyWith(stock: (med.stock ?? 0) + amount));
  }

  /// Verarbeitet Aktionen aus Benachrichtigungen. Payload: `typ|medId|millis`.
  Future<void> handleNotificationAction(String? actionId, String? payload) async {
    if (payload == null || actionId == null || actionId.isEmpty) return;
    final parts = payload.split('|');
    if (parts.length < 3 || parts[0] == 'alert') return;
    final med = await db.medication(parts[1]);
    if (med == null) return;
    final at = DateTime.fromMillisecondsSinceEpoch(int.parse(parts[2]));
    final dose = ScheduleEngine.doseOn(med.schedule, at) ?? med.schedule.dose;
    switch (actionId) {
      case 'take':
        await takeDose(med, scheduledAt: at, takenAt: DateTime.now(), dose: dose, notifyWarnings: true);
      case 'skip':
        await skipDose(med, at, dose);
      case 'missed':
        await markMissed(med, at, dose);
      case 'snooze':
        await _n.plugin.cancel(id: Notifications.reminderId(med.id, at));
        await _n.snooze(med, at, settings.snoozeMinutes, dose);
    }
  }

  Future<void> refreshWidget() async {
    try {
      await settings.reload();
      final profile = await ensureProfile();
      final meds = (await db.medications(profileId: profile.id)).where((m) => !m.archived).toList();
      final now = DateTime.now();
      final dayStart = ScheduleEngine.dateOnly(now);
      final dayEnd = DateTime(now.year, now.month, now.day + 1);
      final occ = ScheduleEngine.occurrencesFor(meds, dayStart, dayEnd);
      final logs = await db.logs(profileId: profile.id, from: dayStart, to: dayEnd);
      final byKey = {
        for (final l in logs.where((l) => l.scheduledAt != null))
          '${l.medicationId}@${l.scheduledAt!.millisecondsSinceEpoch}': l,
      };
      final done = occ.where((o) => byKey[o.key]?.status == LogStatus.taken).length;
      final open = occ.where((o) => !byKey.containsKey(o.key)).toList();
      Occurrence? next;
      if (open.isNotEmpty) {
        next = open.first;
      } else {
        final upcoming = ScheduleEngine.occurrencesFor(meds, dayEnd, dayEnd.add(const Duration(days: 7)));
        if (upcoming.isNotEmpty) next = upcoming.first;
      }
      await HomeWidgetService.update(
        title: next == null ? 'Alles erledigt 🎉' : '${next.med.name} · ${doseText(next.med, next.dose)}',
        subtitle: next == null
            ? 'Keine anstehenden Einnahmen'
            : (ScheduleEngine.dateOnly(next.at) == dayStart
                  ? 'Heute ${fmtTime(next.at)}'
                  : '${fmtWeekday(next.at)} ${fmtTime(next.at)}'),
        progress: occ.isEmpty ? 'Heute nichts geplant' : '$done von ${occ.length} heute genommen',
        color: next?.med.colorValue ?? 0xFF6750F5,
      );
    } catch (_) {
      // Widget ist optional – Fehler hier dürfen nichts blockieren.
    }
  }
}
