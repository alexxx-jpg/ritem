import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/providers.dart';
import '../../core/db/settings_editor.dart';
import '../../core/model/user_settings.dart';
import '../../core/theme/colors.dart';
import '../../core/widgets/stepper_row.dart';
import '../../l10n/app_localizations.dart';
import '../reminders/reminder_scheduler.dart';
import 'update_settings.dart';
import 'widgets/settings_tile.dart';

/// Nastavitve opomnikov: stikala z urami, opisna besedila in predogled.
///
/// Ob vklopu katerega koli opomnika se zahteva dovoljenje za obvestila; če ni
/// dano, stikalo ostane izklopljeno in pokaže se obvestilo.
class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    final s = ref.watch(settingsProvider).value;
    final editor = ref.read(settingsEditorProvider);
    final scheduler = ref.read(reminderSchedulerProvider);

    Future<void> update(UserSettings Function(UserSettings s) change) =>
        updateSettings(context, editor, change);

    Future<void> toggle(
      bool on,
      UserSettings Function(UserSettings s, bool on) change,
    ) async {
      if (on) {
        var granted = false;
        try {
          granted = await scheduler.requestPermission();
        } catch (_) {}
        if (!context.mounted) return;
        if (!granted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(l.remPermissionDenied)));
          return;
        }
      }
      await update((s) => change(s, on));
    }

    Future<void> pickTime(
      int minutes,
      UserSettings Function(UserSettings s, int minutes) change,
    ) async {
      final picked = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
        builder: (ctx, child) => _force24h(ctx, child),
      );
      if (picked == null) return;
      await update((s) => change(s, picked.hour * 60 + picked.minute));
    }

    String fmt(int minutes) =>
        MaterialLocalizations.of(context).formatTimeOfDay(
          TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
          alwaysUse24HourFormat: _is24h(context),
        );

    Widget timeRow(
      Key key,
      int minutes,
      UserSettings Function(UserSettings, int) change,
    ) => SettingsTile(
      key: key,
      title: l.remTime,
      subtitle: fmt(minutes),
      onTap: () => pickTime(minutes, change),
    );

    final Widget body;
    if (s == null) {
      body = const SizedBox.shrink();
    } else {
      final body0 = s.descriptiveReminders
          ? l.notifDailyDescriptive
          : l.notifDailyDiscreet;
      body = ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _ReminderSwitch(
            key: const Key('rem-period'),
            title: l.remPeriod,
            value: s.periodReminder,
            onChanged: (v) =>
                toggle(v, (s, on) => s.copyWith(periodReminder: on)),
          ),
          if (s.periodReminder) ...[
            const SizedBox(height: 8),
            StepperRow(
              key: const Key('rem-period-days'),
              label: l.remDaysBefore,
              value: s.periodReminderDays,
              min: 1,
              max: 7,
              format: l.daysCount,
              onChanged: (v) => update(
                (b) => b.copyWith(
                  periodReminderDays:
                      (b.periodReminderDays + v - s.periodReminderDays).clamp(
                        1,
                        7,
                      ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            timeRow(
              const Key('rem-period-time'),
              s.periodReminderMinutes,
              (s, m) => s.copyWith(periodReminderMinutes: m),
            ),
          ],
          const SizedBox(height: 8),
          _ReminderSwitch(
            key: const Key('rem-daily'),
            title: l.remDaily,
            value: s.dailyReminder,
            onChanged: (v) =>
                toggle(v, (s, on) => s.copyWith(dailyReminder: on)),
          ),
          if (s.dailyReminder) ...[
            const SizedBox(height: 8),
            timeRow(
              const Key('rem-daily-time'),
              s.dailyReminderMinutes,
              (s, m) => s.copyWith(dailyReminderMinutes: m),
            ),
          ],
          const SizedBox(height: 8),
          _ReminderSwitch(
            key: const Key('rem-pill'),
            title: l.remPill,
            value: s.pillReminder,
            onChanged: (v) =>
                toggle(v, (s, on) => s.copyWith(pillReminder: on)),
          ),
          if (s.pillReminder) ...[
            const SizedBox(height: 8),
            timeRow(
              const Key('rem-pill-time'),
              s.pillReminderMinutes,
              (s, m) => s.copyWith(pillReminderMinutes: m),
            ),
          ],
          const SizedBox(height: 8),
          _ReminderSwitch(
            key: const Key('rem-descriptive'),
            title: l.remDescriptive,
            subtitle: l.remDescriptiveHint,
            value: s.descriptiveReminders,
            onChanged: (v) =>
                update((s) => s.copyWith(descriptiveReminders: v)),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              l.remPreview('${l.notifTitle} — $body0'),
              key: const Key('rem-preview'),
              style: TextStyle(fontSize: 14, color: c.textSecondary),
            ),
          ),
        ],
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(l.settingsReminders)),
      body: body,
    );
  }
}

bool _is24h(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'sl' ||
    MediaQuery.alwaysUse24HourFormatOf(context);

Widget _force24h(BuildContext context, Widget? child) => MediaQuery(
  data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: _is24h(context)),
  child: child!,
);

class _ReminderSwitch extends StatelessWidget {
  const _ReminderSwitch({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<RitemColors>()!;
    final radius = BorderRadius.circular(14);
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(borderRadius: radius),
      clipBehavior: Clip.antiAlias,
      child: SwitchListTile(
        value: value,
        onChanged: onChanged,
        shape: RoundedRectangleBorder(borderRadius: radius),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        activeThumbColor: c.onAccent,
        activeTrackColor: c.accent,
        inactiveThumbColor: c.textSecondary,
        inactiveTrackColor: c.background,
        title: Text(
          title,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: c.text,
          ),
        ),
        subtitle: subtitle == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  subtitle!,
                  style: TextStyle(fontSize: 13, color: c.textSecondary),
                ),
              ),
      ),
    );
  }
}
