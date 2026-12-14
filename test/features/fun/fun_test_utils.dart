import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/core/model/enums.dart';
import 'package:ritem/core/model/period.dart';
import 'package:ritem/core/model/user_settings.dart';
import 'package:ritem/features/fun/raccoon/raccoon_frames.dart';
import 'package:ritem/features/fun/raccoon/raccoon_motion.dart';
import 'package:ritem/features/fun/raccoon/raccoon_sprite.dart';

import '../../fakes/fake_raccoon_frames.dart';
import '../../helpers.dart';

/// Slog Fun z že videnim opozorilom o plodnih dneh.
const funSeen = UserSettings(
  onboardingDone: true,
  style: VisualStyle.fun,
  fertileDisclaimerSeen: true,
);

/// Najde vozlišče s celotno oznako [label], ne le z njenim začetkom.
Finder semanticsExact(String label) =>
    find.bySemanticsLabel(RegExp('^${RegExp.escape(label)}\$'));

/// Aplikacija v slogu Fun z lažnimi sličicami rakunčka in brez animacij.
Future<TestHarness> pumpFun(
  WidgetTester t, {
  UserSettings settings = funSeen,
  List<Period> periods = const [],
  DateTime? now,
  List<Override> extra = const [],
}) {
  reduceMotion(t);
  return pumpTestApp(
    t,
    settings: settings,
    periods: periods,
    now: now,
    overrides: (_) => [
      raccoonFramesProvider.overrideWithValue(FakeRaccoonFrames()),
      ...extra,
    ],
  );
}

/// Zabeleži vsak gib, ki ga kdorkoli zahteva od krmilnika (tudi takrat, ko
/// ga »zmanjšaj gibanje« takoj zaključi).
List<RaccoonMotion> recordMotions(RaccoonSpriteController c) {
  final seen = <RaccoonMotion>[];
  var handled = c.requests;
  c.addListener(() {
    if (c.requests == handled) return;
    handled = c.requests;
    seen.add(c.lastRequested!);
  });
  return seen;
}

/// Izrisana velikost pisave besedila [text]: velikost × povečava pisave ×
/// pomanjšava (npr. v [FittedBox]).
double renderedFontSize(WidgetTester t, Finder text) {
  final p = t.renderObject<RenderParagraph>(text);
  final fit = t.getRect(text).width / p.size.width;
  return fit * p.textScaler.scale(p.text.style!.fontSize!);
}
