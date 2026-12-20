import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';
import 'package:local_auth/local_auth.dart';
import 'package:provider/provider.dart';

import '../../logic/format.dart';
import '../../services/app_state.dart';
import '../../services/notifications.dart';
import '../../services/pdf_report.dart';
import '../sheets/profile_sheet.dart';
import '../sheets/update_dialog.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'transfer_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool? _exact;

  @override
  void initState() {
    super.initState();
    Notifications.instance.canExact().then((v) {
      if (mounted) setState(() => _exact = v);
    });
  }

  Future<void> _toggleLock(AppState state, bool v) async {
    if (v) {
      final auth = LocalAuthentication();
      if (!await auth.isDeviceSupported()) {
        if (mounted) toast(context, 'Bitte zuerst eine Displaysperre einrichten.', icon: Icons.error_rounded);
        return;
      }
      try {
        final ok = await auth.authenticate(localizedReason: 'App-Sperre aktivieren');
        if (!ok) return;
      } catch (_) {
        if (mounted) toast(context, 'Authentifizierung nicht möglich.', icon: Icons.error_rounded);
        return;
      }
    }
    state.updateSettings((s) => s.lockEnabled = v);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = state.settings;
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final p = state.profile;

    return Scaffold(
      appBar: AppBar(title: const Text('Einstellungen')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 40),
        children: [
          const SectionTitle('Profil', padding: EdgeInsets.fromLTRB(20, 4, 20, 10)),
          _card([
            ListTile(
              leading: CircleAvatar(backgroundColor: p?.color.withValues(alpha: .2), child: Text(p?.emoji ?? '')),
              title: Text(p?.name ?? ''),
              subtitle: Text(
                '${state.profiles.length} Profil${state.profiles.length == 1 ? '' : 'e'} · antippen zum Wechseln',
              ),
              trailing: IconButton(
                icon: const Icon(Icons.edit_rounded),
                onPressed: () => showProfileEditor(context, p),
              ),
              onTap: () => showProfileSheet(context),
            ),
          ]),
          const SectionTitle('Erinnerungen'),
          _card([
            ListTile(
              leading: const Icon(Icons.timer_outlined),
              title: const Text('Als „vergessen“ markieren nach'),
              subtitle: Slider(
                value: s.graceMinutes.toDouble(),
                min: 15,
                max: 240,
                divisions: 15,
                label: fmtDuration(Duration(minutes: s.graceMinutes)),
                onChanged: (v) => state.updateSettings((x) => x.graceMinutes = v.round()),
                onChangeEnd: (_) => state.updateSettings((_) {}, reschedule: true),
              ),
              trailing: Text(fmtDuration(Duration(minutes: s.graceMinutes))),
            ),
            SwitchListTile(
              secondary: const Icon(Icons.notification_important_outlined),
              title: const Text('Nachfragen, wenn nicht bestätigt'),
              subtitle: const Text('„Vergessen?“-Benachrichtigung nach Ablauf der Frist'),
              value: s.followUp,
              onChanged: (v) => state.updateSettings((x) => x.followUp = v, reschedule: true),
            ),
            ListTile(
              leading: const Icon(Icons.snooze_rounded),
              title: const Text('„Später“ erinnert nach'),
              trailing: DropdownButton<int>(
                value: s.snoozeMinutes,
                underline: const SizedBox(),
                items: [5, 10, 15, 30, 60].map((m) => DropdownMenuItem(value: m, child: Text('$m min'))).toList(),
                onChanged: (v) => state.updateSettings((x) => x.snoozeMinutes = v!),
              ),
            ),
            for (final (i, label) in ['☀️ Früh', '🌤️ Mittag', '🌇 Abend', '🌙 Nacht'].indexed)
              ListTile(
                leading: const Icon(Icons.schedule_rounded),
                title: Text('Standardzeit $label'),
                trailing: Text(fmtTimeMinutes(s.slotTimes[i]), style: t.titleSmall),
                onTap: () async {
                  final cur = s.slotTimes[i];
                  final r = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay(hour: cur ~/ 60, minute: cur % 60),
                  );
                  if (r != null) {
                    final list = [...s.slotTimes]..[i] = r.hour * 60 + r.minute;
                    state.updateSettings((x) => x.slotTimes = list);
                  }
                },
              ),
            if (_exact == false)
              ListTile(
                leading: const Icon(Icons.alarm_off_rounded, color: warnColor),
                title: const Text('Pünktliche Erinnerungen erlauben'),
                subtitle: const Text('Ohne „Wecker & Erinnerungen“-Berechtigung können sich Erinnerungen verspäten.'),
                onTap: () async {
                  await Notifications.instance.requestExact();
                  final v = await Notifications.instance.canExact();
                  if (mounted) setState(() => _exact = v);
                  await state.service.reschedule();
                },
              ),
            ListTile(
              leading: const Icon(Icons.notifications_active_outlined),
              title: const Text('Test-Benachrichtigung senden'),
              onTap: () async {
                await Notifications.instance.requestPermissions();
                await Notifications.instance.test();
              },
            ),
          ]),
          const SectionTitle('Sicherheit'),
          _card([
            SwitchListTile(
              secondary: const Icon(Icons.fingerprint_rounded),
              title: const Text('App-Sperre'),
              subtitle: const Text('Entsperren per Fingerabdruck, Gesicht oder Geräte-PIN'),
              value: s.lockEnabled,
              onChanged: (v) => _toggleLock(state, v),
            ),
          ]),
          const SectionTitle('Daten'),
          _card([
            ListTile(
              leading: const Icon(Icons.swap_horiz_rounded),
              title: const Text('Daten übertragen / Backup'),
              subtitle: const Text('Auf ein anderes Handy mit MyMedz'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TransferScreen())),
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf_rounded),
              title: const Text('PDF-Bericht erstellen'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => showReportDialog(context),
            ),
            ListTile(
              leading: const Icon(Icons.widgets_rounded),
              title: const Text('Homescreen-Widget hinzufügen'),
              subtitle: const Text('Zeigt die nächste Einnahme auf dem Startbildschirm'),
              onTap: () async {
                final supported = await HomeWidget.isRequestPinWidgetSupported() ?? false;
                if (supported) {
                  await HomeWidget.requestPinWidget(androidName: 'NextDoseWidgetProvider');
                } else if (context.mounted) {
                  toast(context, 'Lange auf den Startbildschirm drücken → Widgets → MyMedz', icon: Icons.info_rounded);
                }
              },
            ),
          ]),
          const SectionTitle('Darstellung'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(
                  value: ThemeMode.system,
                  label: Text('System'),
                  icon: Icon(Icons.brightness_auto_rounded),
                ),
                ButtonSegment(value: ThemeMode.light, label: Text('Hell'), icon: Icon(Icons.light_mode_rounded)),
                ButtonSegment(value: ThemeMode.dark, label: Text('Dunkel'), icon: Icon(Icons.dark_mode_rounded)),
              ],
              selected: {s.themeMode},
              onSelectionChanged: (v) => state.setThemeMode(v.first),
            ),
          ),
          const SectionTitle('Über'),
          _card([
            ListTile(
              leading: const Icon(Icons.medication_rounded, color: seedColor),
              title: const Text('MyMedz'),
              subtitle: const Text('Version $appVersion'),
            ),
            ListTile(
              leading: const Icon(Icons.system_update_rounded),
              title: const Text('Nach Updates suchen'),
              subtitle: const Text('Sucht beim Start automatisch auf GitHub'),
              onTap: () => checkForUpdatesManually(context),
            ),
            const ListTile(
              leading: Icon(Icons.lock_outline_rounded),
              title: Text('Deine Daten bleiben auf diesem Handy'),
              subtitle: Text('Internet wird nur für Update-Suche, Infos-Abruf und PDF-Downloads genutzt.'),
            ),
            const ListTile(
              leading: Icon(Icons.info_outline_rounded),
              title: Text('Hinweis'),
              subtitle: Text(
                'MyMedz ersetzt keine ärztliche Beratung. Bei Fragen zu Dosierung und Wechselwirkungen '
                'wende dich an Arzt oder Apotheke.',
              ),
            ),
          ]),
          const SizedBox(height: 16),
          Center(
            child: Text('MyMedz $appVersion', style: t.labelMedium?.copyWith(color: cs.onSurfaceVariant)),
          ),
        ],
      ),
    );
  }

  Widget _card(List<Widget> children) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Card(
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    ),
  );
}
