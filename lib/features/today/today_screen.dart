import 'package:flutter/foundation.dart' show kDebugMode, listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock.dart';
import '../../core/day.dart';
import '../../core/db/period_repository.dart';
import '../../core/db/providers.dart';
import '../../core/model/enums.dart';
import '../../core/model/log_category.dart';
import '../../core/model/period.dart';
import '../../core/model/user_settings.dart';
import '../../core/prediction/cycle_status.dart';
import '../../core/prediction/predictor.dart';
import '../../core/theme/colors.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/date_format.dart';
import '../../l10n/labels.dart';
import '../disclaimer/fertile_disclaimer.dart';
import '../fun/fun_today.dart';
import '../fun/raccoon/raccoon_sprite.dart';
import '../log/log_sheet.dart';
import 'cycle_ring.dart';
import 'phase_chip.dart';
import 'status_text.dart';
import 'today_providers.dart';

/// Glavni zaslon: datum, pozdrav, krog cikla, stanje in hitra dejanja.
class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  bool _disclaimerScheduled = false;
  bool _busy = false;
  final _raccoon = RaccoonSpriteController();

  @override
  void dispose() {
    _raccoon.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    final localeCode = Localizations.localeOf(context).languageCode;
    final statusAsync = ref.watch(cycleStatusProvider);
    final settings = ref.watch(settingsProvider).value;
    final today = ref.watch(todayProvider);

    if (statusAsync.hasError && !statusAsync.hasValue) {
      return Center(child: Text(l.errLoad));
    }
    final status = statusAsync.value;
    if (status == null || settings == null) return const SizedBox.shrink();

    final ovulation =
        status is Upcoming && status.phase == CyclePhase.ovulationEstimate;
    // Skrit zavihek ne sproži lista; poskusi znova, ko postane viden.
    if (ovulation &&
        !settings.fertileDisclaimerSeen &&
        !_disclaimerScheduled &&
        TickerMode.valuesOf(context).enabled) {
      _disclaimerScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => showFertileDisclaimerOnce(context, ref),
      );
    }

    final open = _openPeriod(settings);
    final actions = TodayActions(
      openLog: _openLog,
      openLogFor: _openLogFor,
      openLogAt: (focus) => _openLogFor(ref.read(todayProvider), focus: focus),
      startOrEnd: _busy
          ? null
          : open == null
          ? _startPeriod
          : () => _endPeriod(open),
      startOrEndLabel: open == null ? l.periodStarted : l.periodEnded,
      periodOpen: open != null,
      raccoon: _raccoon,
    );
    if (settings.style == VisualStyle.fun) {
      return FunTodayBody(actions: actions);
    }

    final text = describeStatus(status, l, localeCode);
    final since = daysSinceLastStartOf(status);
    final logs = ref.watch(todayLogsProvider).value ?? const {};
    final summary = logSummary(logs, l, localeCode);

    final hour = ref.watch(clockProvider).now().hour;
    final greeting = greetingFor(hour, settings.name, l);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              formatLongDate(today, localeCode),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: c.textSecondary),
            ),
            const SizedBox(height: 4),
            Text(
              greeting,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: c.text,
              ),
            ),
            const SizedBox(height: 28),
            CycleRing(
              cycleDay: cycleDayOf(status),
              progress: progressOf(status, settings.cycleLength),
            ),
            const SizedBox(height: 24),
            if (text.headline.isNotEmpty)
              _Headline(text: text.headline, accent: text.accentPart),
            if (settings.mode == LifeMode.perimenopause && since != null) ...[
              const SizedBox(height: 6),
              Text(
                l.daysSinceLastPeriod(since),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: c.textSecondary),
              ),
            ],
            if (text.chip case final chip?) ...[
              const SizedBox(height: 10),
              PhaseChip(label: chip),
            ],
            if (ovulation && settings.mode == LifeMode.conceiving) ...[
              const SizedBox(height: 8),
              Text(
                l.fertileDisclaimer,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: c.textMuted),
              ),
            ],
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: actions.openLog,
                child: Text(l.logDay, textAlign: TextAlign.center),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: actions.startOrEnd,
                child: Text(
                  actions.startOrEndLabel,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            if (summary.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                summary,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: c.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Odprta menstruacija, ki še teče danes (ne pozabljena).
  Period? _openPeriod(UserSettings settings) {
    final periods = ref.watch(periodsProvider).value ?? const <Period>[];
    final today = ref.watch(todayProvider);
    for (final p in periods.reversed) {
      if (p.isOpen && coversDay(p, today, settings.periodLength, today)) {
        return p;
      }
    }
    return null;
  }

  void _openLog() => _openLogFor(ref.read(todayProvider));

  /// Odpre list za [day], z [focus] pomaknjen na kategorijo. Če se zapisi
  /// dneva med odprtjem spremenijo, se rakunček odzove (spec §5.3 »Shranjen
  /// zapis dneva«); zaprt list brez sprememb ne sproži ničesar.
  Future<void> _openLogFor(Day day, {LogCategory? focus}) async {
    // Classic nima rakunčka: brez posnetkov in brez proslave.
    final fun = ref.read(settingsProvider).value?.style == VisualStyle.fun;
    if (!fun) {
      await showLogSheet(context, day, focus: focus);
      return;
    }
    // Poizvedba gre v vrsto pred vsemi zapisi iz lista.
    final before = _snapshot(day);
    await showLogSheet(context, day, focus: focus);
    final b = await before;
    // Znana omejitev: opomba, shranjena šele v dispose lista, lahko zamudi.
    final a = await _snapshot(day);
    if (!mounted || b == null || a == null) return;
    if (!_sameLogs(b, a)) _raccoon.celebrate();
  }

  /// Zapisi dneva zdaj; `null` ob napaki (odziv rakunčka se izpusti).
  Future<Map<LogCategory, List<String>>?> _snapshot(Day day) async {
    try {
      return await ref.read(logRepositoryProvider).watchDay(day).first;
    } catch (e, st) {
      if (kDebugMode) debugPrint('Log snapshot failed: $e\n$st');
      return null;
    }
  }

  static bool _sameLogs(
    Map<LogCategory, List<String>> a,
    Map<LogCategory, List<String>> b,
  ) =>
      a.length == b.length &&
      a.entries.every((e) => listEquals(e.value, b[e.key]));

  Future<void> _startPeriod() {
    final today = ref.read(todayProvider);
    final repo = ref.read(periodRepositoryProvider);
    return _guard(() => repo.startPeriod(today, today: today));
  }

  Future<void> _endPeriod(Period p) {
    final today = ref.read(todayProvider);
    final repo = ref.read(periodRepositoryProvider);
    return _guard(() => repo.endPeriod(p.id!, today, today: today));
  }

  Future<void> _guard(Future<Object?> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } on PeriodError catch (e) {
      _snack((l) => periodErrorMessage(l, e));
    } catch (e, st) {
      if (kDebugMode) debugPrint('Today action failed: $e\n$st');
      _snack((l) => l.errGeneric);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(String Function(AppLocalizations l) message) {
    if (!mounted) return;
    final l = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message(l))));
  }
}

class _Headline extends StatelessWidget {
  const _Headline({required this.text, this.accent});

  final String text;
  final String? accent;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<RitemColors>()!;
    final style = TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      color: c.text,
    );
    final a = accent;
    final i = a == null ? -1 : text.indexOf(a);
    if (a == null || i < 0) {
      return Text(text, textAlign: TextAlign.center, style: style);
    }
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: text.substring(0, i)),
          TextSpan(
            text: a,
            style: TextStyle(color: c.accentText),
          ),
          TextSpan(text: text.substring(i + a.length)),
        ],
      ),
      textAlign: TextAlign.center,
      style: style,
    );
  }
}
