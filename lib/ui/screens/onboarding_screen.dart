import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../services/notifications.dart';
import '../theme.dart';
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
      'Deine digitale Pillenbox',
      'Jedes Medikament bekommt eine Farbe und ein Label und landet in deiner Pillenbox.',
      null,
    ),
    (
      'Nie wieder vergessen',
      'Erinnerungen zur richtigen Zeit. Vergessene Einnahmen werden automatisch vermerkt.',
      Icons.notifications_active_rounded,
    ),
    (
      'Alles bleibt bei dir',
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
            const SizedBox(height: 16),
            const Wordmark(size: 22),
            Expanded(
              child: PageView(
                controller: _page,
                onPageChanged: (i) => setState(() => _index = i),
                children: [
                  for (final (i, p) in _pages.indexed) _IntroPage(title: p.$1, text: p.$2, icon: p.$3, seed: i),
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
                      color: i == _index ? cs.primary : context.mc.line,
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
  const _IntroPage({required this.title, required this.text, required this.icon, required this.seed});
  final String title;
  final String text;

  /// Symbol der Seite; null = Pillenbox-Illustration.
  final IconData? icon;
  final int seed;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _Illustration(
            icon: icon,
            seed: seed,
          ).animate().scale(begin: const Offset(.92, .92), duration: 500.ms, curve: Curves.easeOutBack),
          const SizedBox(height: 32),
          Text(
            title,
            textAlign: TextAlign.center,
            style: t.headlineMedium,
          ).animate().fadeIn(duration: 400.ms).slideY(begin: .2),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: t.bodyLarge?.copyWith(color: cs.onSurfaceVariant, height: 1.45),
          ).animate().fadeIn(delay: 150.ms, duration: 400.ms),
        ],
      ),
    );
  }
}

/// Runde Illustration: Mini-Pillenbox mit schwebender Kapsel oder ein Symbol.
class _Illustration extends StatelessWidget {
  const _Illustration({required this.icon, required this.seed});
  final IconData? icon;
  final int seed;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final mc = context.mc;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final rnd = math.Random(seed + 3);
    return SizedBox(
      width: 260,
      height: 260,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Container(
            decoration: BoxDecoration(shape: BoxShape.circle, color: cs.primaryContainer),
          ),
          if (icon == null) ...[
            Positioned(
              bottom: 52,
              child: Container(
                width: 200,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: mc.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: mc.cardBorder),
                  boxShadow: dark
                      ? null
                      : [
                          BoxShadow(
                            color: cs.primary.withValues(alpha: .18),
                            blurRadius: 28,
                            offset: const Offset(0, 12),
                          ),
                        ],
                ),
                child: Row(
                  children: [
                    for (final c in dayLidColors)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: Column(
                            children: [
                              Container(
                                height: 30,
                                decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(8)),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                height: 30,
                                decoration: BoxDecoration(
                                  color: c.withValues(alpha: dark ? .5 : .6),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const Positioned(top: 30, child: BrandMark(size: 96))
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .moveY(begin: -5, end: 5, duration: 1800.ms, curve: Curves.easeInOut),
          ] else ...[
            for (var i = 0; i < 4; i++)
              Positioned(
                left: 24 + rnd.nextDouble() * 190,
                top: 18 + rnd.nextDouble() * 200,
                child:
                    PillIcon(
                          color: Color(medColors[rnd.nextInt(medColors.length)]),
                          form: [MedForm.capsule, MedForm.tablet, MedForm.oval][i % 3],
                          size: 26 + rnd.nextDouble() * 14,
                        )
                        .animate(onPlay: (c) => c.repeat(reverse: true))
                        .moveY(begin: -5, end: 5, duration: (1500 + i * 230).ms, curve: Curves.easeInOut),
              ),
            Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(color: cs.primary, shape: BoxShape.circle),
              child: Icon(icon, size: 52, color: cs.onPrimary),
            ),
          ],
        ],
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
          Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(color: cs.primaryContainer, shape: BoxShape.circle),
            child: Icon(Icons.waving_hand_rounded, size: 50, color: cs.onPrimaryContainer),
          ),
          const SizedBox(height: 24),
          Text('Wie heißt du?', style: t.headlineMedium),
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
