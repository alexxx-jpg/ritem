import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock.dart';
import '../../core/db/period_repository.dart';
import '../../core/db/providers.dart';
import '../../core/model/enums.dart';
import '../../core/model/period.dart';
import '../../core/model/user_settings.dart';
import '../../core/prediction/cycle_status.dart';
import '../../core/prediction/predictor.dart';
import '../../core/theme/colors.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/date_format.dart';
import '../../l10n/labels.dart';
import '../log/log_sheet.dart';
import 'cycle_ring.dart';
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
    if (ovulation && !settings.fertileDisclaimerSeen && !_disclaimerScheduled) {
      _disclaimerScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _showDisclaimer());
    }

    final text = describeStatus(status, l, localeCode);
    final since = daysSinceLastStartOf(status);
    final logs = ref.watch(todayLogsProvider).value ?? const {};
    final summary = logSummary(logs, l, localeCode);
    final open = _openPeriod(settings);

    final hour = ref.watch(clockProvider).now().hour;
    final name = settings.name;
    final greeting = hour >= 5 && hour < 10
        ? (name == null ? l.greetingMorning : l.greetingMorningName(name))
        : hour >= 10 && hour < 18
        ? (name == null ? l.greetingDay : l.greetingDayName(name))
        : (name == null ? l.greetingEvening : l.greetingEveningName(name));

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
              _Chip(label: chip),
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
                onPressed: _openLog,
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
                onPressed: _busy
                    ? null
                    : open == null
                    ? _startPeriod
                    : () => _endPeriod(open),
                child: Text(
                  open == null ? l.periodStarted : l.periodEnded,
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

  void _openLog() => showLogSheet(context, ref.read(todayProvider));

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

  /// Pokaže opozorilo o oceni plodnih dni in si zapomni, da je bilo videno.
  /// Če shranjevanje ne uspe, se opozorilo pokaže znova ob naslednjem odprtju.
  Future<void> _showDisclaimer() async {
    if (!mounted) return;
    final repo = ref.read(settingsRepositoryProvider);
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) => const _DisclaimerSheet(),
    );
    try {
      final current = await repo.load();
      await repo.save(current.copyWith(fertileDisclaimerSeen: true));
    } catch (e, st) {
      if (kDebugMode) debugPrint('Saving disclaimer flag failed: $e\n$st');
    }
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

class _Chip extends StatelessWidget {
  const _Chip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<RitemColors>()!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: c.chip,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: c.onChip,
        ),
      ),
    );
  }
}

class _DisclaimerSheet extends StatelessWidget {
  const _DisclaimerSheet();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(Icons.info_outline, color: c.accentText),
            const SizedBox(height: 16),
            Text(
              l.fertileDisclaimer,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: c.text),
            ),
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l.understood),
            ),
          ],
        ),
      ),
    );
  }
}
