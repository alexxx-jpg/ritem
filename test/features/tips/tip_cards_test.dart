import 'dart:async';

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderScope;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ritem/core/clock.dart';
import 'package:ritem/core/model/enums.dart';
import 'package:ritem/core/model/log_category.dart';
import 'package:ritem/core/model/user_settings.dart';
import 'package:ritem/core/theme/colors.dart';
import 'package:ritem/features/fun/fun_palette.dart';
import 'package:ritem/features/fun/fun_today.dart';
import 'package:ritem/features/fun/quick_actions.dart';
import 'package:ritem/features/fun/raccoon/raccoon_frames.dart';
import 'package:ritem/features/tips/tip.dart';
import 'package:ritem/features/tips/tip_cards.dart';
import 'package:ritem/features/tips/tip_sheet.dart';
import 'package:ritem/features/tips/tips_repository.dart';
import 'package:ritem/features/today/today_providers.dart';
import 'package:ritem/l10n/app_localizations.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../../fakes/fake_raccoon_frames.dart';
import '../../helpers.dart';
import '../fun/fun_test_utils.dart';

Tip _tip(
  String id, {
  bool seeDoctor = false,
  int color = 0,
  String icon = 'circle',
  String? title,
  List<String>? paragraphs,
  List<String>? bullets,
}) => Tip(
  id: id,
  title: title ?? 'Naslov $id',
  tag: 'Vsak dan · 1 min branja',
  paragraphs: paragraphs ?? ['Prvi odstavek $id.', 'Drugi odstavek $id.'],
  bullets: bullets ?? ['Alineja ena $id', 'Alineja dve $id'],
  seeDoctor: seeDoctor,
  calm: true,
  source: TipSource(
    name: 'NHS',
    title: 'Vir $id',
    url: 'https://www.nhs.uk/test-$id/',
  ),
  topics: const {'general'},
  when: const {TipWhen.any},
  color: color,
  icon: icon,
);

final _five = [
  _tip('a', color: 0, icon: 'circle'),
  _tip('b', color: 1, icon: 'moon'),
  _tip('c', color: 2, icon: 'drop'),
  _tip('d', color: 3, icon: 'leaf'),
  _tip('e', color: 0, icon: 'sun'),
];

final _two = [
  _tip('doc', seeDoctor: true, color: 0, icon: 'heart'),
  _tip('plain', color: 1, icon: 'cup'),
];

UserSettings _settings(VisualStyle style, ThemePref theme) => UserSettings(
  onboardingDone: true,
  style: style,
  theme: theme,
  fertileDisclaimerSeen: true,
);

Future<TestHarness> _pump(
  WidgetTester t, {
  List<Tip>? tips,
  VisualStyle style = VisualStyle.fun,
  ThemePref theme = ThemePref.dark,
  List<Override> extra = const [],
}) {
  reduceMotion(t);
  return pumpTestApp(
    t,
    settings: _settings(style, theme),
    overrides: (_) => [
      raccoonFramesProvider.overrideWithValue(FakeRaccoonFrames()),
      tipsProvider.overrideWith((ref, lang) async => tips ?? _five),
      ...extra,
    ],
  );
}

Finder _card(String id) => find.byKey(Key('tip-card-$id'));

Finder get _scrollable => find
    .descendant(
      of: find.byType(FunTodayBody),
      matching: find.byType(Scrollable),
    )
    .first;

Future<void> _openSheet(WidgetTester t, String id) async {
  await t.scrollUntilVisible(_card(id), 100, scrollable: _scrollable);
  await t.tap(_card(id));
  await settle(t);
}

/// Lažni zaganjalnik: beleži klice in vrne [result] ali vrže [error].
class _FakeLauncher extends UrlLauncherPlatform {
  final calls = <(String, LaunchOptions)>[];
  bool result = true;
  Object? error;

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    calls.add((url, options));
    if (error case final e?) throw e;
    return result;
  }
}

_FakeLauncher _fakeLauncher() {
  final previous = UrlLauncherPlatform.instance;
  final fake = _FakeLauncher();
  UrlLauncherPlatform.instance = fake;
  addTearDown(() => UrlLauncherPlatform.instance = previous);
  return fake;
}

void main() {
  testWidgets('section under quick actions with at most 4 scrollable cards', (
    t,
  ) async {
    await _pump(t);
    expect(find.byType(TipCards), findsOneWidget);
    final title = find.text('Moji nasveti · Danes', findRichText: true);
    expect(title, findsOneWidget);
    expect(
      t.getRect(title).top,
      greaterThan(t.getRect(find.byType(QuickActions)).bottom),
    );
    final shown = [
      for (final tip in _five)
        if (_card(tip.id).evaluate().isNotEmpty) tip.id,
    ];
    expect(shown.length, 4);
    final list = find.descendant(
      of: find.byType(TipCards),
      matching: find.byType(ListView),
    );
    expect(list, findsOneWidget);
    expect(t.widget<ListView>(list).scrollDirection, Axis.horizontal);
    expect(t.getSize(_card(shown.first)).width, 118);
    expect(t.getSize(_card(shown.first)).height, 150);
  });

  testWidgets('card shows title and source, labelled button', (t) async {
    final sem = t.ensureSemantics();
    await _pump(t, tips: _two);
    expect(
      find.descendant(of: _card('doc'), matching: find.text('Naslov doc')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: _card('doc'), matching: find.text('NHS')),
      findsOneWidget,
    );
    expect(
      t.getSemantics(semanticsExact('Naslov doc, vir NHS')),
      isSemantics(isButton: true, hasTapAction: true),
    );
    sem.dispose();
  });

  testWidgets('tap opens the article sheet', (t) async {
    await _pump(t, tips: _two);
    await _openSheet(t, 'doc');
    for (final s in [
      'Naslov doc',
      'Vsak dan · 1 min branja',
      'Prvi odstavek doc.',
      'Drugi odstavek doc.',
      'Alineja ena doc',
      'Alineja dve doc',
      'Če te težave močno ovirajo pri vsakdanu, se posvetuj z zdravnikom.',
      'Splošne informacije, ne nadomeščajo nasveta zdravnika.',
      'Vir: NHS – Vir doc',
    ]) {
      expect(
        find.descendant(of: find.byType(TipSheet), matching: find.text(s)),
        findsOneWidget,
        reason: s,
      );
    }
    expect(
      find.descendant(
        of: find.byType(TipSheet),
        matching: find.byType(TextButton),
      ),
      findsOneWidget,
    );
    await t.tapAt(const Offset(20, 20));
    await settle(t);
    expect(find.byType(TipSheet), findsNothing);

    await _openSheet(t, 'plain');
    expect(find.text('Naslov plain'), findsNWidgets(2));
    expect(
      find.textContaining('posvetuj z zdravnikom'),
      findsNothing,
      reason: 'seeDoctor only when set',
    );
    expect(
      find.text('Splošne informacije, ne nadomeščajo nasveta zdravnika.'),
      findsOneWidget,
    );
  });

  testWidgets('source opens the external browser with the tip URL', (t) async {
    final launcher = _fakeLauncher();
    await _pump(t, tips: _two);
    await _openSheet(t, 'doc');
    await t.tap(find.text('Vir: NHS – Vir doc'));
    await settle(t);
    expect(launcher.calls, hasLength(1));
    expect(launcher.calls.single.$1, 'https://www.nhs.uk/test-doc/');
    expect(
      launcher.calls.single.$2.mode,
      PreferredLaunchMode.externalApplication,
    );
    expect(find.text('Povezave ni bilo mogoče odpreti.'), findsNothing);
  });

  testWidgets('failed launch shows a snackbar', (t) async {
    final launcher = _fakeLauncher()..result = false;
    await _pump(t, tips: _two);
    await _openSheet(t, 'doc');
    await t.tap(find.text('Vir: NHS – Vir doc'));
    await settle(t);
    expect(find.text('Povezave ni bilo mogoče odpreti.'), findsOneWidget);
    // Na listu (lasten ScaffoldMessenger), ne skrito pod njim.
    expect(
      find.descendant(
        of: find.byType(TipSheet),
        matching: find.text('Povezave ni bilo mogoče odpreti.'),
      ),
      findsOneWidget,
    );
    final sheetRect = t.getRect(find.byType(TipSheet));
    final barRect = t.getRect(find.byType(SnackBar));
    expect(sheetRect.contains(barRect.topLeft), isTrue);
    expect(sheetRect.bottom, greaterThanOrEqualTo(barRect.bottom - 0.01));

    launcher
      ..result = true
      ..error = StateError('no browser');
    await t.pumpAndSettle(const Duration(seconds: 10));
    expect(find.text('Povezave ni bilo mogoče odpreti.'), findsNothing);
    await t.tap(find.text('Vir: NHS – Vir doc'));
    await settle(t);
    expect(launcher.calls, hasLength(2));
    expect(find.text('Povezave ni bilo mogoče odpreti.'), findsOneWidget);
  });

  testWidgets('only https links on allowed domains are opened', (t) async {
    final launcher = _fakeLauncher();
    const bad = [
      'http://www.nhs.uk/x/',
      'https://example.com/x/',
      'https://nhs.uk.example.com/x/',
      'https://evilnhs.uk/x/',
      'javascript:alert(1)',
      'not a url',
    ];
    TipSource src(String url) => TipSource(name: 'NHS', title: 'Vir', url: url);
    Tip withUrl(String id, String url, int color) {
      final b = _tip(id, color: color);
      return Tip(
        id: b.id,
        title: b.title,
        tag: b.tag,
        paragraphs: b.paragraphs,
        bullets: b.bullets,
        seeDoctor: b.seeDoctor,
        calm: b.calm,
        source: src(url),
        topics: b.topics,
        when: b.when,
        color: b.color,
        icon: b.icon,
      );
    }

    for (final (i, url) in bad.indexed) {
      await _pump(t, tips: [withUrl('bad$i', url, i % 4)]);
      await _openSheet(t, 'bad$i');
      await t.tap(find.text('Vir: NHS – Vir'));
      await settle(t);
      expect(launcher.calls, isEmpty, reason: url);
      expect(
        find.text('Povezave ni bilo mogoče odpreti.'),
        findsOneWidget,
        reason: url,
      );
      await t.pumpWidget(const SizedBox.shrink());
    }
    for (final url in ['https://nhs.uk/x/', 'https://www.who.int/x']) {
      await _pump(t, tips: [withUrl('ok', url, 0)]);
      await _openSheet(t, 'ok');
      await t.tap(find.text('Vir: NHS – Vir'));
      await settle(t);
      expect(launcher.calls.last.$1, url);
      expect(find.text('Povezave ni bilo mogoče odpreti.'), findsNothing);
      await t.pumpWidget(const SizedBox.shrink());
    }
    expect(launcher.calls, hasLength(2));
  });

  testWidgets('source link tells the reader it opens the browser', (t) async {
    final sem = t.ensureSemantics();
    await _pump(t, tips: _two);
    await _openSheet(t, 'doc');
    expect(
      t.getSemantics(find.text('Vir: NHS – Vir doc')),
      isSemantics(
        label: 'Vir: NHS – Vir doc',
        hint: 'Odpre se v brskalniku',
        isButton: true,
        hasTapAction: true,
      ),
    );
    sem.dispose();
  });

  testWidgets('tips follow a quick-action log and the next day', (t) async {
    final cramps = _tip('cramps', color: 2);
    final tips = [
      for (var i = 0; i < 8; i++) _tip('g$i', color: i % 4),
      Tip(
        id: cramps.id,
        title: cramps.title,
        tag: cramps.tag,
        paragraphs: cramps.paragraphs,
        bullets: cramps.bullets,
        seeDoctor: false,
        calm: false,
        source: cramps.source,
        topics: const {'cramps'},
        when: const {TipWhen.any},
        color: cramps.color,
        icon: cramps.icon,
      ),
    ];
    List<String> shown() {
      final ids = [
        for (final tip in tips)
          if (_card(tip.id).evaluate().isNotEmpty) tip.id,
      ];
      return ids..sort(
        (a, b) => t.getRect(_card(a)).left.compareTo(t.getRect(_card(b)).left),
      );
    }

    final h = await _pump(t, tips: tips);
    final before = shown();
    expect(before, hasLength(4));
    expect(before.first, isNot('cramps'), reason: 'precondition');

    await t.tap(find.text('Simptomi'));
    await settle(t);
    await t.tap(find.text('Krči'));
    await settle(t);
    await t.tapAt(const Offset(20, 20));
    await settle(t);
    final logged = shown();
    expect(logged.first, 'cramps', reason: 'logged topic comes first');

    h.clock.time = DateTime(2026, 12, 10, 8);
    ProviderScope.containerOf(t.element(find.byType(TipCards)))
        .read(todayProvider.notifier)
        .refresh();
    await settle(t);
    final nextDay = shown();
    expect(nextDay, hasLength(4));
    expect(
      nextDay.first,
      isNot('cramps'),
      reason: 'new day has no logs, cramps no longer leads',
    );
    expect(nextDay, isNot(before), reason: 'new day, new order');
  });

  testWidgets('no tips: no section', (t) async {
    await _pump(t, tips: const []);
    expect(find.byType(QuickActions), findsOneWidget);
    expect(find.text('Moji nasveti · Danes', findRichText: true), findsNothing);
    expect(find.byKey(const Key('tip-cards')), findsNothing);
  });

  testWidgets('classic Today has no tip cards', (t) async {
    await _pump(t, style: VisualStyle.classic);
    expect(find.byType(FunTodayBody), findsNothing);
    expect(find.byType(TipCards), findsNothing);
  });

  testWidgets('text scale 2.0: no overflow, taller cards', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    t.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final launcher = _fakeLauncher()..result = false;
    const long = 'Spanje pred menstruacijo';
    await _pump(
      t,
      tips: [
        _tip('doc', seeDoctor: true, title: long),
        _tip('plain', color: 1),
      ],
    );
    expect(t.takeException(), isNull);
    await t.scrollUntilVisible(_card('doc'), 100, scrollable: _scrollable);
    expect(t.takeException(), isNull);
    expect(t.getSize(_card('doc')).height, greaterThan(150));
    // Naslov se ne prelomi sredi besede: postavi se vsaj v širino
    // najdaljše besede in se po potrebi pomanjša v kartico.
    final title = find.descendant(of: _card('doc'), matching: find.text(long));
    final paragraph = t.renderObject<RenderParagraph>(title);
    var widest = 0.0;
    for (final word in long.split(' ')) {
      final painter = TextPainter(
        text: TextSpan(text: word, style: paragraph.text.style),
        textScaler: paragraph.textScaler,
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      if (painter.width > widest) widest = painter.width;
      painter.dispose();
    }
    final cardWidth = t.getSize(_card('doc')).width;
    expect(cardWidth, 200, reason: 'card grows with the text, up to 200');
    expect(
      widest,
      greaterThan(cardWidth),
      reason: 'test needs a word wider than the card',
    );
    expect(paragraph.size.width, greaterThanOrEqualTo(widest - 0.01));
    expect(paragraph.didExceedMaxLines, isFalse);
    final card = t.getRect(_card('doc'));
    final drawn = t.getRect(title);
    expect(drawn.left, greaterThanOrEqualTo(card.left));
    expect(drawn.right, lessThanOrEqualTo(card.right + 0.01));
    expect(drawn.bottom, lessThanOrEqualTo(card.bottom + 0.01));
    await t.tap(_card('doc'));
    await settle(t);
    expect(t.takeException(), isNull);
    final sheetScroll = find
        .descendant(
          of: find.byType(TipSheet),
          matching: find.byType(Scrollable),
        )
        .first;
    await t.scrollUntilVisible(
      find.text('Vir: NHS – Vir doc'),
      100,
      scrollable: sheetScroll,
    );
    await t.tap(find.text('Vir: NHS – Vir doc'));
    await settle(t);
    expect(launcher.calls, hasLength(1));
    expect(t.takeException(), isNull);
  });

  testWidgets('text scale 2.0: card title grows at least 1.5×', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    const long = 'Spanje pred menstruacijo';
    final tips = [_tip('doc', title: long), _tip('plain', color: 1)];
    final sizes = <double>[];
    for (final scale in [1.0, 2.0]) {
      t.platformDispatcher.textScaleFactorTestValue = scale;
      await _pump(t, tips: tips);
      await t.scrollUntilVisible(_card('doc'), 100, scrollable: _scrollable);
      expect(t.takeException(), isNull);
      final title = find.descendant(
        of: _card('doc'),
        matching: find.text(long),
      );
      sizes.add(renderedFontSize(t, title));
      expect(t.renderObject<RenderParagraph>(title).didExceedMaxLines, isFalse);
      await t.pumpWidget(const SizedBox.shrink());
    }
    expect(sizes[1], greaterThanOrEqualTo(1.5 * sizes[0]));
  });

  testWidgets('disclaimer and source link are AA on the sheet, both themes', (
    t,
  ) async {
    for (final (pref, c) in [
      (ThemePref.light, RitemColors.light),
      (ThemePref.dark, RitemColors.dark),
    ]) {
      await _pump(t, tips: _two, theme: pref);
      await _openSheet(t, 'doc');
      final disclaimer = t.widget<Text>(
        find.text('Splošne informacije, ne nadomeščajo nasveta zdravnika.'),
      );
      expect(disclaimer.style!.color, c.textSecondary, reason: '$pref');
      expect(
        contrastRatio(disclaimer.style!.color!, c.surface),
        greaterThanOrEqualTo(4.5),
        reason: '$pref disclaimer',
      );
      final button = t.widget<TextButton>(
        find.descendant(
          of: find.byType(TipSheet),
          matching: find.byType(TextButton),
        ),
      );
      final fg = button.style!.foregroundColor!.resolve(const {})!;
      expect(
        contrastRatio(fg, c.surface),
        greaterThanOrEqualTo(4.5),
        reason: '$pref source',
      );
      await t.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('sheet fits short content, caps long at 0.85 of the height', (
    t,
  ) async {
    await _pump(
      t,
      tips: [
        _tip('short', paragraphs: ['Kratko.'], bullets: const []),
        _tip(
          'long',
          color: 1,
          paragraphs: [
            for (var i = 0; i < 30; i++) 'Dolg odstavek številka $i.',
          ],
        ),
      ],
    );
    final screenH = t.view.physicalSize.height / t.view.devicePixelRatio;
    await _openSheet(t, 'short');
    final short = t.getSize(find.byType(TipSheet)).height;
    await t.tapAt(const Offset(20, 20));
    await settle(t);
    await _openSheet(t, 'long');
    final long = t.getSize(find.byType(TipSheet)).height;
    expect(long, lessThanOrEqualTo(0.85 * screenH + 0.01));
    expect(
      long,
      greaterThan(0.85 * screenH - 60),
      reason: 'long fills the cap',
    );
    expect(short, lessThan(long - 100), reason: 'short sizes to content');
    expect(t.takeException(), isNull);
  });

  testWidgets('no cards until today\'s logs are known', (t) async {
    final never = StreamController<Map<LogCategory, List<String>>>();
    addTearDown(never.close);
    await _pump(
      t,
      extra: [todayLogsProvider.overrideWith((ref) => never.stream)],
    );
    expect(find.byType(QuickActions), findsOneWidget);
    expect(find.byKey(const Key('tip-cards')), findsNothing);
    never.add(const {});
    await settle(t);
    expect(find.byKey(const Key('tip-cards')), findsOneWidget);
  });

  test('card title ink is AA on every card colour', () {
    expect(FunPalette.tipCards, hasLength(4));
    for (final bg in FunPalette.tipCards) {
      expect(
        contrastRatio(FunPalette.tileInk, bg),
        greaterThanOrEqualTo(4.5),
        reason: '$bg',
      );
    }
    expect(FunPalette.tipCards, [
      FunPalette.tipCoral,
      FunPalette.tipTeal,
      FunPalette.tipMustard,
      FunPalette.tipLavender,
    ]);
    expect(FunPalette.tipCoral, const Color(0xFFF6C9BC));
    expect(FunPalette.tipTeal, const Color(0xFFBFE6E0));
    expect(FunPalette.tipMustard, const Color(0xFFF3DC9A));
    expect(FunPalette.tipLavender, const Color(0xFFD9D1F2));
  });

  test('tip copy in sl and en', () {
    final sl = lookupAppLocalizations(const Locale('sl'));
    final en = lookupAppLocalizations(const Locale('en'));
    expect(sl.tipsTitle, 'Moji nasveti');
    expect(en.tipsTitle, 'My tips');
    expect(sl.tipsToday, 'Danes');
    expect(en.tipsToday, 'Today');
    expect(sl.tipSource('NHS', 'X'), 'Vir: NHS – X');
    expect(en.tipSource('NHS', 'X'), 'Source: NHS – X');
    expect(
      en.tipDisclaimer,
      'General information, not a substitute for medical advice.',
    );
    expect(
      en.tipSeeDoctor,
      'If this gets in the way of daily life, talk to a doctor.',
    );
    expect(sl.tipLinkFailed, 'Povezave ni bilo mogoče odpreti.');
    expect(sl.tipOpensBrowser, 'Odpre se v brskalniku');
    expect(en.tipOpensBrowser, 'Opens in your browser');
    expect(en.tipLinkFailed, 'The link could not be opened.');
    expect(sl.tipCardA11y('NHS', 'Toplota'), 'Toplota, vir NHS');
    expect(en.tipCardA11y('NHS', 'Heat'), 'Heat, source NHS');
  });
}
