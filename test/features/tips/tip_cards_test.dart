import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ritem/core/model/enums.dart';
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
import 'package:ritem/l10n/app_localizations.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../../fakes/fake_raccoon_frames.dart';
import '../../helpers.dart';

Tip _tip(
  String id, {
  bool seeDoctor = false,
  int color = 0,
  String icon = 'circle',
}) => Tip(
  id: id,
  title: 'Naslov $id',
  tag: 'Vsak dan · 1 min branja',
  paragraphs: ['Prvi odstavek $id.', 'Drugi odstavek $id.'],
  bullets: ['Alineja ena $id', 'Alineja dve $id'],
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

UserSettings _settings(VisualStyle style) => UserSettings(
  onboardingDone: true,
  style: style,
  fertileDisclaimerSeen: true,
);

Future<TestHarness> _pump(
  WidgetTester t, {
  List<Tip>? tips,
  VisualStyle style = VisualStyle.fun,
}) {
  reduceMotion(t);
  return pumpTestApp(
    t,
    settings: _settings(style),
    overrides: (_) => [
      raccoonFramesProvider.overrideWithValue(FakeRaccoonFrames()),
      tipsProvider.overrideWith((ref, lang) async => tips ?? _five),
    ],
  );
}

Finder _card(String id) => find.byKey(Key('tip-card-$id'));

Finder _semantics(String label) =>
    find.bySemanticsLabel(RegExp('^${RegExp.escape(label)}\$'));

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
      t.getSemantics(_semantics('Naslov doc, vir NHS')),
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
    expect(
      find.text('Povezave ni bilo mogoče odpreti.').hitTestable(),
      findsOneWidget,
      reason: 'visible above the sheet',
    );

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
    await _pump(t, tips: _two);
    expect(t.takeException(), isNull);
    await t.scrollUntilVisible(_card('doc'), 100, scrollable: _scrollable);
    expect(t.takeException(), isNull);
    expect(t.getSize(_card('doc')).height, greaterThan(150));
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
    expect(en.tipLinkFailed, 'The link could not be opened.');
  });
}
