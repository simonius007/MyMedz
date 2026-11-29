import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart'
    show
        BuildContext,
        Navigator,
        MaterialPageRoute,
        Scaffold,
        AppBar,
        Text,
        showModalBottomSheet,
        SafeArea,
        Padding,
        EdgeInsets,
        Column,
        MainAxisSize,
        CrossAxisAlignment,
        ListTile,
        Icon,
        Icons,
        Theme;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import '../logic/format.dart';
import '../logic/schedule_engine.dart';
import '../logic/stats.dart';
import '../models/models.dart';
import '../ui/theme.dart' show appVersion;
import 'app_state.dart';

Future<void> showReportDialog(BuildContext context) async {
  final days = await showModalBottomSheet<int>(
    context: context,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 16, bottom: 8),
              child: Text('PDF-Bericht', style: Theme.of(c).textTheme.titleLarge),
            ),
            for (final d in [14, 30, 90, 180])
              ListTile(
                leading: const Icon(Icons.date_range_rounded),
                title: Text('Letzte $d Tage'),
                onTap: () => Navigator.pop(c, d),
              ),
          ],
        ),
      ),
    ),
  );
  if (days == null || !context.mounted) return;
  final state = context.read<AppState>();
  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('Bericht')),
        body: PdfPreview(
          build: (_) => buildReport(state, days),
          canChangeOrientation: false,
          canChangePageFormat: false,
          canDebug: false,
          pdfFileName: 'MyMedz-Bericht-${state.profile?.name ?? ''}.pdf',
        ),
      ),
    ),
  );
}

PdfColor _pc(int argb) => PdfColor.fromInt(argb);

Future<Uint8List> buildReport(AppState state, int dayCount) async {
  pw.ThemeData theme;
  try {
    theme = pw.ThemeData.withFont(
      base: await PdfGoogleFonts.plusJakartaSansRegular().timeout(const Duration(seconds: 8)),
      bold: await PdfGoogleFonts.plusJakartaSansBold().timeout(const Duration(seconds: 8)),
    );
  } catch (_) {
    theme = pw.ThemeData.base(); // offline: Standardschrift
  }

  final now = DateTime.now();
  final profile = state.profile!;
  final meds = state.allMeds;
  final stats = Stats.compute(meds: meds, allLogs: state.logs, now: now, dayCount: dayCount);
  final from = stats.days.first.day;
  final missed =
      state.logs
          .where((l) => l.status == LogStatus.missed && l.scheduledAt != null && !l.scheduledAt!.isBefore(from))
          .toList()
        ..sort((a, b) => b.scheduledAt!.compareTo(a.scheduledAt!));
  final prn = state.logs.where((l) => l.scheduledAt == null && l.takenAt != null && !l.takenAt!.isBefore(from)).toList()
    ..sort((a, b) => b.takenAt!.compareTo(a.takenAt!));

  const primary = PdfColor.fromInt(0xFF6750F5);
  const ok = PdfColor.fromInt(0xFF12B76A);
  const bad = PdfColor.fromInt(0xFFE5484D);
  const muted = PdfColor.fromInt(0xFF6B6880);
  const light = PdfColor.fromInt(0xFFF3F1FA);

  final doc = pw.Document(theme: theme, title: 'MyMedz Bericht', author: 'MyMedz');
  Medication? med(String id) => meds.where((m) => m.id == id).firstOrNull;
  String pct(double? v) => v == null ? '–' : '${(v * 100).round()} %';

  pw.Widget kpi(String value, String label, PdfColor c) => pw.Expanded(
    child: pw.Container(
      margin: const pw.EdgeInsets.symmetric(horizontal: 4),
      padding: const pw.EdgeInsets.symmetric(vertical: 10),
      decoration: pw.BoxDecoration(color: light, borderRadius: pw.BorderRadius.circular(10)),
      child: pw.Column(
        children: [
          pw.Text(
            value,
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: c),
          ),
          pw.Text(label, style: const pw.TextStyle(fontSize: 8, color: muted)),
        ],
      ),
    ),
  );

  pw.Widget section(String title) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 18, bottom: 8),
    child: pw.Text(
      title,
      style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: primary),
    ),
  );

  final maxDay = math.max(1, stats.days.fold<int>(0, (a, d) => math.max(a, d.total)));

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(36, 36, 36, 40),
      header: (ctx) => ctx.pageNumber == 1
          ? pw.Container(
              padding: const pw.EdgeInsets.all(18),
              margin: const pw.EdgeInsets.only(bottom: 12),
              decoration: pw.BoxDecoration(
                gradient: const pw.LinearGradient(colors: [PdfColor.fromInt(0xFF4F3BD9), PdfColor.fromInt(0xFF9D5CF0)]),
                borderRadius: pw.BorderRadius.circular(14),
              ),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'Medikamenten-Bericht',
                          style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(profile.name, style: const pw.TextStyle(fontSize: 12, color: PdfColors.white)),
                      ],
                    ),
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text('Zeitraum', style: const pw.TextStyle(fontSize: 8, color: PdfColors.white)),
                      pw.Text(
                        '${fmtDate(from)} – ${fmtDate(now)}',
                        style: pw.TextStyle(fontSize: 10, color: PdfColors.white, fontWeight: pw.FontWeight.bold),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'erstellt ${fmtDate(now)}, ${fmtTime(now)}',
                        style: const pw.TextStyle(fontSize: 8, color: PdfColors.white),
                      ),
                    ],
                  ),
                ],
              ),
            )
          : pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 10),
              child: pw.Text(
                'Medikamenten-Bericht · ${profile.name}',
                style: const pw.TextStyle(fontSize: 8, color: muted),
              ),
            ),
      footer: (ctx) => pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Erstellt mit MyMedz $appVersion · Angaben ohne Gewähr',
            style: const pw.TextStyle(fontSize: 7, color: muted),
          ),
          pw.Text(
            'Seite ${ctx.pageNumber} von ${ctx.pagesCount}',
            style: const pw.TextStyle(fontSize: 7, color: muted),
          ),
        ],
      ),
      build: (ctx) => [
        pw.Row(
          children: [
            kpi(pct(stats.adherence), 'Einnahmetreue', stats.adherence == null || stats.adherence! >= .9 ? ok : bad),
            kpi('${stats.taken}', 'genommen', ok),
            kpi('${stats.missed}', 'vergessen', bad),
            kpi('${stats.skipped}', 'ausgelassen', muted),
            kpi('${stats.streak}', 'Tage-Serie', primary),
          ],
        ),
        section('Aktuelle Medikation'),
        pw.TableHelper.fromTextArray(
          border: const pw.TableBorder(horizontalInside: pw.BorderSide(color: PdfColor.fromInt(0xFFE4E1F0), width: .6)),
          headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
          headerDecoration: const pw.BoxDecoration(color: primary),
          cellStyle: const pw.TextStyle(fontSize: 9),
          oddRowDecoration: const pw.BoxDecoration(color: light),
          cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
          columnWidths: {
            0: const pw.FlexColumnWidth(2.2),
            1: const pw.FlexColumnWidth(1.2),
            2: const pw.FlexColumnWidth(3),
            3: const pw.FlexColumnWidth(1.3),
            4: const pw.FlexColumnWidth(1.5),
          },
          headers: ['Medikament', 'Stärke', 'Einnahmeplan', 'Dosis', 'Wofür'],
          data: [
            for (final m in meds.where((m) => !m.archived))
              [
                m.name,
                m.strength ?? '',
                scheduleSummary(m.schedule) +
                    (ScheduleEngine.effectiveEnd(m.schedule) == null
                        ? ''
                        : ' (bis ${fmtDateShort(ScheduleEngine.effectiveEnd(m.schedule)!)})'),
                '${fmtNum(m.schedule.dose)} ${m.unit}',
                m.label ?? '',
              ],
          ],
        ),
        section('Einnahmetreue pro Medikament'),
        for (final s in stats.perMed)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 6),
            child: pw.Row(
              children: [
                pw.Container(
                  width: 10,
                  height: 10,
                  decoration: pw.BoxDecoration(color: _pc(s.med.colorValue), shape: pw.BoxShape.circle),
                ),
                pw.SizedBox(width: 6),
                pw.SizedBox(width: 120, child: pw.Text(s.med.name, style: const pw.TextStyle(fontSize: 9))),
                pw.Expanded(
                  child: pw.Stack(
                    children: [
                      pw.Container(
                        height: 9,
                        decoration: pw.BoxDecoration(color: light, borderRadius: pw.BorderRadius.circular(4)),
                      ),
                      if ((s.adherence ?? 0) > 0)
                        pw.LayoutBuilder(
                          builder: (c, constraints) => pw.Container(
                            width: constraints!.maxWidth * s.adherence!,
                            height: 9,
                            decoration: pw.BoxDecoration(
                              color: _pc(s.med.colorValue),
                              borderRadius: pw.BorderRadius.circular(4),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                pw.SizedBox(
                  width: 150,
                  child: pw.Text(
                    s.adherence == null
                        ? '  ${s.asNeeded}x bei Bedarf'
                        : '  ${pct(s.adherence)}  (${s.taken}/${s.total}${s.asNeeded > 0 ? ', ${s.asNeeded}x Bedarf' : ''})',
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                ),
              ],
            ),
          ),
        section('Tagesverlauf'),
        pw.Container(
          height: 90,
          padding: const pw.EdgeInsets.all(8),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: light, width: 1.5),
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              for (final d in stats.days)
                pw.Expanded(
                  child: pw.Padding(
                    padding: pw.EdgeInsets.symmetric(horizontal: stats.days.length > 60 ? 0.3 : 1),
                    child: pw.Column(
                      mainAxisAlignment: pw.MainAxisAlignment.end,
                      children: [
                        if (d.skipped > 0) pw.Container(height: 70.0 * d.skipped / maxDay, color: PdfColors.grey400),
                        if (d.missed > 0) pw.Container(height: 70.0 * d.missed / maxDay, color: bad),
                        if (d.taken > 0) pw.Container(height: 70.0 * d.taken / maxDay, color: ok),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(fmtDateShort(from), style: const pw.TextStyle(fontSize: 7, color: muted)),
            pw.Text(
              'grün = genommen · rot = vergessen · grau = ausgelassen',
              style: const pw.TextStyle(fontSize: 7, color: muted),
            ),
            pw.Text(fmtDateShort(now), style: const pw.TextStyle(fontSize: 7, color: muted)),
          ],
        ),
        section('Vergessene Einnahmen (${missed.length})'),
        if (missed.isEmpty) pw.Text('Keine – sehr gut!', style: const pw.TextStyle(fontSize: 9)),
        if (missed.isNotEmpty)
          pw.TableHelper.fromTextArray(
            border: const pw.TableBorder(
              horizontalInside: pw.BorderSide(color: PdfColor.fromInt(0xFFE4E1F0), width: .6),
            ),
            headerStyle: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
            headerDecoration: const pw.BoxDecoration(color: light),
            cellStyle: const pw.TextStyle(fontSize: 8.5),
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            headers: ['Datum', 'Uhrzeit', 'Medikament', 'Dosis', 'Notiz'],
            data: [
              for (final l in missed.take(150))
                [
                  fmtDate(l.scheduledAt!),
                  fmtTime(l.scheduledAt!),
                  med(l.medicationId)?.name ?? '?',
                  med(l.medicationId) == null ? fmtNum(l.dose) : doseText(med(l.medicationId)!, l.dose),
                  l.note ?? '',
                ],
            ],
          ),
        if (prn.isNotEmpty) ...[
          section('Bedarfsmedikation (${prn.length} Einnahmen)'),
          pw.TableHelper.fromTextArray(
            border: const pw.TableBorder(
              horizontalInside: pw.BorderSide(color: PdfColor.fromInt(0xFFE4E1F0), width: .6),
            ),
            headerStyle: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
            headerDecoration: const pw.BoxDecoration(color: light),
            cellStyle: const pw.TextStyle(fontSize: 8.5),
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            headers: ['Datum', 'Uhrzeit', 'Medikament', 'Dosis', 'Notiz'],
            data: [
              for (final l in prn.take(150))
                [
                  fmtDate(l.takenAt!),
                  fmtTime(l.takenAt!),
                  med(l.medicationId)?.name ?? '?',
                  med(l.medicationId) == null ? fmtNum(l.dose) : doseText(med(l.medicationId)!, l.dose),
                  l.note ?? '',
                ],
            ],
          ),
        ],
        if (meds.any((m) => m.archived)) ...[
          section('Abgesetzte Medikamente'),
          pw.Text(meds.where((m) => m.archived).map((m) => m.name).join(', '), style: const pw.TextStyle(fontSize: 9)),
        ],
      ],
    ),
  );
  return doc.save();
}
