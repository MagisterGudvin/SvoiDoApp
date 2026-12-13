import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/features/synchronization/disk_sync.dart';
import 'package:uuid/uuid.dart';

part 'transfer.dart';
part 'csv.dart';
part 'microsoft.dart';

const fileChannel = MethodChannel('app.svoido.android/files');
const fileLimit = 5 * 1024 * 1024, archiveLimit = 16 * 1024 * 1024;

class FileLimit implements Exception {}

class DuplicateFile implements Exception {}

class ChangedWorkspace implements Exception {}

String digest(List<int> data) => sha256.convert(data).toString();

final filesProvider = Provider((ref) => TaskFiles(ref.watch(databaseProvider)));
final taskFilesProvider = StreamProvider.autoDispose
    .family<List<FileInfo>, String>(
      (ref, id) => ref.watch(filesProvider).watch(id),
    );
typedef FileInfo = ({String id, String name, String mime, int size});

void _check(bool ok) {
  if (!ok) throw const FormatException('SvoiDo file');
}

void _checkFile(Attachment f) {
  _check(
    f.name.isNotEmpty &&
        utf8.encode(f.name).length <= 255 &&
        f.name != '.' &&
        f.name != '..' &&
        !RegExp(r'[\\/\x00-\x1f\u202a-\u202e\u2066-\u2069]').hasMatch(f.name),
  );
  _check(
    RegExp(r'^[a-zA-Z0-9.+_-]+/[a-zA-Z0-9.+_-]+$').hasMatch(f.mime) &&
        f.mime.length <= 160,
  );
  if (f.payload.length > fileLimit) throw FileLimit();
  _check(f.payload.isNotEmpty && digest(f.payload) == f.digest);
}

class TaskFiles {
  TaskFiles(this.db);
  final WorkspaceDatabase db;

  Stream<List<FileInfo>> watch(String id) => db
      .customSelect(
        'SELECT id,name,mime,length(payload) AS size FROM attachments WHERE task_id=? ORDER BY rowid',
        variables: [Variable(id)],
        readsFrom: {db.attachments},
      )
      .watch()
      .map(
        (rows) => [
          for (final row in rows)
            (
              id: row.read<String>('id'),
              name: row.read<String>('name'),
              mime: row.read<String>('mime'),
              size: row.read<int>('size'),
            ),
        ],
      );

  Future<Attachment> get(String id) async {
    final file = await (db.select(
      db.attachments,
    )..where((f) => f.id.equals(id))).getSingle();
    _checkFile(file);
    return file;
  }

  Future<void> add(String task, String name, String mime, Uint8List bytes) =>
      insert(
        Attachment(
          id: const Uuid().v4(),
          taskId: task,
          name: name,
          mime: mime,
          digest: digest(bytes),
          payload: bytes,
        ),
      );
  Future<void> insert(Attachment file) => db.transaction(() async {
    _checkFile(file);
    final existing =
        await (db.selectOnly(db.attachments)
              ..addColumns([db.attachments.id])
              ..where(
                db.attachments.taskId.equals(file.taskId) &
                    db.attachments.digest.equals(file.digest),
              ))
            .getSingleOrNull();
    if (existing != null) throw DuplicateFile();
    await db.recordChange(
      entityType: 'attachment',
      entityId: file.id,
      fields: {'taskId': file.taskId, 'digest': file.digest},
      write: () async {
        await db.into(db.attachments).insert(file);
      },
    );
  });

  Future<void> remove(String id) => db.recordChange(
    entityType: 'attachment',
    entityId: id,
    fields: {'deleted': true},
    write: () async {
      final n = await (db.delete(
        db.attachments,
      )..where((a) => a.id.equals(id))).go();
      _check(n == 1);
    },
  );
}
