import 'dart:async';

import 'package:flutter/material.dart';

import '../logic/schedule_engine.dart';
import '../models/models.dart';
import 'med_service.dart';
import 'notifications.dart';
import 'settings.dart';

enum EntryState { taken, skipped, missed, due, upcoming }

/// Eine Einnahme in der Tagesansicht: geplant + evtl. vorhandener Eintrag.
class DoseEntry {
  DoseEntry(this.occ, this.log, this.state);
  final Occurrence occ;
  final DoseLog? log;
  final EntryState state;
  Medication get med => occ.med;
}

class AppState extends ChangeNotifier with WidgetsBindingObserver {
  AppState(this.service);
  final MedService service;
  Settings get settings => service.settings;

  List<Profile> profiles = [];
  Profile? profile;
  List<Medication> allMeds = [];
  List<DoseLog> logs = [];
  bool loading = true;

  /// App-Sperre
  bool locked = false;
  DateTime? _pausedAt;

  /// Von Benachrichtigungen angestoßene Navigation (Tab-Index).
  final ValueNotifier<int?> navRequest = ValueNotifier(null);

  /// Startet die geführte Tour (z. B. aus den Einstellungen).
  final ValueNotifier<bool> tourRequest = ValueNotifier(false);

  Timer? _ticker;

  List<Medication> get meds => allMeds.where((m) => !m.archived).toList();
  List<Medication> get archivedMeds => allMeds.where((m) => m.archived).toList();
  List<Medication> get asNeededMeds => meds.where((m) => m.isAsNeeded).toList();
  Medication? medById(String id) => allMeds.where((m) => m.id == id).firstOrNull;

  List<DoseLog> get missedOpen => logs.where((l) => l.status == LogStatus.missed && !l.acknowledged).toList();
  List<DoseLog> get missedAll => logs.where((l) => l.status == LogStatus.missed).toList();
  List<Medication> get refillNeeded => meds.where((m) => m.needsRefill).toList();

  Future<void> init() async {
    WidgetsBinding.instance.addObserver(this);
    locked = settings.lockEnabled;
    Notifications.instance.onForegroundResponse = (action, payload) async {
      if (action != null && action.isNotEmpty) {
        await service.handleNotificationAction(action, payload);
        await refresh(reschedule: false);
      } else {
        navRequest.value = 0;
      }
    };
    await refresh();
    _ticker = Timer.periodic(const Duration(minutes: 1), (_) => notifyListeners());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final s = state;
    if (s == AppLifecycleState.paused) {
      _pausedAt = DateTime.now();
    } else if (s == AppLifecycleState.resumed) {
      if (settings.lockEnabled &&
          _pausedAt != null &&
          DateTime.now().difference(_pausedAt!) > const Duration(seconds: 30)) {
        locked = true;
      }
      _pausedAt = null;
      refresh(reschedule: false);
    }
  }

  void unlock() {
    locked = false;
    notifyListeners();
  }

  Future<void> refresh({bool reschedule = true}) async {
    await settings.reload();
    profile = await service.ensureProfile();
    await service.sweepMissed();
    profiles = await service.db.profiles();
    allMeds = await service.db.medications(profileId: profile!.id);
    logs = await service.db.logs(profileId: profile!.id);
    loading = false;
    notifyListeners();
    if (reschedule) unawaited(service.reschedule());
    unawaited(service.refreshWidget());
  }

  // ---------- Tagesansicht ----------
  List<DoseEntry> entriesFor(DateTime day) {
    final start = ScheduleEngine.dateOnly(day);
    final end = DateTime(start.year, start.month, start.day + 1);
    final occ = ScheduleEngine.occurrencesFor(meds, start, end);
    final byKey = <String, DoseLog>{
      for (final l in logs)
        if (l.scheduledAt != null) '${l.medicationId}@${l.scheduledAt!.millisecondsSinceEpoch}': l,
    };
    // Auch Einträge von inzwischen geänderten Plänen anzeigen.
    final extra = logs.where(
      (l) =>
          l.scheduledAt != null &&
          !l.scheduledAt!.isBefore(start) &&
          l.scheduledAt!.isBefore(end) &&
          !occ.any((o) => o.key == '${l.medicationId}@${l.scheduledAt!.millisecondsSinceEpoch}'),
    );
    final now = DateTime.now();
    final grace = Duration(minutes: settings.graceMinutes);
    final result = <DoseEntry>[];
    for (final o in occ) {
      final l = byKey[o.key];
      // Einnahmen vor Beginn der Erfassung (z. B. heute früh, Medikament erst abends angelegt) ausblenden.
      if (l == null && o.at.isBefore(o.med.trackFrom) && o.at.add(grace).isBefore(now)) continue;
      result.add(DoseEntry(o, l, _stateOf(l, o.at, now, grace)));
    }
    for (final l in extra) {
      final m = medById(l.medicationId);
      if (m == null) continue;
      result.add(DoseEntry(Occurrence(m, l.scheduledAt!, l.dose), l, _stateOf(l, l.scheduledAt!, now, grace)));
    }
    result.sort((a, b) => a.occ.at.compareTo(b.occ.at));
    return result;
  }

  EntryState _stateOf(DoseLog? l, DateTime at, DateTime now, Duration grace) {
    if (l != null) {
      return switch (l.status) {
        LogStatus.taken => EntryState.taken,
        LogStatus.skipped => EntryState.skipped,
        LogStatus.missed => EntryState.missed,
      };
    }
    if (at.add(grace).isBefore(now)) return EntryState.missed;
    if (!at.isAfter(now.add(const Duration(minutes: 30)))) return EntryState.due;
    return EntryState.upcoming;
  }

  List<DoseLog> asNeededLogsOn(DateTime day) {
    final start = ScheduleEngine.dateOnly(day);
    final end = DateTime(start.year, start.month, start.day + 1);
    return logs
        .where(
          (l) => l.scheduledAt == null && l.takenAt != null && !l.takenAt!.isBefore(start) && l.takenAt!.isBefore(end),
        )
        .toList();
  }

  List<DoseLog> logsOf(String medId) => logs.where((l) => l.medicationId == medId).toList();

  /// Nächste offene Einnahme ab jetzt.
  DoseEntry? nextEntry() {
    final now = DateTime.now();
    for (var i = 0; i < 8; i++) {
      final d = DateTime(now.year, now.month, now.day + i);
      final e = entriesFor(d).where((e) => e.state == EntryState.due || e.state == EntryState.upcoming);
      if (e.isNotEmpty) return e.first;
    }
    return null;
  }

  // ---------- Aktionen ----------
  Future<List<String>> checkTake(Medication m, double dose, DateTime at, {DateTime? scheduledAt}) =>
      service.takeDose(m, scheduledAt: scheduledAt, takenAt: at, dose: dose, dryRun: true);

  Future<void> take(Medication m, {DateTime? scheduledAt, DateTime? at, required double dose, String? note}) async {
    await service.takeDose(m, scheduledAt: scheduledAt, takenAt: at ?? DateTime.now(), dose: dose, note: note);
    await refresh(reschedule: false);
  }

  Future<void> markMissed(Medication m, DateTime scheduledAt, double dose, {String? note}) async {
    await service.markMissed(m, scheduledAt, dose, note: note);
    await refresh(reschedule: false);
  }

  Future<void> skip(Medication m, DateTime scheduledAt, double dose, {String? note}) async {
    await service.skipDose(m, scheduledAt, dose, note: note);
    await refresh(reschedule: false);
  }

  Future<void> undo(DoseLog l) async {
    await service.undoLog(l);
    await refresh();
  }

  Future<void> acknowledge(DoseLog l, {String? note}) async {
    await service.db.upsertLog(l.copyWith(acknowledged: true, note: note));
    await refresh(reschedule: false);
  }

  Future<void> acknowledgeAll() async {
    for (final l in missedOpen) {
      await service.db.upsertLog(l.copyWith(acknowledged: true));
    }
    await refresh(reschedule: false);
  }

  Future<void> saveMedication(Medication m) async {
    await service.db.upsertMedication(m);
    await refresh();
  }

  Future<void> deleteMedication(Medication m) async {
    await service.db.deleteMedication(m.id);
    await refresh();
  }

  Future<void> refill(Medication m, double amount) async {
    await service.refill(m, amount);
    await refresh(reschedule: false);
  }

  // ---------- Profile ----------
  Future<void> switchProfile(String id) async {
    settings.activeProfileId = id;
    await refresh(reschedule: false);
  }

  Future<void> saveProfile(Profile p) async {
    await service.db.upsertProfile(p);
    await refresh();
  }

  Future<void> deleteProfile(Profile p) async {
    await service.db.deleteProfile(p.id);
    if (settings.activeProfileId == p.id) settings.activeProfileId = null;
    await refresh();
  }

  void setThemeMode(ThemeMode m) {
    settings.themeMode = m;
    notifyListeners();
  }

  void updateSettings(void Function(Settings s) change, {bool reschedule = false}) {
    change(settings);
    notifyListeners();
    if (reschedule) unawaited(service.reschedule());
  }
}
