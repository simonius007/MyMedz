import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../services/med_service.dart';
import '../widgets/common.dart';

const profileEmojis = ['🙂', '😎', '👩', '👨', '👧', '👦', '👵', '👴', '🐶', '🐱', '🌸', '⭐'];

Future<void> showProfileSheet(BuildContext context) =>
    showModalBottomSheet(context: context, isScrollControlled: true, builder: (_) => const _ProfileSheet());

class _ProfileSheet extends StatelessWidget {
  const _ProfileSheet();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 8, bottom: 8),
              child: Text('Profile', style: t.titleLarge),
            ),
            for (final p in state.profiles)
              ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                tileColor: p.id == state.profile?.id ? cs.primaryContainer : null,
                leading: CircleAvatar(backgroundColor: p.color.withValues(alpha: .2), child: Text(p.emoji)),
                title: Text(p.name, style: t.titleMedium),
                subtitle: p.id == state.profile?.id ? const Text('Aktiv') : null,
                trailing: IconButton(
                  icon: const Icon(Icons.edit_rounded),
                  onPressed: () => showProfileEditor(context, p),
                ),
                onTap: () async {
                  await state.switchProfile(p.id);
                  if (context.mounted) Navigator.pop(context);
                },
              ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => showProfileEditor(context, null),
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text('Profil hinzufügen'),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showProfileEditor(BuildContext context, Profile? p) async {
  final state = context.read<AppState>();
  final name = TextEditingController(text: p?.name ?? '');
  var emoji = p?.emoji ?? profileEmojis[state.profiles.length % profileEmojis.length];
  var color = p?.colorValue ?? MedService.profileColors[state.profiles.length % MedService.profileColors.length];
  await showDialog(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, setS) => AlertDialog(
        title: Text(p == null ? 'Neues Profil' : 'Profil bearbeiten'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                autofocus: p == null,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(hintText: 'Name'),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final e in profileEmojis)
                    ChoiceChip(
                      label: Text(e, style: const TextStyle(fontSize: 20)),
                      selected: e == emoji,
                      onSelected: (_) => setS(() => emoji = e),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                children: [
                  for (final col in MedService.profileColors)
                    GestureDetector(
                      onTap: () => setS(() => color = col),
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: Color(col),
                        child: col == color ? const Icon(Icons.check, color: Colors.white, size: 18) : null,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          if (p != null && state.profiles.length > 1)
            TextButton(
              onPressed: () async {
                final ok = await confirmDialog(
                  c,
                  title: '${p.name} löschen?',
                  text: 'Alle Medikamente und Einträge dieses Profils werden gelöscht.',
                  ok: 'Löschen',
                  danger: true,
                );
                if (ok) {
                  await state.deleteProfile(p);
                  if (c.mounted) Navigator.pop(c);
                }
              },
              child: const Text('Löschen'),
            ),
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Abbrechen')),
          FilledButton(
            onPressed: () async {
              final n = name.text.trim().isEmpty ? 'Profil' : name.text.trim();
              final profile =
                  p?.copyWith(name: n, emoji: emoji, colorValue: color) ??
                  Profile(id: newId(), name: n, colorValue: color, emoji: emoji);
              await state.saveProfile(profile);
              if (c.mounted) Navigator.pop(c);
            },
            child: const Text('Speichern'),
          ),
        ],
      ),
    ),
  );
}
