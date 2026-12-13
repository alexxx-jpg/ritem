import 'dart:ui' as ui;

import 'package:ritem/features/fun/raccoon/raccoon_frames.dart';
import 'package:ritem/features/fun/raccoon/raccoon_motion.dart';

/// Ponaredek sličic: 1 x 1 slike, vsi gibi po 3 sličice, hitboxi kot v
/// resničnem manifestu.
class FakeRaccoonFrames implements RaccoonFrames {
  FakeRaccoonFrames({this.failManifest = false});

  final bool failManifest;

  /// Število klicev `frame()`.
  int loads = 0;

  /// Vsi klici `frame()` kot `motion/layer`.
  final List<String> requested = [];

  static const _loops = {
    RaccoonMotion.idle,
    RaccoonMotion.bedIdle,
    RaccoonMotion.cozyIdle,
  };
  static const _noOutfit = {
    RaccoonMotion.bedIdle,
    RaccoonMotion.bedSip,
    RaccoonMotion.cozyIdle,
    RaccoonMotion.cozySip,
    RaccoonMotion.cozyWave,
  };

  @override
  Future<RaccoonManifest> manifest() async {
    if (failManifest) throw StateError('manifest');
    return RaccoonManifest.fromJson({
      'fps': 15,
      'size': 440,
      'motions': {
        for (final m in RaccoonMotion.values)
          m.name: {
            'frames': 3,
            'loop': _loops.contains(m),
            'pingPong': _loops.contains(m),
            'layers': _noOutfit.contains(m) ? ['body'] : ['body', 'outfit'],
          },
      },
      'hitboxes': {
        'head': [0.17, 0.188, 0.562, 0.53],
        'nose': [0.358, 0.571, 0.147, 0.099],
        'belly': [0.321, 0.663, 0.242, 0.256],
        'tail': [0.506, 0.48, 0.252, 0.422],
      },
    });
  }

  @override
  Future<ui.Image> frame(
    RaccoonMotion m,
    String layer,
    int index, {
    required int cacheWidth,
  }) async {
    loads++;
    requested.add('${m.name}/$layer');
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(1, 1);
    picture.dispose();
    return image;
  }
}
