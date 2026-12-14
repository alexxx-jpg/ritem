import 'package:material_ui/material_ui.dart';

/// Besedilo, ki se pri veliki pisavi pomanjša v razpoložljiv prostor,
/// namesto da bi bilo odrezano ali prelomljeno sredi besede: postavi se
/// vsaj v širino najdaljše besede, nato ga [FittedBox] pomanjša.
class FittedLabel extends StatelessWidget {
  const FittedLabel({
    super.key,
    required this.label,
    required this.style,
    this.maxLines,
    this.textAlign = TextAlign.center,
    this.alignment = Alignment.center,
  });

  final String label;
  final TextStyle style;
  final int? maxLines;
  final TextAlign textAlign;

  /// Poravnava pomanjšanega besedila v prostoru.
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    final effective = DefaultTextStyle.of(context).style.merge(style);
    return LayoutBuilder(
      builder: (context, box) {
        var widest = 0.0;
        for (final word in label.split(' ')) {
          final painter = TextPainter(
            text: TextSpan(text: word, style: effective),
            textScaler: scaler,
            textDirection: direction,
            maxLines: 1,
          )..layout();
          if (painter.width > widest) widest = painter.width;
          painter.dispose();
        }
        final width = box.maxWidth > widest
            ? box.maxWidth
            : widest.ceilToDouble();
        return SizedBox(
          width: box.maxWidth,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: alignment,
            child: SizedBox(
              width: width,
              child: Text(
                label,
                textAlign: textAlign,
                maxLines: maxLines,
                style: style,
              ),
            ),
          ),
        );
      },
    );
  }
}
