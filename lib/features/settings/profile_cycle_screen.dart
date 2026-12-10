import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock.dart';
import '../../core/day.dart';
import '../../core/db/providers.dart';
import '../../core/db/settings_editor.dart';
import '../../core/model/enums.dart';
import '../../core/model/log_category.dart';
import '../../core/model/user_settings.dart';
import '../../core/theme/colors.dart';
import '../../core/widgets/option_row.dart';
import '../../core/widgets/stepper_row.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/date_format.dart';
import '../onboarding/onboarding_controller.dart'
    show kMaxCycleLength, kMaxPeriodLength, kMinCycleLength, kMinPeriodLength;
import '../onboarding/steps/mode_step.dart' show modeLabel;
import '../onboarding/widgets/month_calendar.dart';
import 'appearance_language.dart';
import 'update_settings.dart';
import 'widgets/settings_tile.dart';

/// Kategorije po menjavi načina: obstoječim se dodajo privzete za [mode];
/// nobena se ne odstrani, `sex` se nikoli ne doda.
Set<LogCategory> categoriesAfterModeChange(
  Set<LogCategory> current,
  LifeMode mode,
) => {
  ...current,
  ...defaultCategoriesFor(mode).where((c) => c != LogCategory.sex),
};

/// Ime ali `null`, ko je prazno ali samo presledki.
String? normalizeName(String raw) {
  final t = raw.trim();
  return t.isEmpty ? null : t;
}

/// Nastavitve »Ime in cikel«: ime, način, datum poroda, dolžini, rednost in
/// napovedi. Vsaka sprememba se shrani takoj; ime ob potrditvi, ob izhodu
/// iz polja in ob odhodu z zaslona.
class ProfileCycleScreen extends ConsumerStatefulWidget {
  const ProfileCycleScreen({super.key});

  @override
  ConsumerState<ProfileCycleScreen> createState() => _ProfileCycleScreenState();
}

class _ProfileCycleScreenState extends ConsumerState<ProfileCycleScreen> {
  // Urejevalnik se prebere v `initState`, ker `ref` v `dispose` ni uporaben.
  late final SettingsEditor _editor;
  late final TextEditingController _name = TextEditingController(
    text: ref.read(settingsProvider).value?.name ?? '',
  );
  final FocusNode _nameFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _editor = ref.read(settingsEditorProvider);
    _nameFocus.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (!_nameFocus.hasFocus) _update((s) => s);
  }

  @override
  void dispose() {
    _nameFocus.removeListener(_onFocusChange);
    _editor.update(_withName).catchError((Object e) {
      if (kDebugMode) debugPrint('Saving the name failed: $e');
    });
    _nameFocus.dispose();
    _name.dispose();
    super.dispose();
  }

  /// Polje imena je vir resnice na tem zaslonu, zato vsaka sprememba nosi
  /// tudi (morebiti še neshranjeno) ime.
  UserSettings _withName(UserSettings s) =>
      s.copyWith(name: normalizeName(_name.text));

  Future<void> _update(UserSettings Function(UserSettings s) change) =>
      updateSettings(context, _editor, (s) => change(_withName(s)));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    final s = ref.watch(settingsProvider).value;

    final Widget body;
    if (s == null) {
      body = const SizedBox.shrink();
    } else {
      body = ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _label(c, l.settingsName),
          _nameField(l, c),
          const SizedBox(height: 16),
          SettingsTile(
            key: const Key('set-mode'),
            title: l.settingsMode,
            subtitle: modeLabel(l, s.mode),
            onTap: () => showChoiceSheet<LifeMode>(
              context,
              title: l.settingsMode,
              options: [for (final m in LifeMode.values) (m, modeLabel(l, m))],
              selected: s.mode,
              onSelected: (m) => _update(
                (b) => b.mode == m
                    ? b
                    : b.copyWith(
                        mode: m,
                        categories: categoriesAfterModeChange(b.categories, m),
                      ),
              ),
            ),
          ),
          if (s.mode == LifeMode.postpartum)
            SettingsTile(
              key: const Key('set-birth'),
              title: l.settingsBirthDate,
              subtitle: s.birthDate == null
                  ? l.obOptional
                  : formatShortDate(
                      s.birthDate!,
                      Localizations.localeOf(context).languageCode,
                      today: ref.read(todayProvider),
                    ),
              onTap: () => _pickBirthDate(context, l, c, s.birthDate),
            ),
          const SizedBox(height: 8),
          StepperRow(
            key: const Key('set-period-length'),
            label: l.obPeriodLength,
            value: s.periodLength,
            min: kMinPeriodLength,
            max: kMaxPeriodLength,
            format: l.daysCount,
            // Razlika glede na prikazano vrednost, da se hitri dotiki seštejejo.
            onChanged: (v) => _update(
              (b) => b.copyWith(
                periodLength: (b.periodLength + v - s.periodLength).clamp(
                  kMinPeriodLength,
                  kMaxPeriodLength,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          StepperRow(
            key: const Key('set-cycle-length'),
            label: l.obCycleLength,
            value: s.cycleLength,
            min: kMinCycleLength,
            max: kMaxCycleLength,
            format: l.daysCount,
            onChanged: (v) => _update(
              (b) => b.copyWith(
                cycleLength: (b.cycleLength + v - s.cycleLength).clamp(
                  kMinCycleLength,
                  kMaxCycleLength,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          _label(c, l.obRegularQuestion),
          for (final (r, label) in [
            (Regularity.mostly, l.regMostly),
            (Regularity.no, l.regNo),
            (Regularity.unknown, l.regUnknown),
          ]) ...[
            OptionRow(
              label: label,
              selected: s.regularity == r,
              onTap: () => _update((b) => b.copyWith(regularity: r)),
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 10),
          _predictionsSwitch(l, c, s.showPredictions),
        ],
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(l.settingsProfile)),
      body: body,
    );
  }

  Widget _label(RitemColors c, String text) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: c.text,
      ),
    ),
  );

  Widget _nameField(AppLocalizations l, RitemColors c) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color),
    );
    return TextField(
      key: const Key('set-name'),
      controller: _name,
      focusNode: _nameFocus,
      textCapitalization: TextCapitalization.words,
      textInputAction: TextInputAction.done,
      autocorrect: false,
      enableSuggestions: false,
      maxLength: 40,
      style: TextStyle(fontSize: 16, color: c.text),
      decoration: InputDecoration(
        hintText: l.obNameHint,
        hintStyle: TextStyle(color: c.textMuted),
        counterText: '',
        enabledBorder: border(c.border),
        focusedBorder: border(c.accent),
      ),
      onSubmitted: (_) => _update((s) => s),
    );
  }

  Widget _predictionsSwitch(AppLocalizations l, RitemColors c, bool on) {
    final radius = BorderRadius.circular(14);
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(borderRadius: radius),
      clipBehavior: Clip.antiAlias,
      child: SwitchListTile(
        key: const Key('set-predictions'),
        value: on,
        onChanged: (v) => _update((b) => b.copyWith(showPredictions: v)),
        shape: RoundedRectangleBorder(borderRadius: radius),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        activeThumbColor: c.onAccent,
        activeTrackColor: c.accent,
        inactiveThumbColor: c.textSecondary,
        inactiveTrackColor: c.background,
        title: Text(
          l.settingsShowPredictions,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: c.text,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            l.settingsShowPredictionsHint,
            style: TextStyle(fontSize: 13, color: c.textSecondary),
          ),
        ),
      ),
    );
  }

  Future<void> _pickBirthDate(
    BuildContext context,
    AppLocalizations l,
    RitemColors c,
    Day? current,
  ) {
    final today = ref.read(todayProvider);
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Semantics(
                  header: true,
                  child: Text(
                    l.settingsBirthDate,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: c.text,
                    ),
                  ),
                ),
              ),
              MonthCalendar(
                today: today,
                start: current,
                onTap: (d) {
                  Navigator.of(sheetContext).pop();
                  _update((b) => b.copyWith(birthDate: d));
                },
              ),
              if (current != null) ...[
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    _update((b) => b.copyWith(birthDate: null));
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: c.accentText,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: Text(l.removeDate),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
