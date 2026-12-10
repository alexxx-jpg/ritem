import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../model/user_settings.dart';
import 'providers.dart';
import 'settings_repository.dart';

/// Zaporedno urejanje nastavitev: vsaka sprememba se uporabi na zadnjih
/// shranjenih nastavitvah, klici tečejo eden za drugim.
class SettingsEditor {
  SettingsEditor(this._repo);

  final SettingsRepository _repo;
  Future<void> _tail = Future<void>.value();

  /// Prebere trenutne nastavitve, uporabi [change] in shrani rezultat (če se
  /// je kaj spremenilo). Vrnjeni Future se zaključi ali vrže napako samo za
  /// ta klic; napaka ne ustavi naslednjih klicev.
  Future<void> update(UserSettings Function(UserSettings current) change) {
    final run = _tail.then((_) async {
      final cur = await _repo.load();
      final next = change(cur);
      if (next != cur) await _repo.save(next);
    });
    _tail = run.then<void>((_) {}, onError: (Object _) {});
    return run;
  }
}

final settingsEditorProvider = Provider<SettingsEditor>(
  (ref) => SettingsEditor(ref.watch(settingsRepositoryProvider)),
);
