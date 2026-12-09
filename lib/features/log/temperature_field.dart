import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/model/log_category.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import 'category_section.dart';

/// Prebere temperaturo z vejico ali piko; `null`, če besedilo ni število.
double? parseTemperature(String text) =>
    double.tryParse(text.trim().replaceAll(',', '.'));

/// Polje za bazalno temperaturo. Shrani ob potrditvi in ob izgubi fokusa;
/// vrednost izven [kMinTemperature]–[kMaxTemperature] ali neštevilka pokaže
/// napako in se ne shrani; prazno polje temperaturo izbriše.
class TemperatureField extends StatefulWidget {
  const TemperatureField({
    super.key,
    required this.initial,
    required this.onSave,
  });

  /// Shranjena vrednost (npr. `'36.55'`) ali `null`.
  final String? initial;
  final Future<void> Function(double? celsius) onSave;

  @override
  State<TemperatureField> createState() => _TemperatureFieldState();
}

class _TemperatureFieldState extends State<TemperatureField> {
  late final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();
  bool _formatted = false;
  bool _invalid = false;
  bool _closing = false;
  String? _lastSaved;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) _commit();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_formatted) return;
    _formatted = true;
    final v = double.tryParse(widget.initial ?? '');
    if (v != null) {
      final locale = Localizations.localeOf(context).languageCode;
      _controller.text = NumberFormat('0.00', locale).format(v);
    }
    _lastSaved = _controller.text.trim();
  }

  void _commit() {
    final text = _controller.text.trim();
    final v = parseTemperature(text);
    final valid =
        text.isEmpty ||
        (v != null && v >= kMinTemperature && v <= kMaxTemperature);
    if (mounted && !_closing && _invalid == valid) {
      setState(() => _invalid = !valid);
    }
    if (!valid || _lastSaved == text) return;
    _lastSaved = text;
    widget.onSave(text.isEmpty ? null : v);
  }

  @override
  void dispose() {
    _closing = true;
    _commit(); // list se zapira z neshranjeno vrednostjo
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(categoryLabel(l, LogCategory.temperature)),
        TextField(
          key: const Key('temperature-field'),
          controller: _controller,
          focusNode: _focus,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _commit(),
          decoration: InputDecoration(
            hintText: l.temperatureHint,
            suffixText: '°C',
            errorText: _invalid ? l.errTemperatureRange : null,
            errorMaxLines: 2,
          ),
        ),
      ],
    );
  }
}
