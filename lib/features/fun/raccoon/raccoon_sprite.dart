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
    this.preload,
  });

  final RaccoonMotion loop;
  final bool outfit;
  final RaccoonSpriteController controller;
  final double width;
  final void Function(RaccoonZone? zone)? onTapZone;
  final void Function(RaccoonMotion m)? onMotionEnd;

  /// Za teste: vir naključja za mežikanje.
  @visibleForTesting
  final Random? random;

  /// Gib, ki se dekodira vnaprej (npr. poskok ob koncu čarovnika).
  final RaccoonMotion? preload;

  @override
  ConsumerState<RaccoonSprite> createState() => _RaccoonSpriteState();
}

/// Dekodirane sličice enega giba; plasti (body, outfit) so ob nalaganju
/// zlite v eno sliko na sličico.
class _Clip {
  _Clip(this.frames, {required this.complete});
  final List<ui.Image> frames;

  /// `false`, ko je pri »zmanjšaj gibanje« naložena le prva sličica.
  final bool complete;

  void dispose() {
    for (final i in frames) {
      i.dispose();
    }
  }
}

/// Zlije plasti ene sličice v eno sliko širine [width] in sprosti plasti.
ui.Image _flatten(List<ui.Image> parts, int width) {
  if (parts.length == 1) return parts.single;
  final first = parts.first;
  final height = max(1, (width * first.height / first.width).round());
  final dst = Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble());
  final paint = Paint()..filterQuality = FilterQuality.medium;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  for (final p in parts) {
    canvas.drawImageRect(
      p,
      Rect.fromLTWH(0, 0, p.width.toDouble(), p.height.toDouble()),
      dst,
      paint,
    );
  }
  final picture = recorder.endRecording();
  final image = picture.toImageSync(width, height);
  picture.dispose();
  for (final p in parts) {
    p.dispose();
  }
  return image;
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
      // Pri »zmanjšaj gibanje« je naložena le prva sličica zanke.
      if (!reduce && _manifest != null && !_oneShot) unawaited(_showLoop());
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
      unawaited(_showLoop().then((_) => _preload()));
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
    if (!mounted) return;
    // Zahteva, ki je prišla pred manifestom, se odigra zdaj.
    _playRequested();
    unawaited(_preload());
  }

  Future<void> _preload() async {
    final m = widget.preload;
    if (m == null || _reduce || !mounted || _failed) return;
    final clip = await _ensure(m);
    if (clip == null || !mounted) return;
    if (m != widget.loop && m != RaccoonMotion.blink) _extra = m;
    _evict();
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

  /// Obdrži samo trenutno zanko (z mežikom ob `idle`) in prikazani gib.
  void _evict() {
    final keep = {
      widget.loop,
      if (widget.loop == RaccoonMotion.idle) RaccoonMotion.blink,
      _current,
      _extra,
    };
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
    if (have != null && (have.complete || _reduce)) {
      return SynchronousFuture(have);
    }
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
    final cacheWidth = min((widget.width * _dpr).ceil(), manifest.size);
    final count = _reduce ? 1 : info.frames;
    final layers = ['body', if (widget.outfit && info.hasOutfit) 'outfit'];
    Object? error;
    final loaded = <List<ui.Image?>>[];
    for (final layer in layers) {
      loaded.add(
        await Future.wait([
          for (var i = 0; i < count; i++)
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
      for (var i = 0; i < count; i++)
        _flatten([for (final l in loaded) l[i]!], cacheWidth),
    ], complete: count == info.frames);
    final old = _clips[m];
    _clips[m] = clip;
    _loading.remove(m);
    if (old != null && old != clip) {
      // Prikazana je lahko še stara; sprosti jo po naslednji sličici.
      if (_current == m) setState(() {});
      _disposeLater([old]);
    }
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
    if (!clip.complete && !_reduce) unawaited(_showLoop());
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
    _playRequested();
  }

  void _playRequested() {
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
      if (m != widget.loop && m != RaccoonMotion.blink) _extra = m;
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
    final frames = clip.frames;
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
      child: RepaintBoundary(
        child: SizedBox(
          width: w,
          height: w,
          child: RawImage(
            image: frames[min(_frame, frames.length - 1)],
            width: w,
            height: w,
            fit: BoxFit.fill,
            filterQuality: FilterQuality.medium,
          ),
        ),
      ),
    );
  }
}
