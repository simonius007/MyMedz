import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:local_auth/local_auth.dart';
import 'package:provider/provider.dart';

import '../../services/app_state.dart';
import '../theme.dart';

/// Sperrbildschirm – Entsperren per Fingerabdruck/Gesicht oder Geräte-PIN.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _auth());
  }

  Future<void> _auth() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final ok = await LocalAuthentication().authenticate(
        localizedReason: 'MyMedz entsperren',
        persistAcrossBackgrounding: true,
      );
      if (ok && mounted) context.read<AppState>().unlock();
    } catch (e) {
      _error = 'Entsperren nicht möglich. Ist eine Displaysperre eingerichtet?';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Material(
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF4F3BD9), Color(0xFF8E5CF7), Color(0xFFDA62C4)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: .15)),
                      child: const Icon(Icons.fingerprint_rounded, size: 64, color: Colors.white),
                    )
                    .animate(onPlay: (c) => c.repeat(reverse: true))
                    .scaleXY(begin: 1, end: 1.07, duration: 1200.ms, curve: Curves.easeInOut),
                const SizedBox(height: 28),
                Text('MyMedz ist gesperrt', style: t.headlineSmall?.copyWith(color: Colors.white)),
                const SizedBox(height: 8),
                Text('Deine Gesundheitsdaten bleiben privat.', style: t.bodyMedium?.copyWith(color: Colors.white70)),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ],
                const SizedBox(height: 32),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: seedColor),
                  onPressed: _busy ? null : _auth,
                  icon: const Icon(Icons.lock_open_rounded),
                  label: const Text('Entsperren'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
