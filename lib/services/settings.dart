import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Einfache App-Einstellungen (SharedPreferences).
class Settings {
  Settings._(this._p);
  final SharedPreferences _p;

  static Future<Settings> load() async => Settings._(await SharedPreferences.getInstance());

  Future<void> reload() => _p.reload();

  String? get activeProfileId => _p.getString('activeProfile');
  set activeProfileId(String? v) => v == null ? _p.remove('activeProfile') : _p.setString('activeProfile', v);

  /// Nach wie vielen Minuten eine nicht bestätigte Einnahme als „vergessen“ gilt.
  int get graceMinutes => _p.getInt('grace') ?? 60;
  set graceMinutes(int v) => _p.setInt('grace', v);

  bool get followUp => _p.getBool('followUp') ?? true;
  set followUp(bool v) => _p.setBool('followUp', v);

  int get snoozeMinutes => _p.getInt('snooze') ?? 15;
  set snoozeMinutes(int v) => _p.setInt('snooze', v);

  bool get lockEnabled => _p.getBool('lock') ?? false;
  set lockEnabled(bool v) => _p.setBool('lock', v);

  ThemeMode get themeMode => ThemeMode.values[_p.getInt('theme') ?? 0];
  set themeMode(ThemeMode v) => _p.setInt('theme', v.index);

  /// Vom Nutzer übersprungene Update-Version (z. B. `v0.2.2`).
  String? get skippedUpdate => _p.getString('skippedUpdate');
  set skippedUpdate(String? v) => v == null ? _p.remove('skippedUpdate') : _p.setString('skippedUpdate', v);

  /// Geführte Tour schon gesehen.
  bool get tourDone => _p.getBool('tourDone') ?? false;
  set tourDone(bool v) => _p.setBool('tourDone', v);

  bool get onboarded => _p.getBool('onboarded') ?? false;
  set onboarded(bool v) => _p.setBool('onboarded', v);

  /// Standard-Uhrzeiten für Früh/Mittag/Abend/Nacht (Minuten).
  List<int> get slotTimes =>
      (_p.getStringList('slots') ?? const ['480', '750', '1110', '1320']).map(int.parse).toList();
  set slotTimes(List<int> v) => _p.setStringList('slots', v.map((e) => '$e').toList());
}
