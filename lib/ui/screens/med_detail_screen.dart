import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import '../../logic/format.dart';
import '../../logic/schedule_engine.dart';
import '../../models/models.dart';
import '../../services/app_state.dart';
import '../sheets/dose_sheet.dart';
import '../theme.dart';
import '../widgets/blister.dart';
import '../widgets/common.dart';
import '../widgets/pill.dart';
import 'med_editor_screen.dart';
import 'med_info_screen.dart';
import 'today_screen.dart';

class MedDetailScreen extends StatelessWidget {
  const MedDetailScreen({super.key, required this.medId});
  final String medId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final m = state.medById(medId);
    if (m == null) return const Scaffold();
    final cs = Theme.of(context).colorScheme;
    final logs = state.logsOf(m.id);
    final taken = logs.where((l) => l.status == LogStatus.taken).length;
    final missed = logs.where((l) => l.status == LogStatus.missed).length;
    final adherence = taken + missed == 0 ? null : taken / (taken + missed);
    final daysLeft = ScheduleEngine.stockDaysLeft(m, DateTime.now());
    final next = ScheduleEngine.occurrences(
      m,
      DateTime.now(),
      DateTime.now().add(const Duration(days: 400)),
    ).take(1).firstOrNull;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            actions: [
              IconButton(
                tooltip: 'Bearbeiten',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MedEditorScreen(med: m))),
              ),
              PopupMenuButton<String>(
                onSelected: (v) async {
                  if (v == 'archive') {
                    await state.saveMedication(m.copyWith(archived: !m.archived, trackFrom: DateTime.now()));
                  } else if (v == 'delete') {
                    final ok = await confirmDialog(
                      context,
                      title: '${m.name} löschen?',
                      text:
                          'Das Medikament und alle Einträge werden dauerhaft gelöscht. '
                          'Tipp: Archivieren behält die Historie.',
                      ok: 'Löschen',
                      danger: true,
                    );
                    if (ok && context.mounted) {
                      Navigator.pop(context);
                      await state.deleteMedication(m);
                    }
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'archive',
                    child: Text(m.archived ? 'Wieder aktivieren' : 'Archivieren (abgesetzt)'),
                  ),
                  const PopupMenuItem(value: 'delete', child: Text('Löschen')),
                ],
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Row(
                children: [
                  Hero(
                    tag: 'pill-${m.id}',
                    child: BlisterCup(
                      state: CupState.open,
                      size: 88,
                      pill: PillIcon(color: m.color, form: m.form, size: 54),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m.name,
                          style: displayFont(
                            TextStyle(fontSize: 32, height: 1.05, letterSpacing: -1.2, color: cs.onSurface),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          [
                            if (m.strength?.isNotEmpty ?? false) m.strength!,
                            m.form.label,
                            if (m.ingredient?.isNotEmpty ?? false) m.ingredient!,
                            if (m.label?.isNotEmpty ?? false) m.label!,
                            if (m.archived) 'archiviert',
                          ].join(' · ').toUpperCase(),
                          style: monoFont(TextStyle(fontSize: 11.5, height: 1.4, color: context.mc.muted)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverList.list(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Row(
                  children: [
                    _stat(context, adherence == null ? '–' : '${(adherence * 100).round()} %', 'Treue', cs.onSurface),
                    const SizedBox(width: 8),
                    _stat(context, '$taken', 'Genommen', cs.onSurface),
                    const SizedBox(width: 8),
                    _stat(context, '$missed', 'Vergessen', missed > 0 ? context.mc.acc : cs.onSurface),
                  ],
                ),
              ),
              if (m.isAsNeeded)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: FilledButton.icon(
                    onPressed: () => showAsNeededSheet(context, m),
                    icon: const Icon(Icons.add_task_rounded),
                    label: const Text('Einnahme eintragen'),
                  ),
                ),
              const SectionTitle('Einnahmeplan'),
              _card(context, [
                ListTile(leading: const Icon(Icons.event_repeat_rounded), title: Text(scheduleSummary(m.schedule))),
                if (!m.isAsNeeded)
                  ListTile(
                    leading: const Icon(Icons.date_range_rounded),
                    title: Text('Ab ${fmtDate(m.schedule.start)}'),
                    subtitle: ScheduleEngine.effectiveEnd(m.schedule) == null
                        ? const Text('dauerhaft')
                        : Text('bis ${fmtDate(ScheduleEngine.effectiveEnd(m.schedule)!)}'),
                  ),
                if (next != null)
                  ListTile(
                    leading: const Icon(Icons.alarm_rounded),
                    title: Text('Nächste: ${fmtDayHeader(next.at)}, ${fmtTime(next.at)}'),
                    subtitle: Text(doseText(m, next.dose)),
                  ),
                if (m.schedule.hasTaper)
                  ListTile(
                    leading: const Icon(Icons.trending_down_rounded),
                    title: const Text('Ausschleichen'),
                    subtitle: Text(m.schedule.taper.map((s) => '${s.days} Tg. × ${fmtNum(s.dose)}').join('  →  ')),
                  ),
                if (m.notes?.isNotEmpty ?? false)
                  ListTile(leading: const Icon(Icons.sticky_note_2_rounded), title: Text(m.notes!)),
              ]),
              if (m.stock != null ||
                  m.maxDailyDose != null ||
                  m.maxPeriodDose != null ||
                  m.minHoursBetween != null) ...[
                const SectionTitle('Vorrat & Grenzen'),
                if (m.stock != null && m.stock! > 0)
                  FoilPanel(
                    margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    padding: const EdgeInsets.all(12),
                    radius: 18,
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      alignment: WrapAlignment.center,
                      children: [
                        for (var i = 0; i < (m.stock!.ceil() > 30 ? 30 : m.stock!.ceil()); i++)
                          BlisterCup(
                            state: CupState.open,
                            size: 22,
                            pill: PillIcon(color: m.color, form: m.form, size: 13),
                          ),
                        if (m.stock!.ceil() > 30)
                          Padding(
                            padding: const EdgeInsets.only(top: 4, left: 4),
                            child: Text(
                              '+${m.stock!.ceil() - 30}',
                              style: monoFont(const TextStyle(fontWeight: FontWeight.w700)),
                            ),
                          ),
                      ],
                    ),
                  ),
                _card(context, [
                  if (m.stock != null)
                    ListTile(
                      leading: Icon(Icons.inventory_2_outlined, color: m.needsRefill ? context.mc.acc : null),
                      title: Text('${fmtNum(m.stock!)} ${m.unit} vorrätig'),
                      subtitle: Text(
                        [
                          if (daysLeft != null) 'reicht ca. $daysLeft Tage',
                          if (m.refillThreshold != null) 'Erinnerung ab ${fmtNum(m.refillThreshold!)}',
                        ].join(' · '),
                      ),
                      trailing: OutlinedButton(
                        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 14)),
                        onPressed: () => refillDialog(context, state, m),
                        child: const Text('Nachfüllen'),
                      ),
                    ),
                  if (m.maxDailyDose != null)
                    ListTile(
                      leading: const Icon(Icons.speed_rounded),
                      title: Text('Max. ${fmtNum(m.maxDailyDose!)} ${m.unit} pro Tag'),
                    ),
                  if (m.maxPeriodDose != null)
                    ListTile(
                      leading: const Icon(Icons.date_range_rounded),
                      title: Text('Max. ${fmtNum(m.maxPeriodDose!)} ${m.unit} in ${m.maxPeriodDays} Tagen'),
                    ),
                  if (m.minHoursBetween != null)
                    ListTile(
                      leading: const Icon(Icons.hourglass_bottom_rounded),
                      title: Text('Mindestens ${fmtNum(m.minHoursBetween!)} h Abstand'),
                    ),
                ]),
              ],
              const SectionTitle('Infos & Beipackzettel'),
              _card(context, [
                ListTile(
                  leading: const Icon(Icons.travel_explore_rounded),
                  title: const Text('Infos zum Medikament abrufen'),
                  subtitle: const Text('Wikipedia, openFDA, EMA, BfArM'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MedInfoScreen(medId: m.id))),
                ),
                ListTile(
                  leading: const Icon(Icons.picture_as_pdf_rounded),
                  title: Text(m.leafletPath == null ? 'Beipackzettel-PDF hinzufügen' : 'Beipackzettel öffnen'),
                  subtitle: m.leafletPath == null
                      ? const Text('PDF wird lokal gespeichert und ist offline verfügbar')
                      : Text(p.basename(m.leafletPath!)),
                  trailing: m.leafletPath == null
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.delete_outline_rounded),
                          onPressed: () async {
                            try {
                              await File(m.leafletPath!).delete();
                            } catch (_) {}
                            await state.saveMedication(m.copyWith(clearLeaflet: true));
                          },
                        ),
                  onTap: () => m.leafletPath == null ? attachLeaflet(context, m) : openLeaflet(context, m),
                ),
              ]),
              const SectionTitle('Verlauf'),
              if (logs.isEmpty)
                const Padding(padding: EdgeInsets.symmetric(horizontal: 20), child: Text('Noch keine Einträge.')),
              for (final (i, l) in logs.take(40).indexed)
                ListTile(
                  dense: true,
                  leading: BlisterCup(
                    size: 26,
                    state: switch (l.status) {
                      LogStatus.taken => CupState.taken,
                      LogStatus.skipped => CupState.skipped,
                      LogStatus.missed => CupState.missed,
                    },
                    pill: PillIcon(color: m.color, form: m.form, size: 15),
                  ),
                  title: Text('${l.status.label} · ${doseText(m, l.dose)}'),
                  subtitle: Text(
                    [
                      if (l.scheduledAt != null) 'geplant ${fmtDateShort(l.scheduledAt!)} ${fmtTime(l.scheduledAt!)}',
                      if (l.takenAt != null) 'genommen ${fmtDateShort(l.takenAt!)} ${fmtTime(l.takenAt!)}',
                      if (l.note?.isNotEmpty ?? false) l.note!,
                    ].join(' · '),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.undo_rounded, size: 20),
                    tooltip: 'Eintrag entfernen',
                    onPressed: () => state.undo(l),
                  ),
                ).animate().fadeIn(delay: (20 * i).ms),
              const SizedBox(height: 40),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stat(BuildContext context, String value, String label, Color c) => Expanded(
    child: SurfaceCard(
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: displayFont(TextStyle(fontSize: 22, color: c))),
          Text(label, style: TextStyle(fontSize: 12, color: context.mc.muted)),
        ],
      ),
    ),
  );

  Widget _card(BuildContext context, List<Widget> children) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(children: children),
      ),
    ),
  );
}

Future<void> attachLeaflet(BuildContext context, Medication m, {List<int>? bytes, String? name}) async {
  final state = context.read<AppState>();
  List<int>? data = bytes;
  var fileName = name ?? 'beipackzettel.pdf';
  if (data == null) {
    final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['pdf']);
    if (files.isEmpty) return;
    final f = files.first;
    data = await f.xFile.readAsBytes();
    fileName = f.name;
  }
  final dir = Directory(p.join((await getApplicationDocumentsDirectory()).path, 'leaflets'));
  await dir.create(recursive: true);
  final file = File(p.join(dir.path, '${m.id}_$fileName'));
  await file.writeAsBytes(data);
  await state.saveMedication(m.copyWith(leafletPath: file.path));
  if (context.mounted) toast(context, 'Beipackzettel gespeichert');
}

Future<void> openLeaflet(BuildContext context, Medication m) async {
  final f = File(m.leafletPath!);
  if (!await f.exists()) {
    if (context.mounted) toast(context, 'Datei nicht gefunden', icon: Icons.error_rounded);
    return;
  }
  final bytes = await f.readAsBytes();
  if (!context.mounted) return;
  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: AppBar(title: Text('Beipackzettel ${m.name}')),
        body: PdfPreview(
          build: (_) async => bytes,
          canChangeOrientation: false,
          canChangePageFormat: false,
          canDebug: false,
          pdfFileName: p.basename(m.leafletPath!),
        ),
      ),
    ),
  );
}
