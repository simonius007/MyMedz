import 'dart:convert';

import 'package:flutter/material.dart';

/// Darreichungsform – bestimmt auch das Pillen-Symbol.
enum MedForm {
  tablet('Tablette', 'Tablette(n)'),
  capsule('Kapsel', 'Kapsel(n)'),
  oval('Dragee', 'Dragee(s)'),
  drops('Tropfen', 'Tropfen'),
  liquid('Saft', 'ml'),
  injection('Spritze', 'Einheit(en)'),
  inhaler('Inhalator', 'Hub/Hübe'),
  cream('Salbe', 'Anwendung(en)'),
  patch('Pflaster', 'Pflaster'),
  other('Sonstiges', 'Stück');

  const MedForm(this.label, this.unit);
  final String label;
  final String unit;
}

/// Wiederholungsart eines Einnahmeplans.
enum RepeatType {
  daily('Täglich'),
  weekdays('An Wochentagen'),
  everyNDays('Alle X Tage'),
  everyNWeeks('Alle X Wochen'),
  everyNMonths('Alle X Monate'),
  everyNHours('Alle X Stunden'),
  asNeeded('Bei Bedarf');

  const RepeatType(this.label);
  final String label;

  bool get usesInterval => this == everyNDays || this == everyNWeeks || this == everyNMonths || this == everyNHours;
  bool get usesTimes => this != asNeeded && this != everyNHours;
}

/// Eine Stufe beim Ausschleichen: [days] Tage lang [dose].
class TaperStep {
  const TaperStep({required this.days, required this.dose});
  final int days;
  final double dose;

  Map<String, dynamic> toJson() => {'days': days, 'dose': dose};
  factory TaperStep.fromJson(Map<String, dynamic> j) =>
      TaperStep(days: (j['days'] as num).toInt(), dose: (j['dose'] as num).toDouble());
}

class Schedule {
  const Schedule({
    required this.repeat,
    this.interval = 1,
    this.times = const [480],
    this.weekdays = const [1, 2, 3, 4, 5, 6, 7],
    required this.start,
    this.end,
    this.dose = 1,
    this.taper = const [],
  });

  final RepeatType repeat;

  /// Intervall für everyN* (Tage/Wochen/Monate/Stunden).
  final int interval;

  /// Uhrzeiten in Minuten seit Mitternacht. Bei everyNHours ist times.first der Startzeitpunkt.
  final List<int> times;

  /// 1 = Montag … 7 = Sonntag.
  final List<int> weekdays;

  /// Startdatum (nur Datum relevant).
  final DateTime start;

  /// Letzter Tag (inklusive), optional.
  final DateTime? end;

  /// Standarddosis pro Einnahme.
  final double dose;

  /// Optionales Ausschleichen. Ist es gesetzt, gilt die Dosis der jeweiligen Stufe
  /// und der Plan endet nach der letzten Stufe.
  final List<TaperStep> taper;

  bool get hasTaper => taper.isNotEmpty;

  Schedule copyWith({
    RepeatType? repeat,
    int? interval,
    List<int>? times,
    List<int>? weekdays,
    DateTime? start,
    DateTime? end,
    bool clearEnd = false,
    double? dose,
    List<TaperStep>? taper,
  }) => Schedule(
    repeat: repeat ?? this.repeat,
    interval: interval ?? this.interval,
    times: times ?? this.times,
    weekdays: weekdays ?? this.weekdays,
    start: start ?? this.start,
    end: clearEnd ? null : (end ?? this.end),
    dose: dose ?? this.dose,
    taper: taper ?? this.taper,
  );

  Map<String, dynamic> toJson() => {
    'repeat': repeat.name,
    'interval': interval,
    'times': times,
    'weekdays': weekdays,
    'start': start.toIso8601String(),
    'end': end?.toIso8601String(),
    'dose': dose,
    'taper': taper.map((t) => t.toJson()).toList(),
  };

  factory Schedule.fromJson(Map<String, dynamic> j) => Schedule(
    repeat: RepeatType.values.byName(j['repeat'] as String),
    interval: (j['interval'] as num?)?.toInt() ?? 1,
    times: ((j['times'] as List?) ?? const [480]).map((e) => (e as num).toInt()).toList(),
    weekdays: ((j['weekdays'] as List?) ?? const [1, 2, 3, 4, 5, 6, 7]).map((e) => (e as num).toInt()).toList(),
    start: DateTime.parse(j['start'] as String),
    end: j['end'] == null ? null : DateTime.parse(j['end'] as String),
    dose: (j['dose'] as num?)?.toDouble() ?? 1,
    taper: ((j['taper'] as List?) ?? const [])
        .map((e) => TaperStep.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
  );
}

class Profile {
  const Profile({required this.id, required this.name, required this.colorValue, this.emoji = '🙂'});
  final String id;
  final String name;
  final int colorValue;
  final String emoji;

  Color get color => Color(colorValue);

  Profile copyWith({String? name, int? colorValue, String? emoji}) =>
      Profile(id: id, name: name ?? this.name, colorValue: colorValue ?? this.colorValue, emoji: emoji ?? this.emoji);

  Map<String, dynamic> toMap() => {'id': id, 'name': name, 'color': colorValue, 'emoji': emoji};
  factory Profile.fromMap(Map<String, dynamic> m) => Profile(
    id: m['id'] as String,
    name: m['name'] as String,
    colorValue: (m['color'] as num).toInt(),
    emoji: (m['emoji'] as String?) ?? '🙂',
  );
}

class Medication {
  const Medication({
    required this.id,
    required this.profileId,
    required this.name,
    this.ingredient,
    this.strength,
    this.form = MedForm.tablet,
    required this.colorValue,
    this.label,
    this.notes,
    required this.schedule,
    this.stock,
    this.refillThreshold,
    this.maxDailyDose,
    this.maxPeriodDose,
    this.maxPeriodDays,
    this.minHoursBetween,
    this.archived = false,
    required this.createdAt,
    required this.trackFrom,
    this.leafletPath,
    this.infoJson,
  });

  final String id;
  final String profileId;
  final String name;
  final String? ingredient;
  final String? strength;
  final MedForm form;
  final int colorValue;
  final String? label;
  final String? notes;
  final Schedule schedule;

  /// Optionaler Vorrat (in Einheiten der Darreichungsform).
  final double? stock;
  final double? refillThreshold;

  /// Optionale Höchstdosen.
  final double? maxDailyDose;
  final double? maxPeriodDose;
  final int? maxPeriodDays;

  /// Optionaler Mindestabstand zwischen zwei Einnahmen (Stunden).
  final double? minHoursBetween;

  final bool archived;
  final DateTime createdAt;

  /// Ab diesem Zeitpunkt werden verpasste Einnahmen erfasst (wird beim Planwechsel neu gesetzt).
  final DateTime trackFrom;

  final String? leafletPath;
  final String? infoJson;

  Color get color => Color(colorValue);
  bool get isAsNeeded => schedule.repeat == RepeatType.asNeeded;
  bool get tracksStock => stock != null;
  bool get needsRefill => stock != null && refillThreshold != null && stock! <= refillThreshold!;
  String get unit => form.unit;

  Medication copyWith({
    String? name,
    String? ingredient,
    String? strength,
    MedForm? form,
    int? colorValue,
    String? label,
    String? notes,
    Schedule? schedule,
    double? stock,
    bool clearStock = false,
    double? refillThreshold,
    bool clearRefill = false,
    double? maxDailyDose,
    bool clearMaxDaily = false,
    double? maxPeriodDose,
    int? maxPeriodDays,
    bool clearMaxPeriod = false,
    double? minHoursBetween,
    bool clearMinHours = false,
    bool? archived,
    DateTime? trackFrom,
    String? leafletPath,
    bool clearLeaflet = false,
    String? infoJson,
    String? profileId,
  }) => Medication(
    id: id,
    profileId: profileId ?? this.profileId,
    name: name ?? this.name,
    ingredient: ingredient ?? this.ingredient,
    strength: strength ?? this.strength,
    form: form ?? this.form,
    colorValue: colorValue ?? this.colorValue,
    label: label ?? this.label,
    notes: notes ?? this.notes,
    schedule: schedule ?? this.schedule,
    stock: clearStock ? null : (stock ?? this.stock),
    refillThreshold: clearRefill ? null : (refillThreshold ?? this.refillThreshold),
    maxDailyDose: clearMaxDaily ? null : (maxDailyDose ?? this.maxDailyDose),
    maxPeriodDose: clearMaxPeriod ? null : (maxPeriodDose ?? this.maxPeriodDose),
    maxPeriodDays: clearMaxPeriod ? null : (maxPeriodDays ?? this.maxPeriodDays),
    minHoursBetween: clearMinHours ? null : (minHoursBetween ?? this.minHoursBetween),
    archived: archived ?? this.archived,
    createdAt: createdAt,
    trackFrom: trackFrom ?? this.trackFrom,
    leafletPath: clearLeaflet ? null : (leafletPath ?? this.leafletPath),
    infoJson: infoJson ?? this.infoJson,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'profile_id': profileId,
    'name': name,
    'ingredient': ingredient,
    'strength': strength,
    'form': form.name,
    'color': colorValue,
    'label': label,
    'notes': notes,
    'schedule': jsonEncode(schedule.toJson()),
    'stock': stock,
    'refill_threshold': refillThreshold,
    'max_daily': maxDailyDose,
    'max_period': maxPeriodDose,
    'max_period_days': maxPeriodDays,
    'min_hours': minHoursBetween,
    'archived': archived ? 1 : 0,
    'created_at': createdAt.millisecondsSinceEpoch,
    'track_from': trackFrom.millisecondsSinceEpoch,
    'leaflet_path': leafletPath,
    'info_json': infoJson,
  };

  factory Medication.fromMap(Map<String, dynamic> m) => Medication(
    id: m['id'] as String,
    profileId: m['profile_id'] as String,
    name: m['name'] as String,
    ingredient: m['ingredient'] as String?,
    strength: m['strength'] as String?,
    form: MedForm.values.asNameMap()[m['form']] ?? MedForm.other,
    colorValue: (m['color'] as num).toInt(),
    label: m['label'] as String?,
    notes: m['notes'] as String?,
    schedule: Schedule.fromJson(jsonDecode(m['schedule'] as String) as Map<String, dynamic>),
    stock: (m['stock'] as num?)?.toDouble(),
    refillThreshold: (m['refill_threshold'] as num?)?.toDouble(),
    maxDailyDose: (m['max_daily'] as num?)?.toDouble(),
    maxPeriodDose: (m['max_period'] as num?)?.toDouble(),
    maxPeriodDays: (m['max_period_days'] as num?)?.toInt(),
    minHoursBetween: (m['min_hours'] as num?)?.toDouble(),
    archived: (m['archived'] as num? ?? 0) == 1,
    createdAt: DateTime.fromMillisecondsSinceEpoch((m['created_at'] as num).toInt()),
    trackFrom: DateTime.fromMillisecondsSinceEpoch(((m['track_from'] ?? m['created_at']) as num).toInt()),
    leafletPath: m['leaflet_path'] as String?,
    infoJson: m['info_json'] as String?,
  );
}

enum LogStatus {
  taken('Genommen'),
  skipped('Übersprungen'),
  missed('Vergessen');

  const LogStatus(this.label);
  final String label;
}

class DoseLog {
  const DoseLog({
    required this.id,
    required this.medicationId,
    required this.profileId,
    this.scheduledAt,
    this.takenAt,
    required this.status,
    required this.dose,
    this.note,
    this.acknowledged = false,
  });

  final String id;
  final String medicationId;
  final String profileId;

  /// Geplanter Zeitpunkt (null bei Bedarfsmedikation).
  final DateTime? scheduledAt;
  final DateTime? takenAt;
  final LogStatus status;
  final double dose;
  final String? note;

  /// Bei vergessenen Einnahmen: vom Nutzer zur Kenntnis genommen.
  final bool acknowledged;

  /// Relevanter Zeitpunkt für Statistiken.
  DateTime get time => takenAt ?? scheduledAt!;

  DoseLog copyWith({DateTime? takenAt, LogStatus? status, String? note, bool? acknowledged, double? dose}) => DoseLog(
    id: id,
    medicationId: medicationId,
    profileId: profileId,
    scheduledAt: scheduledAt,
    takenAt: takenAt ?? this.takenAt,
    status: status ?? this.status,
    dose: dose ?? this.dose,
    note: note ?? this.note,
    acknowledged: acknowledged ?? this.acknowledged,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'medication_id': medicationId,
    'profile_id': profileId,
    'scheduled_at': scheduledAt?.millisecondsSinceEpoch,
    'taken_at': takenAt?.millisecondsSinceEpoch,
    'status': status.name,
    'dose': dose,
    'note': note,
    'ack': acknowledged ? 1 : 0,
  };

  factory DoseLog.fromMap(Map<String, dynamic> m) => DoseLog(
    id: m['id'] as String,
    medicationId: m['medication_id'] as String,
    profileId: m['profile_id'] as String,
    scheduledAt: m['scheduled_at'] == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch((m['scheduled_at'] as num).toInt()),
    takenAt: m['taken_at'] == null ? null : DateTime.fromMillisecondsSinceEpoch((m['taken_at'] as num).toInt()),
    status: LogStatus.values.byName(m['status'] as String),
    dose: (m['dose'] as num).toDouble(),
    note: m['note'] as String?,
    acknowledged: (m['ack'] as num? ?? 0) == 1,
  );
}

/// Eine geplante Einnahme (berechnet, nicht gespeichert).
class Occurrence {
  const Occurrence(this.med, this.at, this.dose);
  final Medication med;
  final DateTime at;
  final double dose;

  String get key => '${med.id}@${at.millisecondsSinceEpoch}';
}
