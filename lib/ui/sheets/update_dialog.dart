import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/app_state.dart';
import '../../services/update_service.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Prüft beim Start still auf Updates und zeigt bei Bedarf das Popup.
/// Übersprungene Versionen werden nicht erneut angezeigt.
Future<void> checkForUpdatesOnStart(BuildContext context) async {
  final result = await UpdateService.check();
  if (result is! UpdateInfo || !context.mounted) return;
  final state = context.read<AppState>();
  if (state.settings.skippedUpdate == result.version) return;
  await showUpdateDialog(context, result);
}

/// Manuelle Prüfung aus den Einstellungen, mit Rückmeldung.
Future<void> checkForUpdatesManually(BuildContext context) async {
  final result = await UpdateService.check();
  if (!context.mounted) return;
  if (result is UpdateInfo) {
    await showUpdateDialog(context, result);
  } else if (result == UpdateCheckResult.upToDate) {
    toast(context, 'Du hast die neueste Version ($appVersion).');
  } else {
    toast(context, 'GitHub nicht erreichbar oder keine öffentliche Release gefunden.', icon: Icons.info_rounded);
  }
}

Future<void> showUpdateDialog(BuildContext context, UpdateInfo info) {
  final notes = info.notes.length > 600 ? '${info.notes.substring(0, 600)} …' : info.notes;
  final size = info.sizeBytes == null ? '' : ' (${(info.sizeBytes! / 1024 / 1024).toStringAsFixed(1)} MB)';
  return showDialog(
    context: context,
    builder: (c) => AlertDialog(
      icon: Icon(Icons.system_update_rounded, size: 40, color: Theme.of(context).colorScheme.primary),
      title: Text('Update ${info.version} verfügbar'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Installiert ist $appVersion.'),
            if (notes.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Neu:', style: Theme.of(c).textTheme.titleSmall),
              const SizedBox(height: 4),
              Text(notes, style: Theme.of(c).textTheme.bodySmall),
            ],
            const SizedBox(height: 12),
            Text(
              info.assetName == null
                  ? 'Der Link öffnet die Release-Seite auf GitHub.'
                  : 'Der Link lädt ${info.assetName}$size herunter. Danach die Datei antippen und installieren – '
                        'deine Einträge bleiben erhalten.',
              style: Theme.of(c).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            c.read<AppState>().updateSettings((s) => s.skippedUpdate = info.version);
            Navigator.pop(c);
          },
          child: const Text('Überspringen'),
        ),
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('Später')),
        FilledButton.icon(
          icon: const Icon(Icons.download_rounded),
          label: const Text('Herunterladen'),
          onPressed: () {
            Navigator.pop(c);
            launchUrl(Uri.parse(info.downloadUrl), mode: LaunchMode.externalApplication);
          },
        ),
      ],
    ),
  );
}
