import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../theme.dart';

/// Ein Schritt der geführten Tour. [tab] ist der Reiter, der dabei geöffnet wird.
class TourStep {
  const TourStep({
    required this.tab,
    required this.icon,
    required this.title,
    required this.text,
    this.highlightFab = false,
    this.highlightGear = false,
  });
  final int tab;

  /// Statt des Reiters den „+“-Knopf markieren; die Karte sitzt dann oben.
  final bool highlightFab;

  /// Das Zahnrad (Einstellungen) oben rechts markieren.
  final bool highlightGear;
  final IconData icon;
  final String title;
  final String text;
}

/// Die wichtigsten Funktionen von MyMedz in Reihenfolge der Reiter.
const tourSteps = <TourStep>[
  TourStep(
    tab: 0,
    icon: Icons.today_rounded,
    title: 'Heute',
    text:
        'Dein Tag als Blister: jedes Fach ist eine Einnahme, rot heißt „jetzt dran“. '
        'Fach antippen: genommen, andere Zeit, auslassen oder „Vergessen“. '
        'Schneller geht es per Gedrückthalten: Die Folie reißt, die Einnahme ist eingetragen.',
  ),
  TourStep(
    tab: 0,
    icon: Icons.add_circle_rounded,
    highlightFab: true,
    title: 'Medikament anlegen',
    text:
        'Über „+ Medikament“ legst du in fünf Schritten ein Medikament an: Name, Farbe und Label, '
        'Einnahmeplan (täglich, Wochentage, alle X Tage/Wochen/Monate/Stunden oder bei Bedarf) '
        'und optionale Extras wie Vorrat, Höchstdosis oder Ausschleichen.',
  ),
  TourStep(
    tab: 1,
    icon: Icons.grid_view_rounded,
    title: 'Pillenbox',
    text:
        'Deine Woche als Blister: jede Zeile ein Tag, jede Spalte eine Tageszeit. '
        'Die Pillen tragen den Farbcode deiner Medikamente. Fach antippen öffnet es – '
        'dort trägst du alles darin auf einmal ein; Gedrückthalten drückt das ganze Fach durch.',
  ),
  TourStep(
    tab: 2,
    icon: Icons.insights_rounded,
    title: 'Statistik',
    text:
        'Einnahmetreue, Serien, Kalender der letzten Wochen und wann am häufigsten etwas vergessen wird. '
        'Oben rechts erstellst du einen PDF-Bericht für Arzt oder Apotheke.',
  ),
  TourStep(
    tab: 3,
    icon: Icons.medication_rounded,
    title: 'Medz',
    text:
        'Alle Medikamente im Überblick. In der Detailansicht füllst du den Vorrat auf, rufst Infos und '
        'Beipackzettel ab, bearbeitest den Plan oder archivierst ein abgesetztes Medikament.',
  ),
  TourStep(
    tab: 0,
    icon: Icons.notifications_active_rounded,
    title: 'Erinnerungen & Vergessenes',
    text:
        'Zur Einnahmezeit kommt eine Benachrichtigung mit „Genommen“, „Später“ und „Überspringen“. '
        'Bleibt sie unbestätigt, fragt MyMedz nach. Unbestätigte Vorfälle sammelt die rote Karte '
        '„Vergessene Einnahmen“ auf dieser Seite – dort nachtragen oder bestätigen.',
  ),
  TourStep(
    tab: 0,
    icon: Icons.settings_rounded,
    highlightGear: true,
    title: 'Einstellungen',
    text:
        'Über das Zahnrad oben: Profile (z. B. für Kinder oder Eltern), App-Sperre per Fingerabdruck, '
        'Daten aufs neue Handy übertragen oder sichern, Hell/Dunkel, Homescreen-Widget und Update-Suche. '
        'Diese Tour kannst du dort jederzeit neu starten.',
  ),
];

/// Overlay der Tour: abgedunkelter Hintergrund, Markierung des Reiters, Erklärkarte.
class FeatureTourOverlay extends StatelessWidget {
  const FeatureTourOverlay({
    super.key,
    required this.step,
    required this.onNext,
    required this.onBack,
    required this.onClose,
    required this.navHeight,
  });

  final int step;
  final VoidCallback onNext;
  final VoidCallback onBack;
  final VoidCallback onClose;

  /// Höhe der Navigationsleiste (inkl. Systemleiste), damit die Karte darüber sitzt.
  final double navHeight;

  @override
  Widget build(BuildContext context) {
    final s = tourSteps[step];
    final last = step == tourSteps.length - 1;
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final mc = context.mc;
    final width = MediaQuery.sizeOf(context).width;
    final tabW = width / 4;

    return Stack(
      children: [
        // Hintergrund abdunkeln; Tippen daneben blättert nicht versehentlich weiter.
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {},
            child: ColoredBox(color: Colors.black.withValues(alpha: .55)),
          ),
        ),
        // Markierung des aktiven Reiters in der Navigationsleiste
        AnimatedPositioned(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
          left: s.highlightGear
              ? width - 62
              : s.highlightFab
              ? width - 175
              : tabW * s.tab + tabW / 2 - 34,
          top: s.highlightGear ? MediaQuery.paddingOf(context).top + 9 : null,
          bottom: s.highlightGear
              ? null
              : s.highlightFab
              ? navHeight + 6
              : navHeight - 70,
          child: IgnorePointer(
            child:
                AnimatedContainer(
                      duration: const Duration(milliseconds: 350),
                      width: s.highlightFab ? 162 : (s.highlightGear ? 60 : 68),
                      height: s.highlightFab ? 76 : (s.highlightGear ? 60 : 68),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(40),
                        border: Border.all(color: Theme.of(context).colorScheme.onSurface, width: 3),
                      ),
                    )
                    .animate(onPlay: (c) => c.repeat(reverse: true))
                    .scaleXY(begin: .92, end: 1.08, duration: 900.ms, curve: Curves.easeInOut),
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          top: s.highlightFab ? MediaQuery.paddingOf(context).top + 16 : null,
          bottom: s.highlightFab ? null : navHeight + 16,
          child: Material(
            color: mc.surface,
            elevation: 8,
            borderRadius: BorderRadius.circular(28),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (c, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position: Tween(begin: const Offset(.05, 0), end: Offset.zero).animate(a),
                    child: c,
                  ),
                ),
                child: Column(
                  key: ValueKey(step),
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(color: mc.sel, borderRadius: BorderRadius.circular(16)),
                          child: Icon(s.icon, color: Theme.of(context).colorScheme.onSurface),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Text(s.title, style: t.titleLarge)),
                        Text('${step + 1}/${tourSteps.length}', style: t.labelLarge?.copyWith(color: mc.muted)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(s.text, style: t.bodyMedium?.copyWith(height: 1.4)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (var i = 0; i < tourSteps.length; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            margin: const EdgeInsets.only(right: 4),
                            width: i == step ? 18 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: i == step ? cs.primary : mc.line,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        const Spacer(),
                        if (!last) TextButton(onPressed: onClose, child: const Text('Überspringen')),
                        if (step > 0) IconButton(onPressed: onBack, icon: const Icon(Icons.arrow_back_rounded)),
                        FilledButton(onPressed: last ? onClose : onNext, child: Text(last ? 'Los geht’s' : 'Weiter')),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
