import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../logic/format.dart';
import '../../models/models.dart';
import '../../services/app_state.dart';
import '../../services/med_service.dart';
import '../theme.dart';
import '../widgets/blister.dart';
import '../widgets/common.dart';
import '../widgets/pill.dart';

/// Assistent zum Anlegen/Bearbeiten eines Medikaments.
class MedEditorScreen extends StatefulWidget {
  const MedEditorScreen({super.key, this.med});
  final Medication? med;

  @override
  State<MedEditorScreen> createState() => _MedEditorScreenState();
}

class _MedEditorScreenState extends State<MedEditorScreen> {
  final _page = PageController();
  int _step = 0;
  static const _titles = ['Was nimmst du?', 'Farbe & Label', 'Einnahmeplan', 'Extras', 'Fertig!'];

  late final Medication? _orig = widget.med;
  late final _name = TextEditingController(text: _orig?.name);
  late final _ingredient = TextEditingController(text: _orig?.ingredient);
  late final _strength = TextEditingController(text: _orig?.strength);
  late final _label = TextEditingController(text: _orig?.label);
  late final _notes = TextEditingController(text: _orig?.notes);
  late MedForm _form = _orig?.form ?? MedForm.tablet;
  late int _color = _orig?.colorValue ?? medColors[DateTime.now().millisecond % medColors.length];

  late RepeatType _repeat = _orig?.schedule.repeat ?? RepeatType.daily;
  late int _interval = _orig?.schedule.interval ?? 2;
  late List<int> _times = [...?_orig?.schedule.times];
  late Set<int> _weekdays = {...?_orig?.schedule.weekdays};
  late DateTime _start = _orig?.schedule.start ?? DateTime.now();
  late DateTime? _end = _orig?.schedule.end;
  late double _dose = _orig?.schedule.dose ?? 1;

  // Extras
  late bool _useStock = _orig?.stock != null;
  late final _stock = TextEditingController(text: _num(_orig?.stock));
  late final _refillAt = TextEditingController(text: _num(_orig?.refillThreshold) ?? '');
  late bool _useMaxDaily = _orig?.maxDailyDose != null;
  late final _maxDaily = TextEditingController(text: _num(_orig?.maxDailyDose));
  late bool _useMaxPeriod = _orig?.maxPeriodDose != null;
  late final _maxPeriod = TextEditingController(text: _num(_orig?.maxPeriodDose));
  late final _maxPeriodDays = TextEditingController(text: '${_orig?.maxPeriodDays ?? 30}');
  late bool _useMinHours = _orig?.minHoursBetween != null;
  late final _minHours = TextEditingController(text: _num(_orig?.minHoursBetween));
  late bool _useTaper = _orig?.schedule.hasTaper ?? false;
  late List<TaperStep> _taper = [...?_orig?.schedule.taper];

  static String? _num(double? v) => v == null ? null : fmtNum(v).replaceAll('.', '');
  static double? _parse(TextEditingController c) => double.tryParse(c.text.trim().replaceAll(',', '.'));

  @override
  void initState() {
    super.initState();
    final slots = context.read<AppState>().settings.slotTimes;
    if (_times.isEmpty) _times = [slots.first];
    if (_weekdays.isEmpty) _weekdays = {1, 2, 3, 4, 5, 6, 7};
    if (_taper.isEmpty) {
      _taper = [
        const TaperStep(days: 7, dose: 2),
        const TaperStep(days: 7, dose: 1),
        const TaperStep(days: 7, dose: .5),
      ];
    }
  }

  String? _validate(int step) {
    if (step == 0 && _name.text.trim().isEmpty) return 'Bitte gib einen Namen ein.';
    if (step == 2) {
      if (_repeat.usesTimes && _times.isEmpty) return 'Bitte mindestens eine Uhrzeit wählen.';
      if (_repeat == RepeatType.weekdays && _weekdays.isEmpty) return 'Bitte mindestens einen Wochentag wählen.';
    }
    if (step == 3) {
      if (_useStock && _parse(_stock) == null) return 'Bitte Vorrat angeben oder ausschalten.';
      if (_useMaxDaily && _parse(_maxDaily) == null) return 'Bitte Tageshöchstdosis angeben.';
      if (_useMaxPeriod && (_parse(_maxPeriod) == null || int.tryParse(_maxPeriodDays.text) == null)) {
        return 'Bitte Höchstmenge und Zeitraum angeben.';
      }
      if (_useMinHours && _parse(_minHours) == null) return 'Bitte Mindestabstand angeben.';
    }
    return null;
  }

  void _next() {
    final err = _validate(_step);
    if (err != null) {
      HapticFeedback.heavyImpact();
      toast(context, err, icon: Icons.info_rounded);
      return;
    }
    FocusScope.of(context).unfocus();
    if (_step == _titles.length - 1) {
      _save();
      return;
    }
    _page.nextPage(duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);
  }

  Schedule _schedule() => Schedule(
    repeat: _repeat,
    interval: _interval,
    times: ([..._times]..sort()),
    weekdays: ([..._weekdays]..sort()),
    start: DateTime(_start.year, _start.month, _start.day),
    end: _end,
    dose: _dose,
    taper: _useTaper && _repeat != RepeatType.asNeeded ? _taper : const [],
  );

  Future<void> _save() async {
    final state = context.read<AppState>();
    final now = DateTime.now();
    final schedule = _schedule();
    final scheduleChanged = _orig == null || jsonEncode(_orig.schedule.toJson()) != jsonEncode(schedule.toJson());
    final m = Medication(
      id: _orig?.id ?? newId(),
      profileId: _orig?.profileId ?? state.profile!.id,
      name: _name.text.trim(),
      ingredient: _ingredient.text.trim().isEmpty ? null : _ingredient.text.trim(),
      strength: _strength.text.trim().isEmpty ? null : _strength.text.trim(),
      form: _form,
      colorValue: _color,
      label: _label.text.trim().isEmpty ? null : _label.text.trim(),
      notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      schedule: schedule,
      stock: _useStock ? _parse(_stock) : null,
      refillThreshold: _useStock ? _parse(_refillAt) : null,
      maxDailyDose: _useMaxDaily ? _parse(_maxDaily) : null,
      maxPeriodDose: _useMaxPeriod ? _parse(_maxPeriod) : null,
      maxPeriodDays: _useMaxPeriod ? int.tryParse(_maxPeriodDays.text) : null,
      minHoursBetween: _useMinHours ? _parse(_minHours) : null,
      archived: _orig?.archived ?? false,
      createdAt: _orig?.createdAt ?? now,
      trackFrom: scheduleChanged ? now : _orig.trackFrom,
      leafletPath: _orig?.leafletPath,
      infoJson: _orig?.infoJson,
    );
    await state.saveMedication(m);
    HapticFeedback.mediumImpact();
    if (mounted) {
      Navigator.pop(context, m);
      toast(context, _orig == null ? '${m.name} ist jetzt in deiner Pillenbox' : 'Gespeichert');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(_orig == null ? 'Neues Medikament' : 'Bearbeiten'),
        leading: IconButton(
          icon: Icon(_step == 0 ? Icons.close_rounded : Icons.arrow_back_rounded),
          onPressed: () => _step == 0
              ? Navigator.pop(context)
              : _page.previousPage(duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic),
        ),
        actions: [
          if (_orig != null)
            TextButton(onPressed: () => _validate(0) == null ? _save() : null, child: const Text('Speichern')),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Row(
              children: [
                for (var i = 0; i < _titles.length; i++)
                  Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: i <= _step ? Color(_color) : cs.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: Text(_titles[_step], key: ValueKey(_step), style: t.headlineMedium),
              ),
            ),
          ),
          Expanded(
            child: PageView(
              controller: _page,
              physics: const NeverScrollableScrollPhysics(),
              onPageChanged: (i) => setState(() => _step = i),
              children: [_basics(), _looks(), _plan(), _extras(), _summary()],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                  onPressed: _next,
                  child: Text(
                    _step == _titles.length - 1 ? (_orig == null ? 'In die Pillenbox legen' : 'Speichern') : 'Weiter',
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Schritt 1 ----------
  Widget _basics() => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      TextField(
        controller: _name,
        autofocus: _orig == null,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(labelText: 'Name *', hintText: 'z. B. Ibuprofen 400'),
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _ingredient,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(labelText: 'Wirkstoff', hintText: 'z. B. Ibuprofen (für Infos-Suche)'),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _strength,
        decoration: const InputDecoration(labelText: 'Stärke', hintText: 'z. B. 400 mg'),
      ),
      const SizedBox(height: 20),
      Text('Darreichungsform', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 10),
      GridView.count(
        crossAxisCount: 4,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: .85,
        children: [
          for (final f in MedForm.values)
            Bouncy(
              onTap: () => setState(() => _form = f),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  color: f == _form ? Color(_color).withValues(alpha: .16) : Theme.of(context).cardTheme.color,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: f == _form ? Color(_color) : Colors.transparent, width: 2),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    PillIcon(color: Color(_color), form: f, size: 34),
                    const SizedBox(height: 6),
                    Text(f.label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
        ],
      ),
    ],
  );

  // ---------- Schritt 2 ----------
  static const _labelSuggestions = [
    'Blutdruck',
    'Schmerzen',
    'Vitamine',
    'Antibiotikum',
    'Herz',
    'Schilddrüse',
    'Allergie',
    'Magen',
    'Pille',
    'Schlaf',
  ];

  Widget _looks() => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      Center(
        child: FoilPanel(
          radius: 32,
          padding: const EdgeInsets.all(18),
          child: BlisterCup(
            state: CupState.open,
            size: 140,
            pill: Pill3D(color: Color(_color), form: _form, size: 96),
          ),
        ),
      ),
      Center(
        child: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            _name.text.isEmpty ? 'Dein Medikament' : _name.text,
            style: displayFont(TextStyle(fontSize: 22, color: Theme.of(context).colorScheme.onSurface)),
          ),
        ),
      ),
      const SizedBox(height: 20),
      Wrap(
        spacing: 10,
        runSpacing: 10,
        alignment: WrapAlignment.center,
        children: [
          for (final c in medColors)
            Bouncy(
              onTap: () => setState(() => _color = c),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Color(c),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: c == _color ? Theme.of(context).colorScheme.onSurface : Colors.transparent,
                    width: 3,
                  ),
                  boxShadow: c == _color ? [BoxShadow(color: Color(c).withValues(alpha: .5), blurRadius: 10)] : null,
                ),
                child: c == _color ? Icon(Icons.check_rounded, color: Color(c).onColor) : null,
              ),
            ),
        ],
      ),
      const SizedBox(height: 24),
      TextField(
        controller: _label,
        decoration: const InputDecoration(labelText: 'Label', hintText: 'Wofür? z. B. Blutdruck'),
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final s in _labelSuggestions)
            ActionChip(label: Text(s), onPressed: () => setState(() => _label.text = s)),
        ],
      ),
      const SizedBox(height: 16),
      TextField(
        controller: _notes,
        maxLines: 3,
        decoration: const InputDecoration(labelText: 'Notizen', hintText: 'z. B. mit dem Essen einnehmen'),
      ),
    ],
  );

  // ---------- Schritt 3 ----------
  String _intervalUnit() => switch (_repeat) {
    RepeatType.everyNDays => _interval == 1 ? 'Tag' : 'Tage',
    RepeatType.everyNWeeks => _interval == 1 ? 'Woche' : 'Wochen',
    RepeatType.everyNMonths => _interval == 1 ? 'Monat' : 'Monate',
    RepeatType.everyNHours => _interval == 1 ? 'Stunde' : 'Stunden',
    _ => '',
  };

  Future<void> _addTime() async {
    final r = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 8, minute: 0));
    if (r != null) {
      setState(() {
        final m = r.hour * 60 + r.minute;
        if (_repeat == RepeatType.everyNHours) {
          _times = [m];
        } else if (!_times.contains(m)) {
          _times = [..._times, m]..sort();
        }
      });
    }
  }

  Widget _plan() {
    final t = Theme.of(context).textTheme;
    final slots = context.read<AppState>().settings.slotTimes;
    final c = Color(_color);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final r in RepeatType.values)
              ChoiceChip(
                label: Text(r.label),
                selected: r == _repeat,
                selectedColor: c.withValues(alpha: .25),
                onSelected: (_) => setState(() {
                  _repeat = r;
                  if (r == RepeatType.everyNHours && _interval < 2) _interval = 8;
                  if (r == RepeatType.everyNHours && _times.length > 1) _times = [_times.first];
                }),
              ),
          ],
        ),
        const SizedBox(height: 20),
        if (_repeat.usesInterval)
          _card(
            Row(
              children: [
                Text('Alle', style: t.titleMedium),
                const Spacer(),
                IconButton.filledTonal(
                  onPressed: _interval > 1 ? () => setState(() => _interval--) : null,
                  icon: const Icon(Icons.remove),
                ),
                SizedBox(
                  width: 110,
                  child: Text('$_interval ${_intervalUnit()}', textAlign: TextAlign.center, style: t.titleMedium),
                ),
                IconButton.filledTonal(onPressed: () => setState(() => _interval++), icon: const Icon(Icons.add)),
              ],
            ),
          ),
        if (_repeat == RepeatType.weekdays)
          _card(
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var d = 1; d <= 7; d++)
                  Bouncy(
                    onTap: () => setState(() => _weekdays.contains(d) ? _weekdays.remove(d) : _weekdays.add(d)),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 38,
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _weekdays.contains(d) ? c : Theme.of(context).colorScheme.surfaceContainerHighest,
                      ),
                      child: Text(
                        weekdayShort[d - 1],
                        style: TextStyle(fontWeight: FontWeight.w700, color: _weekdays.contains(d) ? c.onColor : null),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        if (_repeat.usesTimes) ...[
          Text('Uhrzeiten', style: t.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (i, slot) in [('Früh', 0), ('Mittag', 1), ('Abend', 2), ('Nacht', 3)].indexed)
                FilterChip(
                  label: Text('${slot.$1} ${fmtTimeMinutes(slots[i])}'),
                  selected: _times.contains(slots[i]),
                  selectedColor: c.withValues(alpha: .25),
                  onSelected: (v) => setState(() {
                    _times = v ? ([..._times, slots[i]]..sort()) : (_times.where((x) => x != slots[i]).toList());
                  }),
                ),
              for (final m in _times.where((m) => !slots.contains(m)))
                InputChip(
                  label: Text(fmtTimeMinutes(m)),
                  selected: true,
                  selectedColor: c.withValues(alpha: .25),
                  onDeleted: () => setState(() => _times = _times.where((x) => x != m).toList()),
                ),
              ActionChip(
                avatar: const Icon(Icons.add, size: 18),
                label: const Text('Eigene Zeit'),
                onPressed: _addTime,
              ),
            ],
          ),
        ],
        if (_repeat == RepeatType.everyNHours)
          _card(
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Erste Einnahme um'),
              trailing: Text(fmtTimeMinutes(_times.isEmpty ? 480 : _times.first), style: t.titleMedium),
              onTap: _addTime,
            ),
          ),
        const SizedBox(height: 16),
        _card(
          Row(
            children: [
              Expanded(
                child: Text(
                  _repeat == RepeatType.asNeeded ? 'Übliche Dosis' : 'Dosis pro Einnahme',
                  style: t.titleMedium,
                ),
              ),
              IconButton.filledTonal(
                onPressed: _dose > .25 ? () => setState(() => _dose -= _dose <= 1 ? .25 : .5) : null,
                icon: const Icon(Icons.remove),
              ),
              SizedBox(
                width: 100,
                child: Text('${fmtNum(_dose)} ${_form.unit}', textAlign: TextAlign.center, style: t.titleMedium),
              ),
              IconButton.filledTonal(
                onPressed: () => setState(() => _dose += _dose < 1 ? .25 : .5),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
        ),
        if (_repeat != RepeatType.asNeeded) ...[
          _card(
            Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.play_circle_outline_rounded),
                  title: Text(_repeat == RepeatType.everyNMonths ? 'Start (bestimmt den Tag im Monat)' : 'Start'),
                  trailing: Text(fmtDate(_start), style: t.titleSmall),
                  onTap: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: _start,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now().add(const Duration(days: 3650)),
                    );
                    if (d != null) setState(() => _start = d);
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.flag_outlined),
                  title: const Text('Ende'),
                  trailing: Text(_end == null ? 'dauerhaft' : fmtDate(_end!), style: t.titleSmall),
                  onTap: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: _end ?? _start.add(const Duration(days: 7)),
                      firstDate: _start,
                      lastDate: DateTime.now().add(const Duration(days: 3650)),
                    );
                    if (d != null) setState(() => _end = d);
                  },
                ),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final days in [5, 7, 10, 14, 28])
                      ActionChip(
                        label: Text('$days Tage'),
                        onPressed: () =>
                            setState(() => _end = DateTime(_start.year, _start.month, _start.day + days - 1)),
                      ),
                    if (_end != null)
                      ActionChip(label: const Text('Dauerhaft'), onPressed: () => setState(() => _end = null)),
                  ],
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 8),
        Text(
          scheduleSummary(_schedule()),
          style: t.bodyMedium?.copyWith(color: c.darken(.1), fontWeight: FontWeight.w700),
        ),
      ],
    );
  }

  Widget _card(Widget child) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    decoration: BoxDecoration(color: Theme.of(context).cardTheme.color, borderRadius: BorderRadius.circular(20)),
    child: child,
  );

  // ---------- Schritt 4 ----------
  Widget _extras() {
    final u = _form.unit;
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Alles hier ist optional.',
          style: t.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        _option(
          icon: Icons.inventory_2_rounded,
          title: 'Vorrat & Nachfüllerinnerung',
          subtitle: 'Zählt mit und erinnert, wenn es knapp wird',
          value: _useStock,
          onChanged: (v) => setState(() => _useStock = v),
          child: Row(
            children: [
              Expanded(child: _numField(_stock, 'Aktueller Vorrat', u)),
              const SizedBox(width: 10),
              Expanded(child: _numField(_refillAt, 'Erinnern ab', u)),
            ],
          ),
        ),
        _option(
          icon: Icons.speed_rounded,
          title: 'Tageshöchstdosis',
          subtitle: 'Warnung, wenn an einem Tag zu viel genommen wird',
          value: _useMaxDaily,
          onChanged: (v) => setState(() => _useMaxDaily = v),
          child: _numField(_maxDaily, 'Max. pro Tag', u),
        ),
        _option(
          icon: Icons.date_range_rounded,
          title: 'Höchstmenge im Zeitraum',
          subtitle: 'z. B. max. 10 Mal in 30 Tagen',
          value: _useMaxPeriod,
          onChanged: (v) => setState(() => _useMaxPeriod = v),
          child: Row(
            children: [
              Expanded(child: _numField(_maxPeriod, 'Max. Menge', u)),
              const SizedBox(width: 10),
              Expanded(child: _numField(_maxPeriodDays, 'in Tagen', 'Tage', decimal: false)),
            ],
          ),
        ),
        _option(
          icon: Icons.hourglass_bottom_rounded,
          title: 'Mindestabstand',
          subtitle: 'Warnung bei zu kurzem Abstand zwischen Einnahmen',
          value: _useMinHours,
          onChanged: (v) => setState(() => _useMinHours = v),
          child: _numField(_minHours, 'Mindestens', 'Stunden'),
        ),
        if (_repeat != RepeatType.asNeeded)
          _option(
            icon: Icons.trending_down_rounded,
            title: 'Ausschleichen',
            subtitle: 'Dosis schrittweise reduzieren, Plan endet danach',
            value: _useTaper,
            onChanged: (v) => setState(() => _useTaper = v),
            child: Column(
              children: [
                for (var i = 0; i < _taper.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        CircleAvatar(radius: 13, child: Text('${i + 1}', style: const TextStyle(fontSize: 12))),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _Stepper(
                            value: _taper[i].days.toDouble(),
                            suffix: 'Tage',
                            step: 1,
                            min: 1,
                            onChanged: (v) =>
                                setState(() => _taper[i] = TaperStep(days: v.round(), dose: _taper[i].dose)),
                          ),
                        ),
                        Expanded(
                          child: _Stepper(
                            value: _taper[i].dose,
                            suffix: u.split('(').first,
                            step: .25,
                            min: .25,
                            onChanged: (v) => setState(() => _taper[i] = TaperStep(days: _taper[i].days, dose: v)),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: _taper.length > 1 ? () => setState(() => _taper.removeAt(i)) : null,
                        ),
                      ],
                    ),
                  ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => setState(() => _taper.add(TaperStep(days: 7, dose: _taper.last.dose / 2))),
                    icon: const Icon(Icons.add),
                    label: const Text('Stufe hinzufügen'),
                  ),
                ),
                Text(
                  'Gesamt ${_taper.fold<int>(0, (a, s) => a + s.days)} Tage ab ${fmtDate(_start)}. '
                  'Bitte nur nach ärztlicher Absprache ausschleichen.',
                  style: t.bodySmall,
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _option({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    required Widget child,
  }) {
    final c = Color(_color);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: value ? c.withValues(alpha: .6) : Colors.transparent, width: 1.5),
      ),
      child: Column(
        children: [
          SwitchListTile(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            secondary: Icon(icon, color: value ? c : null),
            title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(subtitle),
            value: value,
            activeThumbColor: c,
            onChanged: onChanged,
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            child: value
                ? Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: child)
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  Widget _numField(TextEditingController c, String label, String suffix, {bool decimal = true}) => TextField(
    controller: c,
    keyboardType: TextInputType.numberWithOptions(decimal: decimal),
    decoration: InputDecoration(labelText: label, suffixText: suffix),
  );

  // ---------- Schritt 5 ----------
  Widget _summary() {
    final t = Theme.of(context).textTheme;
    final c = Color(_color);
    final s = _schedule();
    final rows = <(IconData, String)>[
      (Icons.event_repeat_rounded, scheduleSummary(s)),
      if (s.repeat != RepeatType.asNeeded)
        (Icons.date_range_rounded, 'Ab ${fmtDate(s.start)}${s.end == null ? '' : ' bis ${fmtDate(s.end!)}'}'),
      (Icons.medication_rounded, '${fmtNum(s.dose)} ${_form.unit} pro Einnahme'),
      if (_useStock) (Icons.inventory_2_rounded, 'Vorrat: ${_stock.text} ${_form.unit}'),
      if (_useMaxDaily) (Icons.speed_rounded, 'Max. ${_maxDaily.text} ${_form.unit} pro Tag'),
      if (_useMaxPeriod)
        (Icons.date_range_rounded, 'Max. ${_maxPeriod.text} ${_form.unit} in ${_maxPeriodDays.text} Tagen'),
      if (_useMinHours) (Icons.hourglass_bottom_rounded, 'Mind. ${_minHours.text} h Abstand'),
      if (s.hasTaper) (Icons.trending_down_rounded, 'Ausschleichen in ${s.taper.length} Stufen'),
    ];
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        SizedBox(
          height: 210,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              // Fach der Pillenbox
              Container(
                width: 170,
                height: 90,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [c.withValues(alpha: .25), c.withValues(alpha: .45)],
                  ),
                  border: Border.all(color: c.withValues(alpha: .7), width: 3),
                ),
              ),
              Positioned(
                bottom: 22,
                child: PillIcon(color: c, form: _form, size: 64)
                    .animate(key: ValueKey(_step == 4))
                    .moveY(begin: -150, end: 0, duration: 700.ms, curve: Curves.bounceOut)
                    .rotate(begin: -.4, end: 0, duration: 700.ms)
                    .fadeIn(duration: 200.ms),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Center(child: Text(_name.text, style: t.headlineSmall)),
        if (_label.text.isNotEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Tag(_label.text, color: c),
            ),
          ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                for (final (i, r) in rows.indexed)
                  ListTile(
                    leading: Icon(r.$1, color: c),
                    title: Text(r.$2),
                  ).animate().fadeIn(delay: (300 + 60 * i).ms).slideX(begin: .08),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.value,
    required this.suffix,
    required this.step,
    required this.min,
    required this.onChanged,
  });
  final double value;
  final String suffix;
  final double step;
  final double min;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      InkWell(
        onTap: value - step >= min ? () => onChanged(value - step) : null,
        child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.remove, size: 18)),
      ),
      Flexible(
        child: Text(
          '${fmtNum(value)} $suffix',
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
      ),
      InkWell(
        onTap: () => onChanged(value + step),
        child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.add, size: 18)),
      ),
    ],
  );
}
