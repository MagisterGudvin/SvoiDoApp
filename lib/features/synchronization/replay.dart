part of 'disk_sync.dart';

typedef _Key = ({String type, String id});
const _allowed = {
  'group': {'name'},
  'list': {'name', 'symbol', 'position', 'groupId', 'deleted', 'observed'},
  'task': {
    'title',
    'note',
    'listId',
    'important',
    'completed',
    'createdAt',
    'position',
    'reminder',
    'recurrence',
    'dueDay',
    'myDay',
    'pausedCopy',
    'deleted',
    'observed',
  },
  'step': {'taskId', 'title', 'completed', 'deleted'},
};

void validatePatch(String type, Map<String, dynamic> data) {
  _require(data.isNotEmpty && data.keys.every(_allowed[type]!.contains));
  for (final MapEntry(key: k, value: v) in data.entries) {
    switch (k) {
      case 'important' || 'completed' || 'pausedCopy' || 'deleted':
        _require(v is bool);
      case 'title' || 'name':
        _require(
          v is String &&
              v.trim().isNotEmpty &&
              !v.contains('\u0000') &&
              v.runes.length <= (k == 'title' ? 500 : 160),
        );
      case 'symbol':
        _require(v is String && v.length <= 256);
      case 'note':
        _require(v is String);
      case 'createdAt' || 'position':
        _require(v is int && v >= 0 && v <= 8640000000000000);
      case 'listId' || 'groupId' || 'taskId':
        _require(
          (k != 'taskId' && v == null) ||
              v is String && v.isNotEmpty && v.length <= 160,
        );
      case 'reminder' || 'dueDay' || 'myDay':
        if (v != null) {
          final length = k == 'reminder' ? 16 : 10;
          _require(
            v is String &&
                v.length == length &&
                DateTime.parse(length == 10 ? '${v}T00:00Z' : '${v}Z')
                    .toIso8601String()
                    .startsWith(v),
          );
        }
      case 'recurrence':
        _require(
          v == null ||
              v is String &&
                  RegExp(
                    r'^(daily|weekly|weekdays|(monthly|yearly)(:([1-9]|[12][0-9]|3[01]))?|days:[1-7]{1,7}|interval:[1-9][0-9]{0,2})$',
                  ).hasMatch(v) &&
                  (!v.startsWith('interval:') ||
                      int.parse(v.substring(9)) <= 365),
        );
      case 'observed':
        _require(data['deleted'] == false && v is List);
    }
  }
}

Future<int> _merge(
  WorkspaceDatabase db,
  String self,
  Stream<SyncOperation> incoming,
) async {
  final journal = db.syncOperations;
  final touched = <_Key>{};
  var count = 0;
  await for (final op in incoming) {
    final prior =
        await (db.select(journal)..where(
              (o) => o.deviceId.equals(op.deviceId) & o.seq.equals(op.seq),
            ))
            .getSingleOrNull();
    if (prior != null) {
      _require(_public(prior) == op);
      continue;
    }
    _require(self != op.deviceId);

    await db.into(db.syncOperations).insert(op);
    if (op.entityType != 'skip') {
      touched.add((type: op.entityType, id: op.entityId));
    }
    count++;
  }
  if (count == 0) return 0;
  // Keep the ordering index small even for years of note revisions.
  final ordered =
      await (db.selectOnly(journal)
            ..addColumns([
              journal.deviceId,
              journal.seq,
              journal.clock,
              journal.entityType,
              journal.entityId,
            ])
            ..orderBy([
              OrderingTerm.asc(journal.clock),
              OrderingTerm.asc(journal.deviceId),
            ]))
          .get();
  final seq = <String, int>{}, clocks = <String, int>{};
  final states = <_Key, EntityState>{};
  final deletes = <_Key, List<OperationId>>{};
  final stepOrder = <String, List<String>>{};
  for (final row in ordered) {
    final device = row.read(journal.deviceId)!;
    final number = row.read(journal.seq)!;
    final stamp = row.read(journal.clock)!;
    _require(number == (seq[device] ?? 0) + 1 && stamp > (clocks[device] ?? 0));
    seq[device] = number;
    clocks[device] = stamp;
    final key = (
      type: row.read(journal.entityType)!,
      id: row.read(journal.entityId)!,
    );
    if (!touched.contains(key) && key.type != 'step') continue;
    final op =
        await (db.select(journal)
              ..where((o) => o.deviceId.equals(device) & o.seq.equals(number)))
            .getSingle();
    final data = jsonDecode(op.fields) as Map<String, dynamic>;
    validatePatch(key.type, data);
    if (key.type == 'step' && data.containsKey('taskId')) {
      final ids = stepOrder.putIfAbsent(data['taskId'] as String, () => []);
      if (!ids.contains(key.id)) ids.add(key.id);
    }
    final state = states.putIfAbsent(key, EntityState.new);
    final history = deletes.putIfAbsent(key, () => []);
    if (data['deleted'] == true) {
      final id = (device: device, seq: op.seq);
      history.add(id);
      state.delete(id);
    } else if (data['deleted'] == false) {
      final targets = data['observed'] as List?;
      // Pre-sync restores could only have observed this device's own deletes.
      if (targets == null) {
        state.restore(history.where((id) => id.device == device));
      } else {
        for (final pair in targets) {
          final id = (device: pair[0] as String, seq: pair[1] as int);
          _require(history.contains(id));
          state.restore([id]);
        }
      }
    }
    state.patch((clock: op.clock, device: device, seq: op.seq), data);
  }
  for (final type in _types) {
    for (final key in touched.where((k) => k.type == type)) {
      final s = states[key]!;
      final id = key.id;
      switch (type) {
        case 'group':
          await db
              .into(db.listGroups)
              .insertOnConflictUpdate(
                ListGroup(
                  id: id,
                  name: s['name'] as String,
                  position: 0,
                  deleted: false,
                ),
              );
        case 'list':
          await db
              .into(db.taskLists)
              .insertOnConflictUpdate(
                TaskList(
                  id: id,
                  name: s['name'] as String,
                  groupId: s['groupId'] as String?,
                  symbol: s['symbol'] as String? ?? '',
                  position: s['position'] as int? ?? 0,
                  deleted: s.isDeleted,
                ).toCompanion(false),
              );
        case 'task':
          await db
              .into(db.tasks)
              .insertOnConflictUpdate(
                Task(
                  id: id,
                  title: s['title'] as String,
                  note: s['note'] as String? ?? '',
                  listId: s['listId'] as String?,
                  createdAt: s['createdAt'] as int,
                  position: s['position'] as int? ?? 0,
                  completed: s['completed'] as bool? ?? false,
                  important: s['important'] as bool? ?? false,
                  pausedCopy: s['pausedCopy'] as bool? ?? false,
                  deleted: s.isDeleted,
                  reminder: s['reminder'] as String?,
                  recurrence: s['recurrence'] as String?,
                  dueDay: s['dueDay'] as String?,
                  myDay: s['myDay'] as String?,
                ).toCompanion(false),
              );
        case 'step':
          final row = TaskStepsCompanion.insert(
            id: id,
            taskId: s['taskId'] as String,
            title: s['title'] as String,
            completed: Value(s['completed'] as bool? ?? false),
            deleted: Value(s.isDeleted),
          );
          await db
              .into(db.taskSteps)
              .insert(
                row,
                onConflict: DoUpdate((_) => row, target: [db.taskSteps.id]),
              );
      }
    }
  }
  // Preserve per-parent ordering even when steps arrive in different batches.
  for (final ids in stepOrder.values) {
    if (!ids.any((id) => touched.contains((type: 'step', id: id)))) continue;
    final rows =
        await (db.select(db.taskSteps)
              ..where((s) => s.id.isIn(ids))
              ..orderBy([(s) => OrderingTerm.asc(s.position)]))
            .get();
    if (rows.indexed.every((pair) => pair.$2.id == ids[pair.$1])) continue;
    for (final r in rows) {
      await (db.update(db.taskSteps)..where((s) => s.id.equals(r.id))).write(
        TaskStepsCompanion(position: Value(-r.position)),
      );
    }
    for (final (i, id) in ids.indexed) {
      await (db.update(db.taskSteps)..where((s) => s.id.equals(id))).write(
        TaskStepsCompanion(position: Value(rows[i].position)),
      );
    }
  }
  final identity = await db.select(db.localIdentity).getSingle();
  await db
      .update(db.localIdentity)
      .write(
        LocalIdentityCompanion(
          logicalClock: Value(
            max(identity.logicalClock, ordered.last.read(journal.clock)!),
          ),
        ),
      );
  return count;
}
