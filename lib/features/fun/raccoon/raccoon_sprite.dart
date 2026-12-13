import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'raccoon_frames.dart';
import 'raccoon_motion.dart';

/// Krmili gibe [RaccoonSprite] od zunaj.
class RaccoonSpriteController extends ChangeNotifier {
  RaccoonMotion? _playing;
  int _requests = 0;
  int _celebrations = 0;

  RaccoonMotion? _lastRequested;

  RaccoonMotion? get playing => _playing;
  int get celebrations => _celebrations;

  /// Zadnji zahtevani gib, tudi ko je že končan (ali ga je »zmanjšaj
  /// gibanje« takoj zaključil).
  @visibleForTesting
  RaccoonMotion? get lastRequested => _lastRequested;

  /// Število zahtev [play] doslej.
  @visibleForTesting
  int get requests => _requests;

  /// Prekine trenutni gib in enkrat odigra [m].
  void play(RaccoonMotion m) {
    _playing = m;
    _lastRequested = m;
    _requests++;
    notifyListeners();
  }

  /// Samo sporoči, da je treba proslaviti; gib izbere `RaccoonStage`.
  void celebrate() {
    _celebrations++;
    notifyListeners();
  }

  void _finish(RaccoonMotion m) {
    if (_playing != m) return;
    _playing = null;
    notifyListeners();
  }
}

class RaccoonSprite extends ConsumerStatefulWidget {
  const RaccoonSprite({
    super.key,
    required this.loop,
    required this.outfit,
    required this.controller,
    this.width = 145,
    this.onTapZone,
    this.onMotionEnd,
    this.random,
  });

  final RaccoonMotion loop;
  final bool outfit;
  final RaccoonSpriteController controller;
  final double width;
  final void Function(RaccoonZone? zone)? onTapZone;
  final void Function(RaccoonMotion m)? onMotionEnd;

  /// Za teste: vir naključja za mežikanje.
  final Random? random;

  @override
  ConsumerState<RaccoonSprite> createState() => _RaccoonSpriteState();
}

/// Dekodirane sličice enega giba; plasti po vrsti (body, outfit).
class _Clip {
  _Clip(this.layers);
  final List<List<ui.Image>> layers;

  void dispose() {
    for (final l in layers) {
      for (final i in l) {
        i.dispose();
      }
    }
  }
}

class _RaccoonSpriteState extends ConsumerState<RaccoonSprite>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  late final Random _random = widget.random ?? Random();
  late RaccoonSpriteController _controller;

  RaccoonManifest? _manifest;
  bool _failed = false;
  bool _reduce = false;
  double _dpr = 1;

  // Dekodirano: največ zanka, ki jo kažemo, in en dodatni gib.
  final Map<RaccoonMotion, _Clip> _clips = {};
  final Map<RaccoonMotion, Future<_Clip?>> _loading = {};
  int _gen = 0;

  RaccoonMotion? _current;
  bool _oneShot = false;
  RaccoonMotion? _userMotion;
  RaccoonMotion? _extra; // zadnji dodatni gib ostane dekodiran
  int _frame = 0;
  int _handledRequest = 0;
  Duration _now = Duration.zero;
  Duration _start = Duration.zero;
  Duration? _nextBlink;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _controller = widget.controller..addListener(_onController);
    _handledRequest = _controller._requests;
    unawaited(_init());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _dpr = MediaQuery.devicePixelRatioOf(context);
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce != _reduce) {
      _reduce = reduce;
      if (reduce && _oneShot) _endOneShot();
      _syncTicker();
    }
  }

  @override
  void didUpdateWidget(RaccoonSprite old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_onController);
      _controller = widget.controller..addListener(_onController);
      _handledRequest = _controller._requests;
    }
    if (old.outfit != widget.outfit) {
      _resetClips();
      unawaited(_showLoop());
    } else if (old.loop != widget.loop && _manifest != null) {
      if (_oneShot) {
        unawaited(_ensure(widget.loop));
      } else {
        unawaited(_showLoop());
      }
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onController);
    _ticker.dispose();
    _gen++;
    for (final c in _clips.values) {
      c.dispose();
    }
    _clips.clear();
    super.dispose();
  }

  void _fail(Object e) {
    if (kDebugMode) debugPrint('RaccoonSprite: $e');
    if (_failed) return;
    _failed = true;
    if (_ticker.isActive) _ticker.stop();
    if (mounted) setState(() {});
  }

  Future<void> _init() async {
    try {
      _manifest = await ref.read(raccoonFramesProvider).manifest();
    } catch (e) {
      _fail(e);
      return;
    }
    if (!mounted) return;
    await _showLoop();
    if (mounted && _controller.playing != null) {
      _onController();
    }
  }

  void _resetClips() {
    _gen++;
    final old = _clips.values.toList();
    _clips.clear();
    _loading.clear();
    _current = null;
    _extra = null;
    _oneShot = false;
    _frame = 0;
    _disposeLater(old);
    final pending = _userMotion ?? _controller.playing;
    _userMotion = null;
    if (pending != null) {
      // Ne obveščaj sredi gradnje; gib je bil prekinjen, zato ga zaključi.
      scheduleMicrotask(() {
        if (!mounted) return;
        _controller._finish(pending);
        widget.onMotionEnd?.call(pending);
      });
    }
  }

  void _disposeLater(List<_Clip> clips) {
    if (clips.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final c in clips) {
        c.dispose();
      }
    });
  }

  /// Obdrži samo trenutno zanko in prikazani gib.
  void _evict() {
    final keep = {widget.loop, _current, _extra};
    final drop = _clips.keys.where((m) => !keep.contains(m)).toList();
    final gone = <_Clip>[];
    for (final m in drop) {
      gone.add(_clips.remove(m)!);
      _loading.remove(m);
    }
    _disposeLater(gone);
  }

  Future<_Clip?> _ensure(RaccoonMotion m) {
    final have = _clips[m];
    if (have != null) return SynchronousFuture(have);
    return _loading[m] ??= _load(m);
  }

  Future<_Clip?> _load(RaccoonMotion m) async {
    final gen = _gen;
    final manifest = _manifest!;
    final info = manifest.motions[m];
    if (info == null) {
      _fail('missing motion ${m.name}');
      return null;
    }
    final frames = ref.read(raccoonFramesProvider);
    final cacheWidth = (widget.width * _dpr).ceil();
    final layers = ['body', if (widget.outfit && info.hasOutfit) 'outfit'];
    Object? error;
    final loaded = <List<ui.Image?>>[];
    for (final layer in layers) {
      loaded.add(
        await Future.wait([
          for (var i = 0; i < info.frames; i++)
            frames
                .frame(m, layer, i, cacheWidth: cacheWidth)
                .then<ui.Image?>((v) => v)
                .catchError((Object e) {
                  error = e;
                  return null;
                }),
        ]),
      );
    }
    void discard() {
      for (final l in loaded) {
        for (final i in l) {
          i?.dispose();
        }
      }
    }

    if (error != null) {
      discard();
      if (gen == _gen && mounted) _fail(error!);
      return null;
    }
    if (gen != _gen || !mounted) {
      discard();
      return null;
    }
    final clip = _Clip([
      for (final l in loaded) [for (final i in l) i!],
    ]);
    _clips[m] = clip;
    _loading.remove(m);
    return clip;
  }

  Future<void> _showLoop() async {
    final m = widget.loop;
    final clip = await _ensure(m);
    if (clip == null || !mounted || widget.loop != m || _oneShot) return;
    setState(() {
      _current = m;
      _frame = 0;
      _start = _now;
    });
    _evict();
    _syncTicker();
  }

  void _syncTicker() {
    final shouldRun = !_reduce && !_failed && _current != null;
    if (shouldRun && !_ticker.isActive) {
      _now = Duration.zero;
      _start = Duration.zero;
      _nextBlink = null;
      _ticker.start();
    } else if (!shouldRun && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _onController() {
    if (_controller._requests == _handledRequest) return;
    _handledRequest = _controller._requests;
    final m = _controller.playing;
    if (m == null) return;
    if (_reduce) {
      _controller._finish(m);
      widget.onMotionEnd?.call(m);
      return;
    }
    if (_manifest == null) return; // _init pokliče znova
    unawaited(_play(m, user: true));
  }

  Future<void> _play(RaccoonMotion m, {required bool user}) async {
    final clip = await _ensure(m);
    if (clip == null || !mounted || _reduce) return;
    if (user) {
      if (_controller.playing != m) return;
      _userMotion = m;
    } else if (_oneShot || _userMotion != null || _current != widget.loop) {
      return;
    }
    setState(() {
      _current = m;
      if (m != widget.loop) _extra = m;
      _oneShot = true;
      _frame = 0;
      _start = _now;
    });
    _evict();
    _syncTicker();
  }

  void _endOneShot() {
    final ended = _current;
    final user = _userMotion;
    _oneShot = false;
    _userMotion = null;
    _frame = 0;
    _start = _now;
    final loop = _clips[widget.loop];
    if (loop != null) {
      _current = widget.loop;
      if (mounted) setState(() {});
      _evict();
    } else {
      _current = null;
      unawaited(_showLoop());
    }
    if (user != null && ended == user) {
      _controller._finish(user);
      widget.onMotionEnd?.call(user);
    }
  }

  void _onTick(Duration elapsed) {
    _now = elapsed;
    final manifest = _manifest;
    final current = _current;
    if (manifest == null || current == null) return;
    final info = manifest.motions[current];
    if (info == null) return;
    final idx = (elapsed - _start).inMicroseconds * manifest.fps ~/ 1000000;
    if (_oneShot) {
      if (idx >= info.frames) {
        _endOneShot();
      } else if (idx != _frame) {
        setState(() => _frame = idx);
      }
      return;
    }
    final n = info.frames;
    var f = idx % n;
    if (info.pingPong && n > 1) {
      final period = 2 * (n - 1);
      final p = idx % period;
      f = p < n ? p : period - p;
    }
    if (f != _frame) setState(() => _frame = f);
    if (current == RaccoonMotion.idle && widget.loop == RaccoonMotion.idle) {
      final due = _nextBlink ??= elapsed + _blinkDelay();
      if (elapsed >= due) {
        _nextBlink = elapsed + _blinkDelay();
        unawaited(_play(RaccoonMotion.blink, user: false));
      }
    }
  }

  Duration _blinkDelay() =>
      Duration(milliseconds: 3000 + _random.nextInt(3001));

  @override
  Widget build(BuildContext context) {
    final w = widget.width;
    final manifest = _manifest;
    final clip = _current == null ? null : _clips[_current];
    if (_failed || manifest == null || clip == null) {
      return SizedBox(width: w, height: w);
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: (d) {
        final size = context.size;
        if (size == null || size.isEmpty) return;
        widget.onTapZone?.call(
          manifest.zoneAt(
            Offset(
              d.localPosition.dx / size.width,
              d.localPosition.dy / size.height,
            ),
          ),
        );
      },
      child: SizedBox(
        width: w,
        height: w,
        child: Stack(
          children: [
            for (final layer in clip.layers)
              RawImage(
                image: layer[min(_frame, layer.length - 1)],
                width: w,
                height: w,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.medium,
              ),
          ],
        ),
      ),
    );
  }
}
