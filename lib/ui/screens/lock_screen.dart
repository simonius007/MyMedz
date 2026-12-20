import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:local_auth/local_auth.dart';
import 'package:provider/provider.dart';

import '../../services/app_state.dart';
import '../theme.dart';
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
              const Wordmark(size: 22),
              const SizedBox(height: 36),
              Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: cs.primaryContainer),
                    child: Icon(Icons.fingerprint_rounded, size: 64, color: cs.onPrimaryContainer),
                  )
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .scaleXY(begin: 1, end: 1.06, duration: 1200.ms, curve: Curves.easeInOut),
              const SizedBox(height: 28),
              Text('MyMedz ist gesperrt', style: t.headlineSmall),
              const SizedBox(height: 8),
              Text('Deine Gesundheitsdaten bleiben privat.', style: t.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.mc.bad),
                  ),
                ),
              ],
              const SizedBox(height: 32),
              FilledButton.icon(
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
