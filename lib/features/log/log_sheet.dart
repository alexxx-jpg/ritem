import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock.dart';
import '../../core/day.dart';
import '../../core/db/log_repository.dart';
import '../../core/db/period_repository.dart';
import '../../core/db/providers.dart';
import '../../core/model/log_category.dart';
import '../../core/model/period.dart';
import '../../core/model/user_settings.dart';
import '../../core/prediction/predictor.dart';
import '../../core/theme/colors.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/date_format.dart';
import '../../l10n/labels.dart';
import 'category_section.dart';
import 'temperature_field.dart';

/// Zapisi za izbrani dan, po kategorijah.
final dayLogsProvider = StreamProvider.autoDispose
    .family<Map<LogCategory, List<String>>, Day>(
      (ref, day) => ref.watch(logRepositoryProvider).watchDay(day),
    );

/// Vrednosti pretoka, ob katerih list ponudi označitev začetka menstruacije.
const _periodFlows = {'light', 'medium', 'heavy'};

/// Odpre spodnji list za beleženje dneva [day]; z [focus] se list odpre
/// pomaknjen na to kategorijo.
Future<void> showLogSheet(BuildContext context, Day day, {LogCategory? focus}) {
  final c = Theme.of(context).extension<RitemColors>()!;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: c.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => LogSheet(day: day, focus: focus),
  );
}

/// Vsebina lista: izbrane kategorije v vrstnem redu enuma in opombe na dnu.
/// Vsak dotik takoj shrani; gumba »Shrani« ni.
class LogSheet extends ConsumerStatefulWidget {
  const LogSheet({super.key, required this.day, this.focus});

  final Day day;

  /// Kategorija, do katere se list pomakne ob odprtju (neobvezno).
  final LogCategory? focus;

  @override
  ConsumerState<LogSheet> createState() => _LogSheetState();
}

class _LogSheetState extends ConsumerState<LogSheet> {
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  // Shranjeni vnaprej: opomba in temperatura se shranita tudi ob zapiranju
  // lista (dispose), ko `ref` in `context` nista več na voljo.
  late final LogRepository _logs;
  late final PeriodRepository _periods;
  late AppLocalizations _l;
  bool _starting = false;
  final _focusKey = GlobalKey();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _logs = ref.read(logRepositoryProvider);
    _periods = ref.read(periodRepositoryProvider);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _l = AppLocalizations.of(context)!;
  }

  /// Ko so vsebine naložene, se enkrat (brez animacije) pomakne na [focus].
  void _scrollToFocus() {
    if (_focused || widget.focus == null) return;
    _focused = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _focusKey.currentContext;
      if (!mounted || ctx == null) return;
      Scrollable.ensureVisible(ctx, alignment: 0.1, duration: Duration.zero);
    });
  }

  /// Izvede zapis; napake pokaže kot obvestilo v listu.
  Future<void> _run(Future<Object?> Function() action) async {
    try {
      await action();
    } on PeriodError catch (e) {
      _snack(periodErrorMessage(_l, e));
    } catch (e, st) {
      if (kDebugMode) debugPrint('Log sheet action failed: $e\n$st');
      _snack(_l.errGeneric);
    }
  }

  void _snack(String text) {
    if (!mounted) return;
    _messenger.currentState?.showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _markPeriodStart() async {
    setState(() => _starting = true);
    final today = ref.read(todayProvider);
    await _run(() => _periods.startPeriod(widget.day, today: today));
    if (mounted) setState(() => _starting = false);
  }

  bool _insidePeriod(List<Period> periods, UserSettings settings, Day today) =>
      periods.any(
        (p) => coversDay(p, widget.day, settings.periodLength, today),
      );

  /// Dan pred [LogSheet.day] je del menstruacije: to je nadaljevanje, ne nov
  /// začetek.
  bool _continuesPeriod(
    List<Period> periods,
    UserSettings settings,
    Day today,
  ) {
    final before = widget.day.addDays(-1);
    return periods.any(
      (p) => coversDay(p, before, settings.periodLength, today),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<RitemColors>()!;
    final localeCode = Localizations.localeOf(context).languageCode;
    final logs = ref.watch(dayLogsProvider(widget.day)).value;
    final settings = ref.watch(settingsProvider).value;
    final periods = ref.watch(periodsProvider).value;
    final today = ref.watch(todayProvider);
    if (logs != null && settings != null && periods != null) {
      _scrollToFocus();
    }

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      minChildSize: 0.3,
      maxChildSize: 0.95,
      builder: (context, scroll) => ScaffoldMessenger(
        key: _messenger,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: logs == null || settings == null || periods == null
              ? const SizedBox.shrink()
              : SingleChildScrollView(
                  controller: scroll,
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          formatLongDate(widget.day, localeCode),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: c.text,
                          ),
                        ),
                      ),
                      for (final cat in LogCategory.values)
                        if (cat != LogCategory.notes &&
                            settings.categories.contains(cat)) ...[
                          const SizedBox(height: 24),
                          if (cat == LogCategory.temperature)
                            TemperatureField(
                              key: cat == widget.focus ? _focusKey : null,
                              initial: logs[cat]?.firstOrNull,
                              onSave: (v) => _run(
                                () => _logs.setTemperature(widget.day, v),
                              ),
                            )
                          else
                            CategorySection(
                              key: cat == widget.focus ? _focusKey : null,
                              category: cat,
                              selected: logs[cat] ?? const [],
                              onToggle: (v) =>
                                  _run(() => _logs.toggle(widget.day, cat, v)),
                            ),
                          if (cat == LogCategory.flow &&
                              (logs[cat] ?? const []).any(
                                _periodFlows.contains,
                              ) &&
                              !_insidePeriod(periods, settings, today) &&
                              !_continuesPeriod(periods, settings, today)) ...[
                            const SizedBox(height: 12),
                            _MarkStartRow(
                              onPressed: _starting ? null : _markPeriodStart,
                            ),
                          ],
                        ],
                      const SizedBox(height: 24),
                      _NotesField(
                        initial: logs[LogCategory.notes]?.firstOrNull,
                        onSave: (text) =>
                            _run(() => _logs.setNote(widget.day, text)),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

/// Ponudba, da se dan označi kot začetek menstruacije (nikoli samodejno).
class _MarkStartRow extends StatelessWidget {
  const _MarkStartRow({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l.markAsPeriodStart,
              style: TextStyle(fontSize: 14, color: c.text),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            key: const Key('mark-period-start'),
            onPressed: onPressed,
            child: Text(l.markPeriodStartAction),
          ),
        ],
      ),
    );
  }
}

/// Večvrstična opomba; shrani 500 ms po zadnji spremembi in ob zaprtju lista.
class _NotesField extends StatefulWidget {
  const _NotesField({required this.initial, required this.onSave});

  final String? initial;
  final Future<void> Function(String? text) onSave;

  @override
  State<_NotesField> createState() => _NotesFieldState();
}

class _NotesFieldState extends State<_NotesField> {
  static const _debounce = Duration(milliseconds: 500);

  late final TextEditingController _controller = TextEditingController(
    text: widget.initial ?? '',
  );
  Timer? _timer;

  void _changed(String _) {
    _timer?.cancel();
    _timer = Timer(_debounce, _flush);
  }

  void _flush() {
    _timer?.cancel();
    _timer = null;
    widget.onSave(_controller.text);
  }

  @override
  void dispose() {
    if (_timer?.isActive ?? false) _flush();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(l.cat_notes),
        TextField(
          key: const Key('notes-field'),
          controller: _controller,
          onChanged: _changed,
          minLines: 3,
          maxLines: 8,
          keyboardType: TextInputType.multiline,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(hintText: l.notesHint),
        ),
      ],
    );
  }
}
