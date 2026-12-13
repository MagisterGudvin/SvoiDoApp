part of 'files.dart';

// The export contains Graph todoTaskList objects with their tasks expanded.
class MicrosoftTodo {
  MicrosoftTodo._(this._lists);
  final List<Map<String, dynamic>> _lists;

  factory MicrosoftTodo.decode(Uint8List bytes) {
    if (bytes.length > archiveLimit) throw FileLimit();
    final root = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    _check(root['@odata.nextLink'] == null);
    final lists = (root['value'] as List).cast<Map<String, dynamic>>();
    final ids = <String>{};
    var count = lists.length;
    for (final l in lists) {
      _check(ids.add(_id(l)) && l['tasks@odata.nextLink'] == null);
      _name(l, 'displayName', 160);
      final tasks = l['tasks'] as List;
      count += tasks.length;
      for (final task in tasks) {
        _check(task['checklistItems@odata.nextLink'] == null);
        count += (task['checklistItems'] as List).length;
      }
      if (count > 50000) throw FileLimit();
    }
    return MicrosoftTodo._(lists);
  }

  int get length => _lists.length;
  String name(int i) => _lists[i]['displayName'] as String;
  int tasks(int i) => (_lists[i]['tasks'] as List).length;

  static String _id(Map<String, dynamic> item) {
    final key = item['id'] as String;
    _check(key.trim().isNotEmpty && key.length <= 2048);
    return key;
  }

  static String _name(Map<String, dynamic> item, String key, int limit) {
    final value = (item[key] as String).trim();
    _check(
      value.isNotEmpty && value.length <= limit && !value.contains('\u0000'),
    );
    return value;
  }

  static String _key(String kind, String id, [String? parent]) =>
      'ms_${digest(utf8.encode(jsonEncode([kind, parent, id])))}';

  static String? _due(dynamic due) {
    if (due == null) return null;
    // The date on the To Do calendar must not shift with the device time zone.
    final raw = due['dateTime'] as String;
    final date = raw.substring(0, 10);
    _check(DateTime.parse(date).toIso8601String().startsWith('${date}T'));
    return date;
  }

  Future<ImportPlan> preview(DataTransfer repo, Set<int> selected) async {
    _check(selected.isNotEmpty);
    final rows = <Map<String, dynamic>>[];
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final i in selected.toList()..sort()) {
      final l = _lists[i];
      final listId = _key('list', _id(l));
      final list = TaskList(
        id: listId,
        name: name(i).trim(),
        symbol: '',
        position: i,
        deleted: false,
      );
      rows.add({'kind': 'list', ...list.toJson()});
      var pos = 0;
      for (final t in (l['tasks'] as List).cast<Map<String, dynamic>>()) {
        final taskId = _key('task', _id(t));
        final body = t['body']?['content'] as String? ?? '';
        final created = t['createdDateTime'] as String?;
        final task = Task(
          id: taskId,
          listId: listId,
          title: _name(t, 'title', 500),
          note: body,
          important: t['importance'] == 'high',
          completed: t['status'] == 'completed',
          deleted: false,
          pausedCopy: false,
          dueDay: _due(t['dueDateTime']),
          createdAt: created == null
              ? now
              : DateTime.parse(created).millisecondsSinceEpoch,
          position: pos++,
        );
        rows.add({'kind': 'task', ...task.toJson()});
        var order = 0;
        for (final c
            in (t['checklistItems'] as List).cast<Map<String, dynamic>>()) {
          final step = TaskStep(
            id: _key('step', _id(c), taskId),
            taskId: taskId,
            title: _name(c, 'displayName', 500),
            completed: c['isChecked'] as bool,
            deleted: false,
            position: order++,
          );
          rows.add({'kind': 'step', ...step.toJson()});
        }
      }
    }
    return repo._previewRows(rows);
  }
}
