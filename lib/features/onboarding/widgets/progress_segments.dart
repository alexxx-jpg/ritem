import 'package:material_ui/material_ui.dart';

import '../../../core/theme/colors.dart';

/// Vrstica napredka: [count] segmentov, do vključno [current] v poudarku.
class ProgressSegments extends StatelessWidget {
  const ProgressSegments({
    super.key,
    required this.count,
    required this.current,
  });

  final int count;

  /// Indeks trenutnega koraka (od 0).
  final int current;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<RitemColors>()!;
    return Semantics(
      label: '${current + 1} / $count',
      child: ExcludeSemantics(
        child: Row(
          children: [
            for (var i = 0; i < count; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 4,
                  decoration: BoxDecoration(
                    color: i <= current ? c.accent : c.surface,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
