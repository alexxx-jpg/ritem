import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../fun_palette.dart';
import '../scene/scene_rules.dart';
import 'raccoon_lines.dart';
import 'raccoon_motion.dart';
import 'raccoon_sprite.dart';

/// Rakunček z odzivi: dotiki con, oblaček s stavkom, kepa pozimi in odziv na
/// shranjen zapis (spec §5.3, tabela dotikov).
///
/// Oder je širok kot prostor, ki ga dobi, in visok kot sličica; oblaček se
/// nariše nad njim, zunaj njegovih meja.
class RaccoonStage extends StatefulWidget {
  const RaccoonStage({
    super.key,
    required this.scene,
    required this.season,
    required this.controller,
  });

  final RaccoonScene scene;
  final Season season;
  final RaccoonSpriteController controller;

  @override
  State<RaccoonStage> createState() => _RaccoonStageState();
}

class _RaccoonStageState extends State<RaccoonStage>
    with SingleTickerProviderStateMixin {
  static const _size = 145.0;
  static const _bubbleTime = Duration(milliseconds: 1800);
  static const _flightTime = Duration(milliseconds: 450);
  static const _button = 48.0;
  static const _buttonInset = 12.0;

  final _picker = LinePicker();
  late final AnimationController _flight = AnimationController(
    vsync: this,
    duration: _flightTime,
  )..addStatusListener(_onFlight);

  late int _celebrations;
  bool _nextWave = false;
  String? _line;
  Timer? _lineTimer;

  bool get _snowball =>
      widget.scene == RaccoonScene.outdoor && widget.season == Season.winter;

  bool get _outfit => outfitFor(widget.scene, widget.season);

  @override
  void initState() {
    super.initState();
    // Proslavitve od prej (preden je oder obstajal) se ne ponovijo.
    _celebrations = widget.controller.celebrations;
    widget.controller.addListener(_onController);
  }

  @override
  void didUpdateWidget(RaccoonStage old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_onController);
      _celebrations = widget.controller.celebrations;
      widget.controller.addListener(_onController);
    }
    if (!_snowball && _flight.isAnimating) {
      _flight.reset();
    }
    if (widget.scene == RaccoonScene.homeCalm && _line != null) {
      _lineTimer?.cancel();
      _line = null;
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onController);
    _lineTimer?.cancel();
    _flight.dispose();
    super.dispose();
  }

  void _onController() {
    final n = widget.controller.celebrations;
    if (n == _celebrations) return;
    _celebrations = n;
    _celebrate();
  }

  void _celebrate() => switch (widget.scene) {
    RaccoonScene.outdoor => _react(RaccoonMotion.hop, RaccoonReaction.logged),
    RaccoonScene.homeCozy => _react(
      RaccoonMotion.cozySip,
      RaccoonReaction.cozyLogged,
    ),
    RaccoonScene.homeCalm => _react(RaccoonMotion.bedSip, null),
  };

  /// Dotik rakunčka; [zone] `null` pomeni dotik izven con (ali »Pobožaj«).
  void _tap(RaccoonZone? zone) {
    switch (widget.scene) {
      case RaccoonScene.outdoor:
        final (m, r) = switch (zone ?? RaccoonZone.head) {
          RaccoonZone.head => (RaccoonMotion.head, RaccoonReaction.head),
          RaccoonZone.nose => (RaccoonMotion.nose, RaccoonReaction.nose),
          RaccoonZone.belly => (RaccoonMotion.belly, RaccoonReaction.belly),
          RaccoonZone.tail => (RaccoonMotion.tail, RaccoonReaction.tail),
        };
        _react(m, r);
      case RaccoonScene.homeCozy:
        final m = _nextWave ? RaccoonMotion.cozyWave : RaccoonMotion.cozySip;
        _nextWave = !_nextWave;
        _react(m, RaccoonReaction.cozyTap);
      case RaccoonScene.homeCalm:
        _react(RaccoonMotion.bedSip, null);
    }
  }

  void _throw() {
    if (!_snowball) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _hit();
      return;
    }
    unawaited(_flight.forward(from: 0));
    setState(() {});
  }

  void _onFlight(AnimationStatus s) {
    if (s != AnimationStatus.completed || !mounted) return;
    _flight.reset();
    _hit();
  }

  void _hit() => _react(RaccoonMotion.hit, RaccoonReaction.snowball);

  /// Odigra gib (ob »zmanjšaj gibanje« ga `RaccoonSprite` takoj zaključi) in
  /// pokaže stavek za [r], če ga ima.
  void _react(RaccoonMotion m, RaccoonReaction? r) {
    widget.controller.play(m);
    if (r == null || !mounted) return;
    final l = AppLocalizations.of(context)!;
    _say(_picker.pick(r, raccoonLines(l, r, outfit: _outfit)));
  }

  void _say(String text) {
    _lineTimer?.cancel();
    _lineTimer = Timer(_bubbleTime, () {
      if (mounted) setState(() => _line = null);
    });
    setState(() => _line = text);
    unawaited(
      SemanticsService.sendAnnouncement(
        View.of(context),
        text,
        Directionality.of(context),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final line = widget.scene == RaccoonScene.homeCalm ? null : _line;
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth.isFinite ? box.maxWidth : _size * 2;
        return SizedBox(
          width: w,
          height: _size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Center(
                child: Semantics(
                  container: true,
                  button: true,
                  label: l.raccoonLabel,
                  onTapHint: l.raccoonPet,
                  onTap: () => _tap(null),
                  child: ExcludeSemantics(
                    child: RaccoonSprite(
                      loop: loopFor(widget.scene),
                      outfit: _outfit,
                      controller: widget.controller,
                      width: _size,
                      onTapZone: _tap,
                    ),
                  ),
                ),
              ),
              if (_snowball)
                Positioned(
                  left: _buttonInset,
                  bottom: 0,
                  child: _SnowballButton(
                    label: l.throwSnowball,
                    onPressed: _throw,
                  ),
                ),
              if (_flight.isAnimating) _flying(w),
              if (line != null)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: _size + 4,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: math.max(120, math.min(260, w - 24)),
                      ),
                      // Oblaček raste navzgor; pri velikem besedilu bi segel
                      // v pas s tednom. Bralnik prebere celoten stavek.
                      child: MediaQuery.withClampedTextScaling(
                        maxScaleFactor: 1.5,
                        child: _Bubble(text: line),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  /// Kepa leti v loku od gumba do glave.
  Widget _flying(double w) {
    const r = 6.0;
    const from = Offset(_buttonInset + _button / 2, _size - _button / 2);
    final to = Offset(w / 2 - 6, _size * 0.4);
    return AnimatedBuilder(
      animation: _flight,
      builder: (context, _) {
        final t = Curves.easeOut.transform(_flight.value);
        final p = Offset.lerp(from, to, t)!;
        final lift = 40 * math.sin(math.pi * t);
        return Positioned(
          left: p.dx - r,
          top: p.dy - lift - r,
          child: const IgnorePointer(
            child: SizedBox(
              key: Key('snowball-flight'),
              width: 2 * r,
              height: 2 * r,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: FunPalette.snow,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SnowballButton extends StatelessWidget {
  const _SnowballButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      onTap: onPressed,
      excludeSemantics: true,
      child: IconButton(
        key: const Key('snowball-button'),
        onPressed: onPressed,
        style: IconButton.styleFrom(
          backgroundColor: FunPalette.tileBacking,
          fixedSize: const Size.square(_RaccoonStageState._button),
        ),
        icon: const Icon(Icons.ac_unit, color: FunPalette.snow, size: 22),
      ),
    );
  }
}

/// Oblaček s stavkom. Bralnik zaslona ga dobi kot obvestilo, zato je sam
/// skrit.
class _Bubble extends StatelessWidget {
  const _Bubble({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: FunPalette.snow,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: FunPalette.tileInk,
            ),
          ),
        ),
      ),
    );
  }
}
