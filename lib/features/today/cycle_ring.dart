import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/colors.dart';
import '../../l10n/app_localizations.dart';

/// Krog cikla: sled v barvi površine, lok napredka v barvi poudarka.
/// Pri [cycleDay] `null` prikaže le sled in ikono lune.
class CycleRing extends StatelessWidget {
  const CycleRing({super.key, required this.cycleDay, required this.progress});

  final int? cycleDay;
  final double progress;

  static const double size = 140;
  static const double stroke = 10;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<RitemColors>()!;
    final l = AppLocalizations.of(context)!;
    final day = cycleDay;
    final target = day == null ? 0.0 : progress.clamp(0.0, 1.0);
    final ring = TweenAnimationBuilder<double>(
      tween: Tween(end: target),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => CustomPaint(
        painter: _RingPainter(track: c.surface, arc: c.accent, progress: value),
        child: child,
      ),
      child: SizedBox.square(
        dimension: size,
        child: Center(
          child: day == null
              ? Icon(Icons.dark_mode_outlined, size: 36, color: c.accent)
              : FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.all(stroke * 2),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l.cycleDayLabel,
                          style: TextStyle(
                            fontSize: 13,
                            color: c.textSecondary,
                          ),
                        ),
                        Text(
                          '$day',
                          style: TextStyle(
                            fontSize: 40,
                            height: 1.1,
                            fontWeight: FontWeight.w700,
                            color: c.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
    if (day == null) return ExcludeSemantics(child: ring);
    return Semantics(
      label: l.cycleDayA11y(day),
      excludeSemantics: true,
      child: ring,
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.track,
    required this.arc,
    required this.progress,
  });

  final Color track;
  final Color arc;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const s = CycleRing.stroke;
    final rect = (Offset.zero & size).deflate(s / 2);
    canvas.drawArc(
      rect,
      0,
      2 * math.pi,
      false,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = s,
    );
    if (progress <= 0) return;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()
        ..color = arc
        ..style = PaintingStyle.stroke
        ..strokeWidth = s
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.track != track || old.arc != arc;
}
