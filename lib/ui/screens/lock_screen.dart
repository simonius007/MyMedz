import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:local_auth/local_auth.dart';
import 'package:provider/provider.dart';

import '../../services/app_state.dart';
import '../theme.dart';
import '../widgets/blister.dart';
import '../widgets/common.dart';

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
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: context.mc.bg,
      child: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FoilPanel(
                    radius: 32,
                    padding: const EdgeInsets.all(22),
                    child: Container(
                      width: 112,
                      height: 112,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          center: const Alignment(-.32, -.44),
                          colors: [context.mc.cupHi, context.mc.cupLo],
                        ),
                        boxShadow: context.mc.cupShadow,
                      ),
                      child: Icon(Icons.fingerprint_rounded, size: 52, color: cs.onSurface),
                    ),
                  )
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .scaleXY(begin: 1, end: 1.03, duration: 1400.ms, curve: Curves.easeInOut),
              const SizedBox(height: 28),
              const Wordmark(size: 30),
              const SizedBox(height: 14),
              Text('Gesperrt', style: t.titleMedium),
              const SizedBox(height: 8),
              Text(
                'Entsperre mit Fingerabdruck, Gesicht oder Geräte-PIN.',
                style: t.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.mc.acc),
                  ),
                ),
              ],
              const SizedBox(height: 32),
              FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size(220, 54)),
                onPressed: _busy ? null : _auth,
                icon: const Icon(Icons.lock_open_rounded),
                label: const Text('Entsperren'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
