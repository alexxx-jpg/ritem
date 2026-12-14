import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock.dart';
import '../../core/db/providers.dart';
import '../../core/theme/colors.dart';
import '../../core/widgets/fitted_label.dart';
import '../../l10n/app_localizations.dart';
import '../fun/fun_palette.dart';
import '../today/today_providers.dart';
import 'pick_tips.dart';
import 'tip.dart';
import 'tip_sheet.dart';
import 'tips_repository.dart';

/// Razdelek »Moji nasveti · Danes« na zaslonu Danes (samo slog Fun):
/// vodoravni seznam do štirih kartic. Brez nasvetov (ali med nalaganjem in
/// ob napaki) se razdelek ne pokaže.
class TipCards extends ConsumerWidget {
  const TipCards({super.key});

  static const cardWidth = 118.0;
  static const cardHeight = 150.0;

  /// Najširša kartica pri veliki pisavi.
  static const maxCardWidth = 200.0;

  /// Širina kartice: raste s pisavo (od [cardWidth] do [maxCardWidth]), da
  /// naslov pri veliki pisavi ostane berljivo velik.
  static double widthFor(TextScaler scaler) =>
      scaler.scale(cardWidth).clamp(cardWidth, maxCardWidth);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = Localizations.localeOf(context).languageCode;
    final all = ref.watch(tipsProvider(lang)).value;
    final status = ref.watch(cycleStatusProvider).value;
    final settings = ref.watch(settingsProvider).value;
    final logs = ref.watch(todayLogsProvider).value;
    final today = ref.watch(todayProvider);
    // Brez utripanja: nič, dokler niso znani vsi vhodi (tudi današnji vnosi).
    if (all == null || status == null || settings == null || logs == null) {
      return const SizedBox.shrink();
    }
    final tips = pickTips(
      all,
      status: status,
      mode: settings.mode,
      logs: logs,
      today: today,
    );
    if (tips.isEmpty) return const SizedBox.shrink();

    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    final height = math.max(
      cardHeight,
      MediaQuery.textScalerOf(context).scale(cardHeight),
    );
    return Column(
      key: const Key('tip-cards'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 10),
          child: Semantics(
            header: true,
            child: Text.rich(
              TextSpan(
                text: l.tipsTitle,
                children: [
                  TextSpan(
                    text: ' · ${l.tipsToday}',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: c.text,
              ),
            ),
          ),
        ),
        SizedBox(
          height: height,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            itemCount: tips.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, i) => _TipCard(tip: tips[i]),
          ),
        ),
      ],
    );
  }
}

/// Barva kartice nasveta po `Tip.color`.
Color tipCardColor(Tip tip) =>
    FunPalette.tipCards[tip.color.clamp(0, FunPalette.tipCards.length - 1)];

/// Temnejši odtenek za ilustracijo nasveta.
Color tipInkColor(Tip tip) =>
    FunPalette.tipInks[tip.color.clamp(0, FunPalette.tipInks.length - 1)];

class _TipCard extends StatelessWidget {
  const _TipCard({required this.tip});

  final Tip tip;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final scaler = MediaQuery.textScalerOf(context);
    final bg = tipCardColor(tip);
    void open() => showTipSheet(context, tip);
    return Semantics(
      container: true,
      button: true,
      label: l.tipCardA11y(tip.source.name, tip.title),
      onTap: open,
      excludeSemantics: true,
      child: SizedBox(
        key: Key('tip-card-${tip.id}'),
        width: TipCards.widthFor(scaler),
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: open,
            child: Stack(
              children: [
                Positioned(
                  right: 10,
                  bottom: 14 + scaler.scale(12),
                  child: TipIllustration(tip: tip, size: 44),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: FittedLabel(
                          label: tip.title,
                          textAlign: TextAlign.start,
                          alignment: AlignmentDirectional.topStart,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.2,
                            fontWeight: FontWeight.w800,
                            color: FunPalette.tileInk,
                          ),
                        ),
                      ),
                      Text(
                        tip.source.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: FunPalette.tileInk.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Majhna ilustracija nasveta (oblika po `Tip.icon`) v temnejšem odtenku
/// barve kartice. Okrasna: bralnik je ne prebere.
class TipIllustration extends StatelessWidget {
  const TipIllustration({super.key, required this.tip, required this.size});

  final Tip tip;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: _TipIconPainter(
        icon: tip.icon,
        ink: tipInkColor(tip),
        hole: tipCardColor(tip),
      ),
    ),
  );
}

/// Riše [icon] v mreži 44 × 44 (kot v osnutku).
class _TipIconPainter extends CustomPainter {
  const _TipIconPainter({
    required this.icon,
    required this.ink,
    required this.hole,
  });

  final String icon;
  final Color ink;

  /// Barva »lukenj« (podlaga kartice).
  final Color hole;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 44, size.height / 44);
    final fill = Paint()..color = ink;
    final stroke = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 4;
    final holeFill = Paint()..color = hole;
    switch (icon) {
      case 'moon':
        canvas.drawPath(
          Path.combine(
            PathOperation.difference,
            Path()..addOval(
              Rect.fromCircle(center: const Offset(20, 23), radius: 14),
            ),
            Path()..addOval(
              Rect.fromCircle(center: const Offset(29, 16), radius: 12),
            ),
          ),
          fill,
        );
      case 'drop':
        canvas.drawPath(
          Path()
            ..moveTo(22, 6)
            ..cubicTo(27.5, 13.5, 33, 20, 33, 26)
            ..arcToPoint(
              const Offset(11, 26),
              radius: const Radius.circular(11),
            )
            ..cubicTo(11, 20, 16.5, 13.5, 22, 6)
            ..close(),
          fill,
        );
      case 'leaf':
        canvas.drawPath(
          Path()
            ..moveTo(9, 35)
            ..cubicTo(7, 18, 20, 8, 36, 8)
            ..cubicTo(37, 25, 26, 37, 9, 35)
            ..close(),
          fill,
        );
        canvas.drawLine(
          const Offset(11, 33),
          const Offset(28, 16),
          stroke
            ..color = hole
            ..strokeWidth = 2.5,
        );
      case 'wave':
        canvas.drawPath(
          Path()
            ..moveTo(8, 30)
            ..cubicTo(14, 16, 30, 16, 36, 30),
          stroke..strokeWidth = 5,
        );
        canvas.drawPath(
          Path()
            ..moveTo(14, 36)
            ..cubicTo(18, 28, 26, 28, 30, 36),
          stroke..strokeWidth = 4,
        );
      case 'heart':
        canvas.drawPath(
          Path()
            ..moveTo(22, 37)
            ..cubicTo(14, 32, 7, 25, 7, 17)
            ..cubicTo(7, 8, 18, 6, 22, 13)
            ..cubicTo(26, 6, 37, 8, 37, 17)
            ..cubicTo(37, 25, 30, 32, 22, 37)
            ..close(),
          fill,
        );
      case 'sun':
        canvas.drawCircle(const Offset(22, 22), 8, fill);
        stroke.strokeWidth = 3;
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          final d = Offset(math.cos(a), math.sin(a));
          canvas.drawLine(
            const Offset(22, 22) + d * 12,
            const Offset(22, 22) + d * 17,
            stroke,
          );
        }
      case 'cup':
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(9, 15, 21, 20),
            const Radius.circular(6),
          ),
          fill,
        );
        canvas.drawArc(
          const Rect.fromLTWH(25, 18, 11, 11),
          -math.pi / 2,
          math.pi,
          false,
          stroke..strokeWidth = 3.5,
        );
        canvas.drawLine(const Offset(7, 38), const Offset(32, 38), stroke);
      default: // 'circle'
        canvas.drawCircle(const Offset(22, 22), 14, fill);
        canvas.drawCircle(const Offset(22, 22), 6, holeFill);
    }
  }

  @override
  bool shouldRepaint(_TipIconPainter old) =>
      old.icon != icon || old.ink != ink || old.hole != hole;
}
