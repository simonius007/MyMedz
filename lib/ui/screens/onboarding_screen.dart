import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../services/notifications.dart';
import '../theme.dart';
import '../widgets/blister.dart';
import '../widgets/common.dart';
import '../widgets/pill.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _page = PageController();
  final _name = TextEditingController();
  int _index = 0;

  static const _pages = [
    (
      'Dein Tag als Blister.',
      'Jede Einnahme ist ein Fach. Halte es kurz gedrückt – die Folie reißt, und die Einnahme ist erledigt. '
          'Rot siehst du nur, wenn etwas zu tun ist.',
      null,
    ),
    (
      'Nie wieder vergessen.',
      'Erinnerungen zur richtigen Zeit. Vergessene Einnahmen werden automatisch vermerkt.',
      Icons.notifications_active_rounded,
    ),
    (
      'Alles bleibt bei dir.',
      'Deine Daten liegen nur auf diesem Handy und lassen sich verschlüsselt übertragen.',
      Icons.lock_rounded,
    ),
  ];

  Future<void> _finish() async {
    final state = context.read<AppState>();
    final name = _name.text.trim();
    if (name.isNotEmpty && state.profile != null) {
      await state.saveProfile(state.profile!.copyWith(name: name));
    }
    await Notifications.instance.requestPermissions();
    if (!await Notifications.instance.canExact()) {
      await Notifications.instance.requestExact();
    }
    state.updateSettings((s) => s.onboarded = true);
  }

  @override
  Widget build(BuildContext context) {
    final last = _index == _pages.length;
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 12, 0),
              child: Row(
                children: [
                  const Wordmark(size: 22),
                  const Spacer(),
                  if (!last)
                    TextButton(
                      onPressed: () => _page.animateToPage(
                        _pages.length,
                        duration: const Duration(milliseconds: 400),
                        curve: Curves.easeOutCubic,
                      ),
                      child: Text('Überspringen', style: TextStyle(color: context.mc.muted)),
                    ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _page,
                onPageChanged: (i) => setState(() => _index = i),
                children: [
                  for (final (i, p) in _pages.indexed)
                    _IntroPage(title: p.$1, text: p.$2, icon: p.$3, step: i + 1, steps: _pages.length + 1),
                  _NamePage(controller: _name),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i <= _pages.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOutCubic,
                    margin: const EdgeInsets.all(3),
                    width: i == _index ? 28 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _index ? cs.onSurface : context.mc.line,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                  onPressed: last
                      ? _finish
                      : () => _page.nextPage(duration: const Duration(milliseconds: 400), curve: Curves.easeOutCubic),
                  child: Text(last ? 'Los geht\'s' : 'Weiter'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IntroPage extends StatelessWidget {
  const _IntroPage({
    required this.title,
    required this.text,
    required this.icon,
    required this.step,
    required this.steps,
  });
  final String title;
  final String text;

  /// Symbol der Seite; null = Blister-Illustration.
  final IconData? icon;
  final int step, steps;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: _Illustration(icon: icon)
                .animate()
                .fadeIn(duration: 400.ms)
                .scale(begin: const Offset(.95, .95), duration: 500.ms, curve: Curves.easeOutBack),
          ),
          const SizedBox(height: 32),
          Text('SCHRITT $step VON $steps', style: printLabel(context)),
          const SizedBox(height: 6),
          Text(
            title,
            style: displayFont(TextStyle(fontSize: 34, height: 1.08, letterSpacing: -1.3, color: cs.onSurface)),
          ).animate().fadeIn(duration: 400.ms).slideY(begin: .2),
          const SizedBox(height: 12),
          Text(
            text,
            style: t.bodyLarge?.copyWith(color: cs.onSurfaceVariant, height: 1.5),
          ).animate().fadeIn(delay: 150.ms, duration: 400.ms),
        ],
      ),
    );
  }
}

/// Illustration: Tagesstreifen als Blister oder ein Symbol im Näpfchen.
class _Illustration extends StatelessWidget {
  const _Illustration({required this.icon});
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (icon != null) {
      return FoilPanel(
        radius: 36,
        padding: const EdgeInsets.all(26),
        child: Container(
          width: 140,
          height: 140,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(center: const Alignment(-.32, -.44), colors: [context.mc.cupHi, context.mc.cupLo]),
            boxShadow: context.mc.cupShadow,
          ),
          child: Icon(icon, size: 56, color: cs.onSurface),
        ),
      );
    }
    const cells = [
      (CupState.taken, Color(0xFFF4F1E8), MedForm.tablet),
      (CupState.taken, Color(0xFFFF9F8A), MedForm.oval),
      (CupState.due, Colors.white, MedForm.oval),
      (CupState.open, Colors.white, MedForm.oval),
      (CupState.open, Color(0xFFF5CF5E), MedForm.tablet),
      (CupState.open, Color(0xFFE8613A), MedForm.capsule),
    ];
    return FoilPanel(
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
      child: SizedBox(
        width: 300,
        child: BlisterGrid(
          children: [
            for (final (st, c, f) in cells)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Center(
                  child: BlisterCup(
                    state: st,
                    size: 70,
                    pill: PillIcon(color: c, form: f, size: 40),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NamePage extends StatelessWidget {
  const _NamePage({required this.controller});
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      child: Column(
        children: [
          const _Illustration(icon: Icons.waving_hand_outlined),
          const SizedBox(height: 24),
          Text('Wie heißt du?', style: displayFont(TextStyle(fontSize: 34, letterSpacing: -1.3, color: cs.onSurface))),
          const SizedBox(height: 8),
          Text(
            'Später kannst du weitere Profile anlegen, z. B. für Kinder oder Eltern.',
            textAlign: TextAlign.center,
            style: t.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: controller,
            textCapitalization: TextCapitalization.words,
            style: const TextStyle(fontSize: 18),
            decoration: const InputDecoration(hintText: 'Dein Name (optional)'),
          ),
          const SizedBox(height: 16),
          Text(
            'Im nächsten Schritt fragt Android nach der Erlaubnis für Benachrichtigungen und Wecker. '
            'Bitte erlaube beides, damit Erinnerungen pünktlich kommen.',
            textAlign: TextAlign.center,
            style: t.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
