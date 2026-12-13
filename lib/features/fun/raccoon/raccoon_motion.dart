import 'dart:ui';

/// Gibi rakunčka. Ime enuma je ključ v `assets/raccoon/manifest.json`.
enum RaccoonMotion {
  idle,
  blink,
  wave,
  head,
  nose,
  belly,
  tail,
  hop,
  hit,
  bedIdle,
  bedSip,
  cozyIdle,
  cozySip,
  cozyWave,
}

/// Dotikalna območja telesa.
enum RaccoonZone { head, nose, belly, tail }

class MotionInfo {
  const MotionInfo({
    required this.frames,
    required this.loop,
    required this.pingPong,
    required this.hasOutfit,
  });

  final int frames;
  final bool loop;
  final bool pingPong;
  final bool hasOutfit;
}

class RaccoonManifest {
  const RaccoonManifest({
    required this.fps,
    required this.size,
    required this.motions,
    required this.hitboxes,
  });

  final int fps;
  final int size;
  final Map<RaccoonMotion, MotionInfo> motions;

  /// Normalizirani pravokotniki (0..1) glede na velikost izrisa.
  final Map<RaccoonZone, Rect> hitboxes;

  static RaccoonManifest fromJson(Map<String, dynamic> json) {
    final motions = <RaccoonMotion, MotionInfo>{};
    final rawMotions = json['motions'] as Map<String, dynamic>;
    for (final m in RaccoonMotion.values) {
      final raw = rawMotions[m.name] as Map<String, dynamic>?;
      if (raw == null) continue;
      motions[m] = MotionInfo(
        frames: raw['frames'] as int,
        loop: raw['loop'] as bool,
        pingPong: raw['pingPong'] as bool,
        hasOutfit: (raw['layers'] as List).contains('outfit'),
      );
    }
    final boxes = <RaccoonZone, Rect>{};
    final rawBoxes = json['hitboxes'] as Map<String, dynamic>;
    for (final z in RaccoonZone.values) {
      final b = rawBoxes[z.name] as List?;
      if (b == null) continue;
      boxes[z] = Rect.fromLTWH(
        (b[0] as num).toDouble(),
        (b[1] as num).toDouble(),
        (b[2] as num).toDouble(),
        (b[3] as num).toDouble(),
      );
    }
    return RaccoonManifest(
      fps: json['fps'] as int,
      size: json['size'] as int,
      motions: motions,
      hitboxes: boxes,
    );
  }

  /// Območje pod točko [normalized]. Glava se prekriva z ostalimi, zato
  /// vrstni red: nos, trebuh, rep, glava.
  RaccoonZone? zoneAt(Offset normalized) {
    const order = [
      RaccoonZone.nose,
      RaccoonZone.belly,
      RaccoonZone.tail,
      RaccoonZone.head,
    ];
    for (final z in order) {
      if (hitboxes[z]?.contains(normalized) ?? false) return z;
    }
    return null;
  }
}
