part of 'files.dart';

typedef _Entry = ({
  String kind,
  String id,
  Object value,
  Map<String, Object?> fields,
});
typedef _Key = ({String kind, String id});
final transferProvider = Provider(
  (ref) => DataTransfer(ref.watch(databaseProvider)),
);

class ImportPlan {
  ImportPlan._(this._new, this.skipped);
  final List<_Entry> _new;
  final int skipped;
  int get count => _new.length;
  int number(String kind) => _new.where((e) => e.kind == kind).length;
}

_Entry _entry(Map<String, dynamic> row) {
  final kind = row['kind'] as String, id = row['id'] as String;
  _check(RegExp(r'^[a-zA-Z0-9_-]{1,160}$').hasMatch(id));
  final fields = <String, Object?>{};
  final Object value;
  switch (kind) {
    case 'group':
      final g = ListGroup.fromJson(row);
      _check(!g.deleted);
      value = g;
      fields['name'] = g.name;
    case 'list':
      final l = TaskList.fromJson(row);
      value = l;
      fields.addAll({
        'name': l.name,
        'symbol': l.symbol,
        'groupId': l.groupId,
        'position': l.position,
        if (l.deleted) 'deleted': true,
      });
    case 'task':
      final t = Task.fromJson(row);
      value = t;
      fields.addAll({
        'title': t.title,
        'note': t.note,
        'listId': t.listId,
        'important': t.important,
        'completed': t.completed,
        'createdAt': t.createdAt,
        'position': t.position,
        'myDay': t.myDay,
        'dueDay': t.dueDay,
        'reminder': t.reminder,
        'recurrence': t.recurrence,
        'pausedCopy': t.pausedCopy,
        if (t.deleted) 'deleted': true,
      });
    case 'step':
      final s = TaskStep.fromJson(row);
      value = s;
      fields.addAll({
        'title': s.title,
        'taskId': s.taskId,
        'completed': s.completed,
        if (s.deleted) 'deleted': true,
      });
    case 'file':
      final file = Attachment(
        id: id,
        taskId: row['task_id'] as String,
        name: row['name'] as String,
        mime: row['mime'] as String,
        digest: row['digest'] as String,
        payload: base64Decode(row['payload'] as String),
      );
      _checkFile(file);
      value = file;
    default:
      throw const FormatException('Unknown record');
  }
  if (kind != 'file') {
    validatePatch(kind, fields);
    _check(utf8.encode(jsonEncode(fields)).length <= archiveLimit);
  }
  return (kind: kind, id: id, value: value, fields: fields);
}

class DataTransfer {
  DataTransfer(this.db);
  final WorkspaceDatabase db;

  Future<Uint8List> export({required bool csv}) => db.transaction(() async {
    if (!csv) {
      final total = await db
          .customSelect(
            'SELECT coalesce(sum(length(payload)),0) AS bytes FROM attachments',
          )
          .getSingle();
      if (total.read<int>('bytes') > archiveLimit * 3 ~/ 4) throw FileLimit();
    }
    final rows = <Map<String, dynamic>>[
      for (final g in await db.select(db.listGroups).get())
        {'kind': 'group', ...g.toJson()},
      for (final l in await db.select(db.taskLists).get())
        {'kind': 'list', ...l.toJson()},
      for (final t in await db.select(db.tasks).get())
        {'kind': 'task', ...t.toJson()},
      for (final s in await (db.select(
        db.taskSteps,
      )..orderBy([(s) => OrderingTerm.asc(s.position)])).get())
        {'kind': 'step', ...s.toJson()},
      if (!csv)
        for (final f in await db.select(db.attachments).get())
          {
            'kind': 'file',
            'id': f.id,
            'task_id': f.taskId,
            'name': f.name,
            'mime': f.mime,
            'digest': f.digest,
            'payload': base64Encode(f.payload),
          },
    ];
    if (rows.length > 50000) throw FileLimit();
    for (final row in rows) {
      _entry(row);
    }
    final bytes = utf8.encode(
      csv
          ? _csv(rows)
          : jsonEncode({
              'format': 'SvoiDo',
              'version': 1,
              'sha256': digest(utf8.encode(jsonEncode(rows))),
              'records': rows,
            }),
    );
    if (bytes.length > archiveLimit) throw FileLimit();
    return bytes;
  });

  Future<ImportPlan> preview(Uint8List bytes) async {
    if (bytes.length > archiveLimit) throw FileLimit();
    final text = utf8.decode(bytes);
    final List<Map<String, dynamic>> rows;
    if (text.trimLeft().startsWith('{')) {
      final envelope = jsonDecode(text) as Map<String, dynamic>;
      _check(envelope['format'] == 'SvoiDo' && envelope['version'] == 1);
      rows = (envelope['records'] as List).cast<Map<String, dynamic>>();
      _check(
        rows.length <= 50000 &&
            digest(utf8.encode(jsonEncode(rows))) == envelope['sha256'],
      );
    } else {
      rows = _fromCsv(text);
    }
    return _previewRows(rows);
  }

  Future<ImportPlan> _previewRows(List<Map<String, dynamic>> rows) async {
    final entries = rows.map(_entry).toList();
    final keys = <_Key>{};
    final content = <({String parent, String digest})>{};
    for (final e in entries) {
      _check(keys.add((kind: e.kind, id: e.id)));
      if (e.value case final Attachment f) {
        _check(content.add((parent: f.taskId, digest: f.digest)));
      }
    }
    for (final e in entries) {
      final parent = switch (e.value) {
        TaskList l when l.groupId != null => (kind: 'group', id: l.groupId!),
        Task t when t.listId != null => (kind: 'list', id: t.listId!),
        TaskStep s => (kind: 'task', id: s.taskId),
        Attachment f => (kind: 'task', id: f.taskId),
        _ => null,
      };
      _check(parent == null || keys.contains(parent));
    }
    return db.transaction(() async {
      final existing = await _existing();
      final fresh = entries
          .where(
            (e) =>
                !existing.contains((kind: e.kind, id: e.id)) &&
                !(e.value is Attachment &&
                    existing.contains((
                      kind: 'content',
                      id: _contentKey(e.value as Attachment),
                    ))),
          )
          .toList();
      return ImportPlan._(fresh, entries.length - fresh.length);
    });
  }

  String _contentKey(Attachment file) => '${file.taskId}:${file.digest}';
  Future<Set<_Key>> _existing() async {
    final rows = await db.customSelect(
      """SELECT 'group' AS kind,id FROM list_groups
      UNION ALL SELECT 'list',id FROM task_lists
      UNION ALL SELECT 'task',id FROM tasks
      UNION ALL SELECT 'step',id FROM task_steps
      UNION ALL SELECT 'file',id FROM attachments
      UNION ALL SELECT 'content',task_id || ':' || digest FROM attachments""",
    ).get();
    return {
      for (final row in rows)
        (kind: row.read<String>('kind'), id: row.read<String>('id')),
    };
  }

  Future<void> apply(ImportPlan plan) => db.transaction(() async {
    final existing = await _existing();
    for (final kind in ['group', 'list', 'task', 'step', 'file']) {
      for (final e in plan._new.where((e) => e.kind == kind)) {
        if (existing.contains((kind: kind, id: e.id))) throw ChangedWorkspace();
        if (e.value case final Attachment f) {
          await TaskFiles(db).insert(f);
          continue;
        }
        await db.recordChange(
          entityType: kind,
          entityId: e.id,
          fields: e.fields,
          write: () async {
            switch (e.value) {
              case ListGroup g:
                await db.into(db.listGroups).insert(g);
              case TaskList l:
                await db.into(db.taskLists).insert(l);
              case Task t:
                await db.into(db.tasks).insert(t);
              case TaskStep s:
                await db
                    .into(db.taskSteps)
                    .insert(
                      TaskStepsCompanion.insert(
                        id: s.id,
                        taskId: s.taskId,
                        title: s.title,
                        completed: Value(s.completed),
                        deleted: Value(s.deleted),
                      ),
                    );
            }
          },
        );
      }
    }
  });
}
