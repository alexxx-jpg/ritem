import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'day.dart';

abstract class Clock {
  DateTime now();
}

class SystemClock implements Clock {
  const SystemClock();
  @override
  DateTime now() => DateTime.now();
}

final clockProvider = Provider<Clock>((ref) => const SystemClock());

/// Današnji koledarski dan. Osveži se ob vrnitvi v aplikacijo in ob polnoči.
/// Sprememba časovnega pasu med delovanjem v ospredju se zazna šele ob
/// vrnitvi v aplikacijo ali ob naslednji polnoči.
class TodayNotifier extends Notifier<Day> {
  Timer? _timer;
  AppLifecycleListener? _lifecycle;

  @override
  Day build() {
    final clock = ref.read(clockProvider);
    _lifecycle = AppLifecycleListener(onResume: refresh);
    _arm();
    ref.onDispose(() {
      _timer?.cancel();
      _lifecycle?.dispose();
    });
    return Day.fromDateTime(clock.now());
  }

  void refresh() {
    final next = Day.fromDateTime(ref.read(clockProvider).now());
    if (next != state) state = next;
    _arm();
  }

  void _arm() {
    _timer?.cancel();
    final now = ref.read(clockProvider).now();
    final midnight = DateTime(now.year, now.month, now.day + 1);
    _timer = Timer(
      midnight.difference(now) + const Duration(seconds: 1),
      refresh,
    );
  }
}

final todayProvider = NotifierProvider<TodayNotifier, Day>(TodayNotifier.new);
