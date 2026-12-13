import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/providers.dart';
import '../../core/theme/colors.dart';
import 'lock_controller.dart';
import 'lock_screen.dart';

/// Ovije celotno aplikacijo (nad korenskim `Navigator`-jem) in jo ob zaklepu
/// prekrije z neprozornim [LockScreen].
///
/// Vsebina pod zaklepom ostane zgrajena, a je izključena iz semantike, dotikov
/// in fokusa. Dokler nastavitve niso naložene, je čez vsebino prazen zaslon v
/// barvi ozadja, da vsebina nikoli ne preblisne pred odločitvijo o zaklepu.
///
/// Ob `inactive` (z vklopljenim zaklepom in brez [LockController.runUnguarded])
/// vsebino prekrije enak prazen zaslon, da zadnja slika pred odhodom v ozadje
/// nikoli ni vsebina. Prekrivalo ne zaklene; ob `resumed` se umakne.
class LockGate extends ConsumerStatefulWidget {
  const LockGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<LockGate> createState() => _LockGateState();
}

class _LockGateState extends ConsumerState<LockGate>
    with WidgetsBindingObserver {
  final _lockNavigator = GlobalKey<NavigatorState>();
  bool _covered = true;

  /// Prazen zaslon med `inactive` (do naslednjega `resumed`).
  bool _inactiveCover = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = ref.read(lockControllerProvider.notifier);
    controller.onLifecycle(state);
    if (state == AppLifecycleState.inactive) {
      final enabled = ref.read(settingsProvider).value?.lockEnabled ?? false;
      if (enabled && !controller.isUnguarded && !_inactiveCover) {
        setState(() => _inactiveCover = true);
      }
    } else if (state == AppLifecycleState.resumed && _inactiveCover) {
      setState(() => _inactiveCover = false);
    }
  }

  /// Med zaklepom sistemski »nazaj« ne doseže vsebine pod zaklepom.
  @override
  Future<bool> didPopRoute() async {
    if (!_covered) return false;
    await _lockNavigator.currentState?.maybePop();
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<RitemColors>()!;
    final settings = ref.watch(settingsProvider);
    final locked = ref.watch(lockControllerProvider.select((s) => s.locked));
    final pending = !settings.hasValue && !settings.hasError;
    final inactive =
        _inactiveCover && !locked && (settings.value?.lockEnabled ?? false);
    final covered = _covered = pending || inactive || locked;
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(
          excluding: covered,
          child: IgnorePointer(
            ignoring: covered,
            child: ExcludeFocus(excluding: covered, child: widget.child),
          ),
        ),
        if (pending)
          ColoredBox(color: c.background)
        else if (inactive)
          ColoredBox(key: const Key('lock-inactive-cover'), color: c.background)
        else if (locked)
          Navigator(
            key: _lockNavigator,
            onGenerateRoute: (settings) => PageRouteBuilder<void>(
              settings: settings,
              pageBuilder: (_, _, _) => const LockScreen(),
            ),
          ),
      ],
    );
  }
}
