import 'package:intl/intl.dart';

import '../models/models.dart';

String fmtNum(double v) {
  if (v == v.roundToDouble()) return v.toInt().toString();
  return NumberFormat('#,##0.##', 'de').format(v);
}

String fmtTimeMinutes(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

String fmtTime(DateTime d) => DateFormat.Hm('de').format(d);
String fmtDate(DateTime d) => DateFormat('d. MMM yyyy', 'de').format(d);
String fmtDateShort(DateTime d) => DateFormat('d.M.', 'de').format(d);
String fmtWeekday(DateTime d) => DateFormat.E('de').format(d);
String fmtWeekdayLong(DateTime d) => DateFormat.EEEE('de').format(d);
String fmtDayHeader(DateTime d) => DateFormat('EEEE, d. MMMM', 'de').format(d);

String fmtDuration(Duration d) {
  if (d.inMinutes < 1) return 'weniger als 1 min';
  if (d.inHours < 1) return '${d.inMinutes} min';
  if (d.inDays < 1) {
    final m = d.inMinutes % 60;
    return m == 0 ? '${d.inHours} h' : '${d.inHours} h $m min';
  }
  final h = d.inHours % 24;
  return h == 0 ? '${d.inDays} Tg.' : '${d.inDays} Tg. $h h';
}

bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// Einnahmezeitpunkt kurz: nur die Uhrzeit, wenn am geplanten Tag genommen –
/// sonst mit Tag, z. B. „Mo 21.12. 08:15“ (nachgenommen).
String fmtTakenShort(DateTime taken, DateTime? scheduled) => scheduled == null || sameDay(taken, scheduled)
    ? fmtTime(taken)
    : '${fmtWeekday(taken)} ${fmtDateShort(taken)} ${fmtTime(taken)}';

/// Einnahmezeitpunkt als Satzteil: „um 08:15“ bzw. „am Montag, 21.12. um 08:15“.
String fmtTakenLong(DateTime taken, DateTime? scheduled) => scheduled == null || sameDay(taken, scheduled)
    ? 'um ${fmtTime(taken)}'
    : 'am ${fmtWeekdayLong(taken)}, ${fmtDateShort(taken)} um ${fmtTime(taken)}';

const weekdayShort = ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'];

String doseText(Medication m, double dose) => '${fmtNum(dose)} ${m.unit}';

/// Menschlich lesbare Beschreibung eines Einnahmeplans.
String scheduleSummary(Schedule s) {
  final times = s.times.map(fmtTimeMinutes).join(', ');
  final n = s.interval;
  String base;
  switch (s.repeat) {
    case RepeatType.daily:
      base = 'Täglich um $times';
    case RepeatType.weekdays:
      final days = ([...s.weekdays]..sort()).map((d) => weekdayShort[d - 1]).join(', ');
      base = '$days um $times';
    case RepeatType.everyNDays:
      base = n == 1 ? 'Täglich um $times' : 'Alle $n Tage um $times';
    case RepeatType.everyNWeeks:
      base = n == 1 ? 'Wöchentlich um $times' : 'Alle $n Wochen um $times';
    case RepeatType.everyNMonths:
      base = n == 1 ? 'Monatlich am ${s.start.day}. um $times' : 'Alle $n Monate am ${s.start.day}. um $times';
    case RepeatType.everyNHours:
      base = 'Alle $n Stunden ab ${s.times.isEmpty ? '08:00' : fmtTimeMinutes(s.times.first)}';
    case RepeatType.asNeeded:
      base = 'Bei Bedarf';
  }
  if (s.hasTaper) base += ' · Ausschleichen';
  return base;
}

/// Tageszeit-Fach der Pillenbox für eine Uhrzeit.
enum DaySlot {
  morning('Früh', '☀️'),
  noon('Mittag', '🌤️'),
  evening('Abend', '🌇'),
  night('Nacht', '🌙');

  const DaySlot(this.label, this.emoji);
  final String label;
  final String emoji;

  static DaySlot of(DateTime t) {
    final m = t.hour * 60 + t.minute;
    if (m >= 4 * 60 && m < 11 * 60) return morning;
    if (m >= 11 * 60 && m < 15 * 60) return noon;
    if (m >= 15 * 60 && m < 21 * 60) return evening;
    return night;
  }
}
