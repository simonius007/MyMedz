import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../logic/format.dart';
import '../logic/schedule_engine.dart';
import '../models/models.dart';
import 'med_service.dart';

/// Wird von Android im Hintergrund aufgerufen, wenn eine Aktion in der Benachrichtigung
/// („Genommen“, „Später“, „Überspringen“) angetippt wird, während die App nicht läuft.
@pragma('vm:entry-point')
Future<void> notificationBackgroundHandler(NotificationResponse response) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  await initializeDateFormatting('de');
  final service = await MedService.create();
  await Notifications.instance.init(background: true);
  await service.handleNotificationAction(response.actionId, response.payload);
}

class Notifications {
  Notifications._();
  static final instance = Notifications._();

  final plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  /// Wird aufgerufen, wenn der Nutzer im Vordergrund eine Benachrichtigung/Aktion antippt.
  void Function(String? actionId, String? payload)? onForegroundResponse;

  static const _doseChannel = AndroidNotificationDetails(
    'doses',
    'Einnahme-Erinnerungen',
    channelDescription: 'Erinnert dich an deine Medikamente',
    importance: Importance.max,
    priority: Priority.high,
    category: AndroidNotificationCategory.reminder,
    color: Color(0xFF6750F5),
    actions: [
      AndroidNotificationAction('take', '✓ Genommen'),
      AndroidNotificationAction('snooze', '⏰ Später'),
      AndroidNotificationAction('skip', 'Überspringen'),
    ],
  );

  static const _followChannel = AndroidNotificationDetails(
    'followup',
    'Vergessen?',
    channelDescription: 'Nachfrage, wenn eine Einnahme noch nicht bestätigt wurde',
    importance: Importance.high,
    priority: Priority.high,
    color: Color(0xFFE5484D),
    actions: [AndroidNotificationAction('take', '✓ Doch genommen'), AndroidNotificationAction('missed', '✗ Vergessen')],
  );

  static const _alertChannel = AndroidNotificationDetails(
    'alerts',
    'Hinweise',
    channelDescription: 'Vorrat, Höchstdosis und andere Hinweise',
    importance: Importance.high,
    priority: Priority.high,
    color: Color(0xFFF5A524),
  );

  Future<void> init({bool background = false}) async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Europe/Berlin'));
    }
    await plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('@drawable/ic_stat_pill')),
      onDidReceiveNotificationResponse: (r) => onForegroundResponse?.call(r.actionId, r.payload),
      onDidReceiveBackgroundNotificationResponse: notificationBackgroundHandler,
    );
    _ready = true;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  Future<bool> requestPermissions() async {
    final granted = await _android?.requestNotificationsPermission() ?? true;
    return granted;
  }

  Future<bool> canExact() async => await _android?.canScheduleExactNotifications() ?? true;
  Future<void> requestExact() async => _android?.requestExactAlarmsPermission();

  Future<NotificationAppLaunchDetails?> launchDetails() => plugin.getNotificationAppLaunchDetails();

  // ---------- IDs ----------
  static int _hash(String s) {
    var h = 0x811c9dc5;
    for (final c in s.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0xFFFFFFFF;
    }
    return h & 0x0FFFFFFF;
  }

  static int reminderId(String medId, DateTime at) => _hash('$medId@${at.millisecondsSinceEpoch}') * 2;
  static int followUpId(String medId, DateTime at) => reminderId(medId, at) + 1;
  static int snoozeId(String medId, DateTime at) => _hash('snooze$medId@${at.millisecondsSinceEpoch}') * 2;
  static int alertId(String key) => _hash('alert$key') * 2 + 1;

  static String payload(String type, String medId, DateTime at) => '$type|$medId|${at.millisecondsSinceEpoch}';

  // ---------- Planen ----------
  /// Plant die Erinnerungen der nächsten Tage für alle aktiven Medikamente neu.
  Future<void> rescheduleAll({
    required List<Medication> meds,
    required Map<String, Profile> profiles,
    required Set<String> alreadyLogged,
    required int graceMinutes,
    required bool followUp,
  }) async {
    if (kIsWeb) return;
    final pending = await plugin.pendingNotificationRequests();
    for (final p in pending) {
      final pl = p.payload ?? '';
      if (pl.startsWith('dose|') || pl.startsWith('follow|')) await plugin.cancel(id: p.id);
    }

    final now = DateTime.now();
    final occ = ScheduleEngine.occurrencesFor(
      meds.where((m) => !m.archived),
      now,
      now.add(const Duration(days: 6)),
    ).where((o) => !alreadyLogged.contains(o.key)).take(followUp ? 220 : 440).toList();
    final mode = await canExact() ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle;
    final multiProfile = profiles.length > 1;

    for (final o in occ) {
      final m = o.med;
      final who = multiProfile ? '${profiles[m.profileId]?.emoji ?? ''} ${profiles[m.profileId]?.name ?? ''}: ' : '';
      final strength = m.strength == null || m.strength!.isEmpty ? '' : ' ${m.strength}';
      await plugin.zonedSchedule(
        id: reminderId(m.id, o.at),
        scheduledDate: tz.TZDateTime.from(o.at, tz.local),
        notificationDetails: NotificationDetails(android: _doseChannel),
        androidScheduleMode: mode,
        title: '$who💊 ${m.name}$strength',
        body: '${doseText(m, o.dose)} um ${fmtTime(o.at)}${m.label == null || m.label!.isEmpty ? '' : ' · ${m.label}'}',
        payload: payload('dose', m.id, o.at),
      );
      if (followUp) {
        final f = o.at.add(Duration(minutes: graceMinutes));
        if (f.isAfter(now)) {
          await plugin.zonedSchedule(
            id: followUpId(m.id, o.at),
            scheduledDate: tz.TZDateTime.from(f, tz.local),
            notificationDetails: NotificationDetails(android: _followChannel),
            androidScheduleMode: mode,
            title: '$who Vergessen? ${m.name}',
            body: 'Die Einnahme um ${fmtTime(o.at)} wurde noch nicht bestätigt.',
            payload: payload('follow', m.id, o.at),
          );
        }
      }
    }
  }

  Future<void> snooze(Medication m, DateTime scheduledAt, int minutes, double dose) async {
    final at = DateTime.now().add(Duration(minutes: minutes));
    await plugin.zonedSchedule(
      id: snoozeId(m.id, scheduledAt),
      scheduledDate: tz.TZDateTime.from(at, tz.local),
      notificationDetails: NotificationDetails(android: _doseChannel),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      title: '⏰ ${m.name}',
      body: 'Erinnerung: ${doseText(m, dose)} (geplant ${fmtTime(scheduledAt)})',
      payload: payload('snooze', m.id, scheduledAt),
    );
  }

  /// Entfernt alle Benachrichtigungen einer Einnahme (z. B. nachdem sie bestätigt wurde).
  Future<void> clearDose(String medId, DateTime scheduledAt) async {
    await plugin.cancel(id: reminderId(medId, scheduledAt));
    await plugin.cancel(id: followUpId(medId, scheduledAt));
    await plugin.cancel(id: snoozeId(medId, scheduledAt));
  }

  Future<void> alert(String key, String title, String body) => plugin.show(
    id: alertId(key),
    title: title,
    body: body,
    notificationDetails: const NotificationDetails(android: _alertChannel),
    payload: 'alert|$key|0',
  );

  Future<void> test() => plugin.show(
    id: 42,
    title: '💊 Test-Erinnerung',
    body: 'So sehen deine Erinnerungen aus.',
    notificationDetails: const NotificationDetails(android: _alertChannel),
  );
}
