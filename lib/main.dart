import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/db/database.dart';
import 'core/db/open_database.dart';
import 'core/db/providers.dart';
import 'core/licenses.dart';
import 'startup_error_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerNativeLicenses();
  await initializeDateFormatting('sl');
  await initializeDateFormatting('en');
  runApp(await buildRoot(openEncryptedDatabase));
}

/// Odpre bazo z [openDb] in vrne korenski gradnik aplikacije. Če odpiranje
/// ne uspe, vrne [StartupErrorApp] (namesto da bi aplikacija obvisela na
/// zaslonu ob zagonu); podatki ostanejo nedotaknjeni.
Future<Widget> buildRoot(Future<AppDatabase> Function() openDb) async {
  final AppDatabase db;
  try {
    db = await openDb();
  } catch (e, st) {
    if (kDebugMode) debugPrint('Opening the database failed: $e\n$st');
    return const StartupErrorApp();
  }
  return ProviderScope(
    overrides: [databaseProvider.overrideWithValue(db)],
    child: const RitemApp(),
  );
}
