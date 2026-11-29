import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../services/app_state.dart';
import '../../services/transfer_service.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Daten auf ein anderes Handy übertragen (Datei oder direkt per QR-Code im WLAN).
class TransferScreen extends StatelessWidget {
  const TransferScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Daten übertragen')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          Text(
            'Alle Profile, Medikamente und Einträge werden Ende-zu-Ende verschlüsselt übertragen. '
            'Es wird keine Cloud verwendet.',
            style: t.bodyMedium,
          ),
          const SectionTitle('📡  Direkt (gleiches WLAN)', padding: EdgeInsets.fromLTRB(4, 24, 4, 10)),
          Row(
            children: [
              Expanded(
                child: _BigButton(
                  icon: Icons.qr_code_2_rounded,
                  title: 'Senden',
                  text: 'QR-Code anzeigen',
                  color: seedColor,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const _SendScreen())),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _BigButton(
                  icon: Icons.qr_code_scanner_rounded,
                  title: 'Empfangen',
                  text: 'QR-Code scannen',
                  color: const Color(0xFF0EA5E9),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const _ReceiveScreen())),
                ),
              ),
            ],
          ),
          const SectionTitle('📁  Backup-Datei', padding: EdgeInsets.fromLTRB(4, 24, 4, 10)),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.upload_rounded),
                  title: const Text('Backup erstellen & teilen'),
                  subtitle: const Text('Per Bluetooth, Messenger, Mail oder in die eigene Cloud'),
                  onTap: () => _export(context),
                ),
                ListTile(
                  leading: const Icon(Icons.download_rounded),
                  title: const Text('Backup importieren'),
                  subtitle: const Text('.mymedz-Datei auswählen'),
                  onTap: () => _importFile(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _export(BuildContext context) async {
    final pw = await _askPassword(context, confirm: true);
    if (pw == null || !context.mounted) return;
    final state = context.read<AppState>();
    _busy(context, 'Verschlüssele …');
    try {
      final file = await TransferService(state.service.db).exportFile(pw);
      if (!context.mounted) return;
      Navigator.pop(context);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/octet-stream')],
          subject: 'MyMedz-Backup',
          text: 'MyMedz-Backup (verschlüsselt)',
        ),
      );
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        toast(context, 'Fehler: $e', icon: Icons.error_rounded);
      }
    }
  }

  Future<void> _importFile(BuildContext context) async {
    final files = await FilePicker.pickFiles(type: FileType.any);
    if (files.isEmpty || !context.mounted) return;
    final content = await files.first.xFile.readAsString();
    if (!context.mounted) return;
    final pw = await _askPassword(context);
    if (pw == null || !context.mounted) return;
    _busy(context, 'Entschlüssele …');
    try {
      final payload = await TransferService.decryptFile(content, pw);
      if (!context.mounted) return;
      Navigator.pop(context);
      await finishImport(context, payload);
    } on FormatException catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        toast(context, e.message, icon: Icons.error_rounded);
      }
    }
  }
}

void _busy(BuildContext context, String text) => showDialog(
  context: context,
  barrierDismissible: false,
  builder: (_) =>
      AlertDialog(content: Row(children: [const CircularProgressIndicator(), const SizedBox(width: 20), Text(text)])),
);

Future<String?> _askPassword(BuildContext context, {bool confirm = false}) {
  final a = TextEditingController();
  final b = TextEditingController();
  String? err;
  return showDialog<String>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, setS) => AlertDialog(
        title: Text(confirm ? 'Passwort festlegen' : 'Passwort eingeben'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (confirm)
              const Text('Mit diesem Passwort wird das Backup verschlüsselt. Du brauchst es zum Importieren.'),
            const SizedBox(height: 12),
            TextField(
              controller: a,
              obscureText: true,
              autofocus: true,
              decoration: const InputDecoration(hintText: 'Passwort'),
            ),
            if (confirm) ...[
              const SizedBox(height: 8),
              TextField(
                controller: b,
                obscureText: true,
                decoration: const InputDecoration(hintText: 'Wiederholen'),
              ),
            ],
            if (err != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(err!, style: const TextStyle(color: badColor)),
              ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Abbrechen')),
          FilledButton(
            onPressed: () {
              if (a.text.length < 4) return setS(() => err = 'Mindestens 4 Zeichen.');
              if (confirm && a.text != b.text) return setS(() => err = 'Passwörter stimmen nicht überein.');
              Navigator.pop(c, a.text);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    ),
  );
}

/// Fragt „Ersetzen oder Zusammenführen“ und importiert.
Future<void> finishImport(BuildContext context, Map<String, dynamic> payload) async {
  final db = payload['db'] as Map;
  final meds = (db['medications'] as List).length;
  final logs = (db['logs'] as List).length;
  final profiles = (db['profiles'] as List).length;
  final replace = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      icon: const Icon(Icons.move_down_rounded, size: 40),
      title: const Text('Daten importieren'),
      content: Text(
        'Gefunden: $profiles Profil(e), $meds Medikament(e), $logs Einträge'
        '${payload['exportedAt'] == null ? '' : '\nStand: ${payload['exportedAt'].toString().substring(0, 16).replaceFirst('T', ' ')}'}.\n\n'
        '„Ersetzen“ löscht die Daten auf diesem Handy vorher. „Zusammenführen“ behält sie und ergänzt.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('Abbrechen')),
        OutlinedButton(onPressed: () => Navigator.pop(c, false), child: const Text('Zusammenführen')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Ersetzen')),
      ],
    ),
  );
  if (replace == null || !context.mounted) return;
  final state = context.read<AppState>();
  await TransferService(state.service.db).import(payload, replace: replace);
  state.settings.activeProfileId = null;
  await state.refresh();
  if (context.mounted) {
    Navigator.of(context).popUntil((r) => r.isFirst);
    toast(context, 'Import abgeschlossen 🎉');
  }
}

class _BigButton extends StatelessWidget {
  const _BigButton({
    required this.icon,
    required this.title,
    required this.text,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String text;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Bouncy(
    onTap: onTap,
    child: Container(
      height: 150,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color, color.darken(.12)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: color.withValues(alpha: .35), blurRadius: 18, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white, size: 38),
          const Spacer(),
          Text(
            title,
            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
          ),
          Text(text, style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
        ],
      ),
    ),
  );
}

class _SendScreen extends StatefulWidget {
  const _SendScreen();

  @override
  State<_SendScreen> createState() => _SendScreenState();
}

class _SendScreenState extends State<_SendScreen> {
  late final TransferService _svc = TransferService(context.read<AppState>().service.db);
  String? _qr;
  String? _error;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      final qr = await _svc.startSending(
        onServed: () {
          if (mounted) setState(() => _done = true);
        },
      );
      if (mounted) setState(() => _qr = qr);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  void dispose() {
    _svc.stopSending();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Senden')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: _done
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: okColor,
                      size: 96,
                    ).animate().scale(curve: Curves.elasticOut, duration: 800.ms),
                    const SizedBox(height: 16),
                    Text('Übertragen!', style: t.headlineSmall),
                    const SizedBox(height: 8),
                    const Text('Bestätige den Import jetzt auf dem anderen Handy.', textAlign: TextAlign.center),
                  ],
                )
              : _error != null
              ? Text(_error!, textAlign: TextAlign.center)
              : _qr == null
              ? const CircularProgressIndicator()
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Auf dem anderen Handy:\nMyMedz → Einstellungen → Daten übertragen → Empfangen',
                      textAlign: TextAlign.center,
                      style: t.bodyMedium,
                    ),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
                      child: QrImageView(data: _qr!, size: 260),
                    ).animate().fadeIn().scale(begin: const Offset(.9, .9)),
                    const SizedBox(height: 24),
                    const Text(
                      'Beide Handys müssen im selben WLAN sein.\nDer Code ist nur jetzt gültig.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _ReceiveScreen extends StatefulWidget {
  const _ReceiveScreen();

  @override
  State<_ReceiveScreen> createState() => _ReceiveScreenState();
}

class _ReceiveScreenState extends State<_ReceiveScreen> {
  final _controller = MobileScannerController(formats: const [BarcodeFormat.qrCode]);
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture cap) async {
    final raw = cap.barcodes.firstOrNull?.rawValue;
    if (_busy || raw == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    await _controller.stop();
    try {
      final payload = await TransferService.receive(raw);
      if (mounted) await finishImport(context, payload);
    } catch (e) {
      if (mounted) {
        setState(() => _error = e is FormatException ? e.message : e.toString());
        await _controller.start();
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Empfangen')),
      body: Stack(
        children: [
          MobileScanner(controller: _controller, onDetect: _onDetect),
          Center(
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 4),
                borderRadius: BorderRadius.circular(28),
              ),
            ).animate(onPlay: (c) => c.repeat(reverse: true)).scaleXY(begin: 1, end: 1.04, duration: 900.ms),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 32,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: .65),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  if (_busy) ...[
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Text(
                      _error ?? (_busy ? 'Lade Daten …' : 'Scanne den QR-Code auf dem anderen Handy'),
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
