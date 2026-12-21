import 'dart:convert';
import 'dart:math';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/core/storage/database.dart';

import 'domain/entity_state.dart';

part 'replay.dart';

abstract interface class JournalDisk {
  Future<List<String>> list();
  Future<String> read(String file);
  Future<void> put(String file, String data);
}

enum DiskOperation { listPackets, readPacket, putPacket }

class AndroidDisk implements JournalDisk {
  AndroidDisk(this.account);
  final String account;
  DiskOperation? failedOperation;

  Future<String> _call(
    DiskOperation action, [
    String? file,
    String? body,
  ]) async {
    const channel = MethodChannel('app.svoido.android/yandex');
    failedOperation = null;
    try {
      final result = await channel.invokeMapMethod<String, String>(
        action.name,
        {'account': account, 'file': file, 'body': body},
      );
      return result!['value']!;
    } on PlatformException {
      failedOperation = action;
      rethrow;
    }
  }

  @override
  Future<List<String>> list() async =>
      (jsonDecode(await _call(DiskOperation.listPackets)) as List)
          .cast<String>();
  @override
  Future<String> read(String file) => _call(DiskOperation.readPacket, file);
  @override
  Future<void> put(String file, String data) async {
    await _call(DiskOperation.putPacket, file, data);
  }
}

final diskSyncProvider = Provider(
  (ref) => DiskSync(ref.watch(databaseProvider)),
);

class WrongAccount implements Exception {}

class SyncBusy implements Exception {}

const _types = ['group', 'list', 'task', 'step'];
const _limit = 2097152;
final _file = RegExp(
  r'^sv1-([a-f0-9-]{36})-([1-9][0-9]*)-([1-9][0-9]*)-([a-f0-9]{64})\.json$',
);

void _require(bool ok) {
  if (!ok) throw const FormatException('Invalid sync journal');
}

SyncOperation _public(SyncOperation op) => _types.contains(op.entityType)
    ? op
    : op.copyWith(entityType: 'skip', entityId: '', fields: '{}');

List<SyncOperation> _decode(String file, String text, String account) {
  final match = _file.firstMatch(file)!;
  final bytes = utf8.encode(text);
  _require(
    bytes.length <= _limit && sha256.convert(bytes).toString() == match[4],
  );
  final data = jsonDecode(text) as Map<String, dynamic>;
  _require(data['version'] == 1 && data['account'] == account);
  final start = int.parse(match[2]!);
  final entries = data['ops'] as List;
  _require(
    entries.isNotEmpty &&
        entries.length <= 128 &&
        start + entries.length - 1 == int.parse(match[3]!),
  );
  return [
    for (final (i, row) in entries.indexed)
      _checked(
        SyncOperation.fromJson(row as Map<String, dynamic>),
        match[1]!,
        start + i,
      ),
  ];
}

SyncOperation _checked(SyncOperation op, String device, int seq) {
  _require(
    op.deviceId == device &&
        op.seq == seq &&
        op.clock >= seq &&
        op.clock < 9007199254740991,
  );
  _require(
    _types.contains(op.entityType)
        ? op.entityId.isNotEmpty && op.entityId.length <= 160
        : op.entityType == 'skip' && op.entityId.isEmpty && op.fields == '{}',
  );
  return op;
}

class DiskSync {
  DiskSync(this.db);

  /// Use the same validation for an offline migration as for live replay.
  static void validatePacket(String file, String text, String account) {
    _require(_file.hasMatch(file));
    _decode(file, text, account);
  }

  final WorkspaceDatabase db;
  bool _busy = false;
  Future<DiskLinkData?> _link() => db.select(db.diskLink).getSingleOrNull();
  Future<({int tasks, int lists, bool first, int pending})> preview(
    String account,
  ) async {
    final link = await _link();
    if (link != null && link.account != account) throw WrongAccount();
    final local = await db.select(db.localIdentity).getSingle();
    return (
      tasks: await db.tasks.count().getSingle(),
      lists: await db.taskLists.count().getSingle(),
      first: link == null,
      pending: local.nextSeq - 1 - (link?.uploaded ?? 0),
    );
  }

  Future<({int sent, int received})> sync(
    String account,
    JournalDisk disk, {
    bool consent = false,
  }) async {
    if (_busy) throw SyncBusy();
    _busy = true;
    Directory? staging;
    try {
      final info = await preview(account);
      if (info.first && !consent) throw WrongAccount();
      final files = (await disk.list())
          .where((f) => f.startsWith('sv1-'))
          .toSet();
      final previous = await _link();
      final known = previous == null
          ? <String>{}
          : (jsonDecode(previous.receipts) as List).cast<String>().toSet();
      // A partial listing or a removed packet must not look like a clean sync.
      _require(files.containsAll(known));
      // Stage large downloads outside the database write transaction. Replay
      // remains atomic, including when a later file is missing or malformed.
      final incoming = <SyncOperation>[];
      final staged = <String, File>{};
      var size = 0;
      for (final file in files.difference(known)) {
        _require(_file.hasMatch(file));
        final body = await disk.read(file);
        size += body.length;
        if (size <= 4 * 1024 * 1024) {
          incoming.addAll(_decode(file, body, account));
        } else {
          staging ??= await Directory.systemTemp.createTemp('svoido-sync-');
          final temp = File('${staging.path}/${staged.length}');
          await temp.writeAsString(body);
          staged[file] = temp;
        }
      }
      Stream<SyncOperation> operations() async* {
        for (final op in incoming) {
          yield op;
        }
        for (final entry in staged.entries) {
          final body = await entry.value.readAsString();
          for (final op in _decode(entry.key, body, account)) {
            yield op;
          }
        }
      }

      final local = await db.select(db.localIdentity).getSingle();
      final received = await db.transaction(() async {
        final link = await _link();
        if (link != null && link.account != account) throw WrongAccount();
        if (link == null) {
          if (!consent) throw WrongAccount();
          final backup = jsonEncode({
            'groups': await db.select(db.listGroups).get(),
            'lists': await db.select(db.taskLists).get(),
            'tasks': await db.select(db.tasks).get(),
            'steps': await db.select(db.taskSteps).get(),
            'journal': await db.select(db.syncOperations).get(),
          });
          await db
              .into(db.diskLink)
              .insert(
                DiskLinkData(
                  slot: 1,
                  account: account,
                  backup: backup,
                  uploaded: 0,
                  receipts: '[]',
                ),
              );
        }
        final count = await _merge(db, local.deviceId, operations());
        known.addAll(files);
        await db
            .update(db.diskLink)
            .write(
              DiskLinkCompanion(receipts: Value(jsonEncode(known.toList()))),
            );
        return count;
      });
      final pending =
          await (db.select(db.syncOperations)
                ..where(
                  (r) =>
                      r.deviceId.equals(local.deviceId) &
                      r.seq.isBiggerThanValue(previous?.uploaded ?? 0),
                )
                ..orderBy([(r) => OrderingTerm.asc(r.seq)]))
              .get();
      // v1 cannot represent a legacy oversized note. Only elide it on
      // the wire if a later local operation explicitly replaces that field.
      // Keep the original journal, identity, clock and every other field.
      final replaced = <String>{};
      for (var i = pending.length - 1; i >= 0; i--) {
        final op = pending[i];
        if (op.entityType != 'task' || !op.fields.contains('"note"')) continue;
        final fields = jsonDecode(op.fields) as Map<String, dynamic>;
        if (!fields.containsKey('note')) continue;
        if (!replaced.add(op.entityId) && op.fields.length > 200000) {
          final packet = jsonEncode({
            'version': 1,
            'account': account,
            'ops': [op],
          });
          if (utf8.encode(packet).length > _limit) {
            fields.remove('note');
            pending[i] = fields.isEmpty
                ? op.copyWith(entityType: 'skip', entityId: '', fields: '{}')
                : op.copyWith(fields: jsonEncode(fields));
          }
        }
      }
      var sent = 0;
      while (sent < pending.length) {
        var n = min(128, pending.length - sent);
        late String text;
        late List<int> bytes;
        while (true) {
          text = jsonEncode({
            'version': 1,
            'account': account,
            'ops': pending.sublist(sent, sent + n).map(_public).toList(),
          });
          bytes = utf8.encode(text);
          if (bytes.length <= _limit) break;
          _require(n > 1);
          n = n ~/ 2;
        }
        final end = pending[sent + n - 1].seq;
        final file =
            'sv1-${local.deviceId}-${pending[sent].seq}-$end-${sha256.convert(bytes)}.json';
        if (!known.contains(file)) await disk.put(file, text);
        known.add(file);
        await db
            .update(db.diskLink)
            .write(
              DiskLinkCompanion(
                uploaded: Value(end),
                receipts: Value(jsonEncode(known.toList())),
              ),
            );
        sent += n;
      }
      return (sent: sent, received: received);
    } finally {
      _busy = false;
      try {
        await staging?.delete(recursive: true);
      } on FileSystemException {
        // Cache cleanup cannot change the result of a committed exchange.
      }
    }
  }
}
