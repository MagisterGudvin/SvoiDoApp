import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:svoido/core/storage/database.dart';

void configureSqlite(sqlite.Database connection) {
  connection.execute("PRAGMA busy_timeout = 5000");
  connection.createFunction(
    functionName: 'svoido_fold',
    argumentCount: const sqlite.AllowedArgumentCount(1),
    deterministic: true,
    function: (args) => (args.single as String).toLowerCase(),
  );
}

WorkspaceDatabase openLocalWorkspace() => WorkspaceDatabase(
  LazyDatabase(() async {
    final dir = await getApplicationSupportDirectory();
    return NativeDatabase.createInBackground(
      File('${dir.path}/local.sqlite'),
      setup: configureSqlite,
    );
  }),
);
