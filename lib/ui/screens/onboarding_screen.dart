import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../services/notifications.dart';
import '../theme.dart';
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
      'Jedes Medikament bekommt eine Farbe und ein Label und landet in deiner 3D-Pillenbox.',
      '💊',
    ),
    ('Nie wieder vergessen', 'Erinnerungen zur richtigen Zeit. Vergessene Einnahmen werden automatisch vermerkt.', '⏰'),
    ('Alles bleibt bei dir', 'Deine Daten liegen nur auf diesem Handy und lassen sich verschlüsselt übertragen.', '🔒'),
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
    final t = Theme.of(context).textTheme;
    final last = _index == _pages.length;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF4F3BD9), Color(0xFF8E5CF7), Color(0xFFDA62C4)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 16),
              Text(
                'MyMedz',
                style: t.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
              ),
              Expanded(
                child: PageView(
                  controller: _page,
                  onPageChanged: (i) => setState(() => _index = i),
                  children: [
                    for (final (i, p) in _pages.indexed) _IntroPage(title: p.$1, text: p.$2, emoji: p.$3, seed: i),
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
                      margin: const EdgeInsets.all(4),
                      width: i == _index ? 26 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: i == _index ? 1 : .4),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: seedColor),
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
      ),
    );
  }
}

class _IntroPage extends StatelessWidget {
  const _IntroPage({required this.title, required this.text, required this.emoji, required this.seed});
  final String title;
  final String text;
  final String emoji;
  final int seed;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final rnd = math.Random(seed + 3);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            height: 220,
            width: double.infinity,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                for (var i = 0; i < 6; i++)
                  Positioned(
                    left: 20 + rnd.nextDouble() * 220,
                    top: rnd.nextDouble() * 180,
                    child:
                        PillIcon(
                              color: Color(medColors[rnd.nextInt(medColors.length)]),
                              form: [MedForm.capsule, MedForm.tablet, MedForm.oval][i % 3],
                              size: 34 + rnd.nextDouble() * 20,
                            )
                            .animate(onPlay: (c) => c.repeat(reverse: true))
                            .moveY(begin: -6, end: 6, duration: (1400 + i * 230).ms, curve: Curves.easeInOut)
                            .rotate(begin: -.03, end: .03, duration: (1700 + i * 190).ms),
                  ),
                Text(
                  emoji,
                  style: const TextStyle(fontSize: 88),
                ).animate().scale(duration: 600.ms, curve: Curves.elasticOut),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            title,
            textAlign: TextAlign.center,
            style: t.headlineMedium?.copyWith(color: Colors.white),
          ).animate().fadeIn(duration: 400.ms).slideY(begin: .2),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: t.bodyLarge?.copyWith(color: Colors.white70),
          ).animate().fadeIn(delay: 150.ms, duration: 400.ms),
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('👋', style: TextStyle(fontSize: 72)),
          const SizedBox(height: 16),
          Text('Wie heißt du?', style: t.headlineMedium?.copyWith(color: Colors.white)),
          const SizedBox(height: 8),
          Text(
            'Später kannst du weitere Profile anlegen, z. B. für Kinder oder Eltern.',
            textAlign: TextAlign.center,
            style: t.bodyMedium?.copyWith(color: Colors.white70),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: controller,
            textCapitalization: TextCapitalization.words,
            style: const TextStyle(color: Color(0xFF1F1D2B), fontSize: 18),
            decoration: const InputDecoration(
              hintText: 'Dein Name (optional)',
              filled: true,
              fillColor: Colors.white,
              hintStyle: TextStyle(color: Color(0xFF8A879A)),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Im nächsten Schritt fragt Android nach der Erlaubnis für Benachrichtigungen und Wecker. '
            'Bitte erlaube beides, damit Erinnerungen pünktlich kommen.',
            textAlign: TextAlign.center,
            style: t.bodySmall?.copyWith(color: Colors.white70),
          ),
        ],
      ),
    );
  }
}
