import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/app_state.dart';
import '../sheets/update_dialog.dart';
import 'meds_screen.dart';
import 'pillbox_screen.dart';
import 'stats_screen.dart';
import 'today_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  late final AppState _state = context.read<AppState>();

  @override
  void initState() {
    super.initState();
    _state.navRequest.addListener(_onNav);
    // Beim Öffnen der App still nach einer neuen Version auf GitHub suchen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) checkForUpdatesOnStart(context);
    });
  }

  @override
  void dispose() {
    _state.navRequest.removeListener(_onNav);
    super.dispose();
  }

  void _onNav() {
    final i = _state.navRequest.value;
    if (i != null) {
      Navigator.of(context).popUntil((r) => r.isFirst);
      setState(() => _index = i);
      _state.navRequest.value = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final missed = context.select<AppState, int>((s) => s.missedOpen.length);
    const pages = [TodayScreen(), PillboxScreen(), StatsScreen(), MedsScreen()];
    return Scaffold(
      body: Stack(
        children: [
          for (var i = 0; i < pages.length; i++)
            IgnorePointer(
              ignoring: i != _index,
              child: AnimatedOpacity(
                opacity: i == _index ? 1 : 0,
                duration: const Duration(milliseconds: 220),
                child: AnimatedSlide(
                  offset: i == _index ? Offset.zero : const Offset(0, .02),
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  child: TickerMode(enabled: i == _index, child: pages[i]),
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
            icon: Badge(isLabelVisible: missed > 0, label: Text('$missed'), child: const Icon(Icons.today_outlined)),
            selectedIcon: Badge(
              isLabelVisible: missed > 0,
              label: Text('$missed'),
              child: const Icon(Icons.today_rounded),
            ),
            label: 'Heute',
          ),
          const NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'Pillenbox',
          ),
          const NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights_rounded),
            label: 'Statistik',
          ),
          const NavigationDestination(
            icon: Icon(Icons.medication_outlined),
            selectedIcon: Icon(Icons.medication_rounded),
            label: 'Medz',
          ),
        ],
      ),
    );
  }
}
