import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../logic/format.dart';
import '../../services/app_state.dart';
import '../../services/info_service.dart';
import '../widgets/common.dart';
import 'med_detail_screen.dart';

/// Infos zu einem Medikament „on demand“ abrufen und offline speichern.
class MedInfoScreen extends StatefulWidget {
  const MedInfoScreen({super.key, required this.medId});
  final String medId;

  @override
  State<MedInfoScreen> createState() => _MedInfoScreenState();
}

class _MedInfoScreenState extends State<MedInfoScreen> {
  bool _loading = false;
  String? _error;
  late final TextEditingController _term;

  @override
  void initState() {
    super.initState();
    final m = context.read<AppState>().medById(widget.medId)!;
    _term = TextEditingController(text: InfoService.searchTerm(m.name, m.ingredient));
  }

  Future<void> _fetch() async {
    final state = context.read<AppState>();
    final m = state.medById(widget.medId)!;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final term = _term.text.trim();
      final results = await Future.wait([
        InfoService.wikipedia(term).catchError((_) => null),
        InfoService.openFda(term).catchError((_) => null),
      ]);
      if (results.every((r) => r == null)) {
        _error = 'Nichts gefunden. Versuche den Wirkstoffnamen (z. B. „Ibuprofen“).';
      } else {
        await state.saveMedication(
          m.copyWith(
            infoJson: jsonEncode({
              'term': term,
              'fetchedAt': DateTime.now().toIso8601String(),
              'wiki': results[0],
              'fda': results[1],
            }),
          ),
        );
      }
    } catch (e) {
      _error = 'Keine Verbindung möglich. Bitte Internet prüfen.';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _downloadPdf() async {
    final c = TextEditingController();
    final url = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Beipackzettel-PDF laden'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Füge den Link zu einer PDF-Datei ein, z. B. von der Hersteller-Website oder der EMA.'),
            const SizedBox(height: 12),
            TextField(
              controller: c,
              autofocus: true,
              decoration: const InputDecoration(hintText: 'https://…/beipackzettel.pdf'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Abbrechen')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Laden')),
        ],
      ),
    );
    if (url == null || url.trim().isEmpty || !mounted) return;
    setState(() => _loading = true);
    try {
      final state = context.read<AppState>();
      final bytes = await InfoService.downloadPdf(url);
      final m = state.medById(widget.medId)!;
      if (mounted) await attachLeaflet(context, m, bytes: bytes, name: 'beipackzettel.pdf');
    } catch (e) {
      if (mounted) toast(context, e.toString().replaceFirst('Exception: ', ''), icon: Icons.error_rounded);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final m = state.medById(widget.medId)!;
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final info = m.infoJson == null ? null : jsonDecode(m.infoJson!) as Map<String, dynamic>;
    final wiki = info?['wiki'] as Map<String, dynamic>?;
    final fda = info?['fda'] as Map<String, dynamic>?;
    final term = _term.text.trim();

    return Scaffold(
      appBar: AppBar(title: Text('Infos: ${m.name}')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _term,
                  decoration: const InputDecoration(
                    labelText: 'Suchbegriff (Wirkstoff)',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onSubmitted: (_) => _fetch(),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(onPressed: _loading ? null : _fetch, child: const Text('Abrufen')),
            ],
          ),
          if (_loading) const Padding(padding: EdgeInsets.all(16), child: LinearProgressIndicator()),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(_error!, style: TextStyle(color: cs.error)),
            ),
          if (info != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Offline gespeichert am ${fmtDate(DateTime.parse(info['fetchedAt'] as String))}',
                style: t.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            ),
          if (wiki != null) ...[
            const SectionTitle('Wikipedia', padding: EdgeInsets.fromLTRB(4, 20, 4, 8)),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(wiki['title'] as String? ?? '', style: t.titleMedium),
                    if (wiki['description'] != null) Text(wiki['description'] as String, style: t.bodySmall),
                    const SizedBox(height: 8),
                    Text(wiki['extract'] as String? ?? ''),
                    TextButton.icon(
                      onPressed: () =>
                          launchUrl(Uri.parse(wiki['url'] as String), mode: LaunchMode.externalApplication),
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                      label: const Text('Ganzen Artikel öffnen'),
                    ),
                  ],
                ),
              ),
            ).animate().fadeIn().slideY(begin: .05),
          ],
          if (fda != null) ...[
            SectionTitle('US-Beipackzettel (openFDA, englisch)', padding: const EdgeInsets.fromLTRB(4, 20, 4, 8)),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final e in (fda['sections'] as Map<String, dynamic>).entries)
                    ExpansionTile(
                      title: Text(e.key, style: const TextStyle(fontWeight: FontWeight.w700)),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      children: [Text(e.value as String, style: t.bodySmall)],
                    ),
                ],
              ),
            ).animate().fadeIn(delay: 100.ms).slideY(begin: .05),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                'Hinweis: US-Zulassungstext. In Deutschland gilt die Packungsbeilage deines Präparats.',
                style: t.bodySmall?.copyWith(fontStyle: FontStyle.italic),
              ),
            ),
          ],
          const SectionTitle('Deutsche Gebrauchsinformation', padding: EdgeInsets.fromLTRB(4, 20, 4, 8)),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.download_rounded),
                  title: const Text('PDF von Link herunterladen'),
                  subtitle: const Text('Wird offline beim Medikament gespeichert'),
                  onTap: _loading ? null : _downloadPdf,
                ),
                ListTile(
                  leading: const Icon(Icons.upload_file_rounded),
                  title: const Text('PDF vom Handy wählen'),
                  onTap: () => attachLeaflet(context, m),
                ),
                _link(Icons.travel_explore_rounded, 'Beipackzettel im Web suchen', InfoService.webLeaflet(term)),
                _link(Icons.menu_book_rounded, 'Gelbe Liste', InfoService.gelbeListe(term)),
                _link(Icons.account_balance_rounded, 'PharmNet.Bund (BfArM)', InfoService.pharmnet()),
                _link(Icons.public_rounded, 'EMA (EU-zugelassene Arzneimittel)', InfoService.emaSearch(term)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Die Informationen stammen aus öffentlichen Quellen und ersetzen nicht die Beratung durch Arzt oder Apotheke.',
            style: t.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _link(IconData icon, String title, Uri uri) => ListTile(
    leading: Icon(icon),
    title: Text(title),
    trailing: const Icon(Icons.open_in_new_rounded, size: 18),
    onTap: () => launchUrl(uri, mode: LaunchMode.externalApplication),
  );
}
