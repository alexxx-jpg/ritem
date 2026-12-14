import 'dart:math' as math;

import 'package:flutter/foundation.dart'
    show ValueListenable, visibleForTesting;
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../fun_palette.dart';
import 'scene_rules.dart';

/// Naslikano ozadje prizora (nebo, hribi, kozolec ali soba). Rakunček se
/// položi povrh; stoji na mehki elipsi spodaj na sredini.
class FunSceneBackground extends StatefulWidget {
  const FunSceneBackground({
    super.key,
    required this.scene,
    required this.season,
    required this.sky,
  });

  final RaccoonScene scene;
  final Season season;
  final SkyTone sky;

  @override
  State<FunSceneBackground> createState() => _FunSceneBackgroundState();
}

class _FunSceneBackgroundState extends State<FunSceneBackground>
    with SingleTickerProviderStateMixin {
  static const _flakeCount = 20;

  late final Ticker _ticker;
  final ValueNotifier<double> _seconds = ValueNotifier(0);
  bool _reduce = false;

  bool get _snowing =>
      widget.scene == RaccoonScene.outdoor && widget.season == Season.winter;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((d) => _seconds.value = d.inMicroseconds / 1e6);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = MediaQuery.disableAnimationsOf(context);
    _sync();
  }

  @override
  void didUpdateWidget(FunSceneBackground old) {
    super.didUpdateWidget(old);
    _sync();
  }

  // Ticker pod [TickerMode] se ob skritem zavihku utiša sam.
  void _sync() {
    final run = _snowing && !_reduce;
    if (run && !_ticker.isActive) {
      _ticker.start();
    } else if (!run && _ticker.isActive) {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _seconds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: CustomPaint(
                size: Size.infinite,
                painter: _ScenePainter(
                  scene: widget.scene,
                  season: widget.season,
                  sky: widget.sky,
                ),
              ),
            ),
            if (_snowing && !_reduce)
              CustomPaint(
                size: Size.infinite,
                painter: _SnowPainter(_seconds, _flakeCount),
              ),
          ],
        ),
      ),
    );
  }
}

/// Luna zunaj v načrtu 300 x 380.
/// Desno nad nizkim hribom, pod tedenskim trakom.
const _outdoorMoon = Offset(262, 170);
const _outdoorMoonR = 16.0;

/// Okno sobe in luna v njem (pred zamikom [_windowDy]).
const _windowMoon = Offset(236, 122);
const _windowMoonR = 10.0;
const _windowDy = 55.0;

/// Zgornji rob lune v dp od vrha scene velikosti [size]. Tedenski trak
/// pokriva približno zgornjih 70 dp, zato mora biti luna nižje.
@visibleForTesting
double sceneMoonTop(Size size, {required bool room}) {
  final s = size.width / _ScenePainter._designW;
  final top = room
      ? _windowMoon.dy + _windowDy - _windowMoonR
      : _outdoorMoon.dy - _outdoorMoonR;
  return size.height - (_ScenePainter._designH - top) * s;
}

Color _skyColor(SkyTone t) => switch (t) {
  SkyTone.morning => FunPalette.skyMorning,
  SkyTone.day => FunPalette.skyDay,
  SkyTone.evening => FunPalette.skyEvening,
  SkyTone.night => FunPalette.skyNight,
};

class _ScenePainter extends CustomPainter {
  _ScenePainter({required this.scene, required this.season, required this.sky});

  final RaccoonScene scene;
  final Season season;
  final SkyTone sky;

  static const _designW = 300.0;
  static const _designH = 380.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    if (scene == RaccoonScene.outdoor) {
      _paintOutdoor(canvas, size);
    } else {
      _paintRoom(canvas, size);
    }
    canvas.restore();
  }

  /// Slika je načrtovana na 300 x 380, poravnana na dno in na sredino.
  void _withDesign(Canvas canvas, Size size, void Function() body) {
    final s = size.width / _designW;
    canvas.save();
    canvas.translate(0, size.height - _designH * s);
    canvas.scale(s);
    body();
    canvas.restore();
  }

  void _paintSky(Canvas canvas, Size size, Color base, {double bottom = 0.3}) {
    final lower = Color.lerp(base, FunPalette.hills, bottom)!;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [base, lower],
        ).createShader(Offset.zero & size),
    );
  }

  void _paintOutdoor(Canvas canvas, Size size) {
    _paintSky(canvas, size, _skyColor(sky));
    final winter = season == Season.winter;
    final starry = sky == SkyTone.evening || sky == SkyTone.night;
    _withDesign(canvas, size, () {
      if (starry) {
        _stars(canvas);
        _moon(canvas, _outdoorMoon, _outdoorMoonR);
      }
      // Hribi in zasnežen vrh.
      canvas.drawPath(
        Path()
          ..moveTo(0, 270)
          ..lineTo(60, 200)
          ..lineTo(95, 235)
          ..lineTo(150, 165)
          ..lineTo(205, 225)
          ..lineTo(240, 190)
          ..lineTo(300, 255)
          ..lineTo(300, _designH + 200)
          ..lineTo(0, _designH + 200)
          ..close(),
        Paint()..color = FunPalette.hills,
      );
      canvas.drawPath(
        Path()
          ..moveTo(136, 182)
          ..lineTo(150, 165)
          ..lineTo(164, 182)
          ..lineTo(156, 178)
          ..lineTo(150, 185)
          ..lineTo(144, 178)
          ..close(),
        Paint()..color = winter ? FunPalette.snow : FunPalette.kozolecDark,
      );
      _kozolec(canvas);
      // Ospredje: sneg pozimi, sicer tla v barvi hribov.
      final fg = Path()
        ..moveTo(0, 315)
        ..quadraticBezierTo(80, 285, 160, 308)
        ..quadraticBezierTo(230, 328, 300, 300)
        ..lineTo(300, _designH + 200)
        ..lineTo(0, _designH + 200)
        ..close();
      canvas.drawPath(
        fg,
        Paint()..color = winter ? FunPalette.snow : FunPalette.hills,
      );
      _footShadow(canvas, const Offset(150, 342));
    });
  }

  void _stars(Canvas canvas) {
    const pts = [
      Offset(30, 40),
      Offset(70, 90),
      Offset(110, 30),
      Offset(160, 70),
      Offset(200, 36),
      Offset(270, 60),
      Offset(20, 120),
      Offset(130, 115),
      Offset(285, 150),
      Offset(185, 110),
    ];
    final p = Paint()..color = FunPalette.snow.withValues(alpha: 0.8);
    for (var i = 0; i < pts.length; i++) {
      canvas.drawCircle(pts[i], i.isEven ? 1.4 : 1.0, p);
    }
  }

  void _moon(Canvas canvas, Offset c, double r) {
    canvas.drawCircle(
      c,
      r + 10,
      Paint()
        ..color = FunPalette.snow.withValues(alpha: 0.08)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.saveLayer(
      c.translate(-r - 2, -r - 2) & Size.square(2 * r + 4),
      Paint(),
    );
    canvas.drawCircle(c, r, Paint()..color = FunPalette.snow);
    canvas.drawCircle(
      c.translate(-7, -5),
      r,
      Paint()..blendMode = BlendMode.clear,
    );
    canvas.restore();
  }

  void _kozolec(Canvas canvas) {
    canvas.save();
    canvas.translate(222, 262);
    final light = Paint()..color = FunPalette.kozolecLight;
    for (final x in [0.0, 24.0, 48.0]) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 4, 44), light);
    }
    for (final y in [13.0, 24.0, 35.0]) {
      canvas.drawRect(Rect.fromLTWH(0, y, 52, 2), light);
    }
    canvas.drawPath(
      Path()
        ..moveTo(-7, 2)
        ..lineTo(26, -13)
        ..lineTo(59, 2)
        ..close(),
      Paint()..color = FunPalette.kozolecDark,
    );
    canvas.restore();
  }

  void _footShadow(Canvas canvas, Offset c) {
    canvas.drawOval(
      Rect.fromCenter(center: c, width: 100, height: 14),
      Paint()
        ..color = FunPalette.lavenderLight.withValues(alpha: 0.7)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
  }

  void _paintRoom(Canvas canvas, Size size) {
    final cozy = scene == RaccoonScene.homeCozy;
    final wall = cozy ? FunPalette.skyMorning : FunPalette.roomWallCalm;
    canvas.drawRect(Offset.zero & size, Paint()..color = wall);
    _withDesign(canvas, size, () {
      // Tla.
      canvas.drawRect(
        const Rect.fromLTWH(0, 300, _designW, _designH + 200 - 300),
        Paint()..color = FunPalette.roomFloor,
      );
      canvas.save();
      canvas.translate(0, _windowDy);
      _window(canvas);
      canvas.restore();
      _lights(canvas);
      _lamp(canvas, cozy);
      _footShadow(canvas, const Offset(150, 342));
    });
  }

  void _window(Canvas canvas) {
    final frame = Paint()..color = FunPalette.kozolecDark;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(170, 92, 96, 104),
        const Radius.circular(8),
      ),
      frame,
    );
    const pane = Rect.fromLTWH(177, 99, 82, 90);
    canvas.drawRRect(
      RRect.fromRectAndRadius(pane, const Radius.circular(4)),
      Paint()..color = FunPalette.skyNight,
    );
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(pane, const Radius.circular(4)));
    _moon(canvas, _windowMoon, _windowMoonR);
    if (season == Season.winter) {
      canvas.drawPath(
        Path()
          ..moveTo(177, 175)
          ..quadraticBezierTo(218, 160, 259, 172)
          ..lineTo(259, 189)
          ..lineTo(177, 189)
          ..close(),
        Paint()..color = FunPalette.snow,
      );
      final dots = Paint()..color = FunPalette.snow.withValues(alpha: 0.8);
      for (final o in const [
        Offset(190, 112),
        Offset(205, 135),
        Offset(228, 150),
        Offset(245, 108),
      ]) {
        canvas.drawCircle(o, 1.3, dots);
      }
    } else {
      canvas.drawRect(
        const Rect.fromLTWH(177, 176, 82, 13),
        Paint()..color = FunPalette.hills,
      );
    }
    canvas.restore();
    canvas.drawRect(const Rect.fromLTWH(216, 99, 4, 90), frame);
    canvas.drawRect(const Rect.fromLTWH(177, 142, 82, 4), frame);
  }

  void _lights(Canvas canvas) {
    canvas.drawPath(
      Path()
        ..moveTo(10, 70)
        ..quadraticBezierTo(75, 92, 150, 74)
        ..quadraticBezierTo(220, 56, 292, 70),
      Paint()
        ..color = FunPalette.lightsWire
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    const bulbs = [
      (Offset(40, 79), FunPalette.mustard),
      (Offset(90, 83), FunPalette.coral),
      (Offset(140, 76), FunPalette.turquoise),
      (Offset(190, 73), FunPalette.mustard),
      (Offset(240, 73), FunPalette.coral),
    ];
    for (final (o, c) in bulbs) {
      canvas.drawCircle(
        o,
        8,
        Paint()
          ..color = c.withValues(alpha: 0.25)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawCircle(o, 4, Paint()..color = c);
    }
  }

  void _lamp(Canvas canvas, bool cozy) {
    // Topel sij.
    final glowRect = Rect.fromCenter(
      center: const Offset(54, 210),
      width: cozy ? 190 : 150,
      height: cozy ? 170 : 130,
    );
    canvas.drawOval(
      glowRect,
      Paint()
        ..color = FunPalette.mustard.withValues(alpha: cozy ? 0.16 : 0.1)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 24),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(34, 220, 40, 50),
        const Radius.circular(4),
      ),
      Paint()..color = FunPalette.kozolecDark,
    );
    canvas.drawRect(
      const Rect.fromLTWH(52, 206, 4, 14),
      Paint()..color = FunPalette.lavenderLight,
    );
    canvas.drawPath(
      Path()
        ..moveTo(42, 180)
        ..lineTo(66, 180)
        ..lineTo(74, 206)
        ..lineTo(34, 206)
        ..close(),
      Paint()..color = FunPalette.mustard,
    );
  }

  @override
  bool shouldRepaint(_ScenePainter old) =>
      old.scene != scene || old.season != season || old.sky != sky;
}

class _SnowPainter extends CustomPainter {
  _SnowPainter(this.seconds, this.count) : super(repaint: seconds);

  final ValueListenable<double> seconds;
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    final t = seconds.value;
    final p = Paint()..color = FunPalette.snow.withValues(alpha: 0.85);
    for (var i = 0; i < count; i++) {
      final seed = i * 0.6180339887;
      final x0 = (seed % 1.0) * size.width;
      final speed = 18 + (i % 5) * 7.0;
      final y = (t * speed + (i * 53) % size.height) % size.height;
      final x = x0 + math.sin(t * 0.8 + i) * 8;
      canvas.drawCircle(Offset(x, y), 1.2 + (i % 3) * 0.6, p);
    }
  }

  @override
  bool shouldRepaint(_SnowPainter old) => old.count != count;
}
