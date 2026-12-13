import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/core/db/database.dart';
import 'package:ritem/core/db/settings_editor.dart';
import 'package:ritem/core/db/settings_repository.dart';
import 'package:ritem/core/model/enums.dart';
import 'package:ritem/core/model/user_settings.dart';

void main() {
  late AppDatabase db;
  late SettingsRepository repo;
  late SettingsEditor editor;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = SettingsRepository(db);
    editor = SettingsEditor(repo);
  });
  tearDown(() => db.close());

  test('concurrent updates are all applied in order', () async {
    final order = <int>[];
    await Future.wait([
      for (var i = 0; i < 5; i++)
        editor.update((s) {
          order.add(i);
          return s.copyWith(cycleLength: s.cycleLength + 1);
        }),
    ]);
    expect(order, [0, 1, 2, 3, 4]);
    expect((await repo.load()).cycleLength, 33);
  });

  test('a throwing change fails only its own call', () async {
    final first = editor.update((s) => s.copyWith(cycleLength: 30));
    final failing = editor.update((_) => throw StateError('boom'));
    final last = editor.update((s) => s.copyWith(name: 'Ana'));
    await first;
    await expectLater(failing, throwsStateError);
    await last;
    final s = await repo.load();
    expect(s.cycleLength, 30);
    expect(s.name, 'Ana');
  });

  test('an unchanged result is not written', () async {
    await editor.update((s) => s.copyWith(cycleLength: 29));
    var writes = 0;
    final sub = repo.watch().skip(1).listen((_) => writes++);
    await editor.update((s) => s);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await sub.cancel();
    expect(writes, 0);
    expect(
      (await repo.load()),
      const UserSettings(cycleLength: 29, style: VisualStyle.fun),
    );
  });
}
