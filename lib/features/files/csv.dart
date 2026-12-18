part of 'files.dart';

// The same entity records are used by both formats. CSV omits binary payloads.
const _columns = [
  'kind',
  'id',
  'name',
  'title',
  'note',
  'task_id',
  'list_id',
  'group_id',
  'symbol',
  'important',
  'completed',
  'deleted',
  'reminder',
  'recurrence',
  'due_day',
  'my_day',
  'paused_copy',
  'created_at',
  'position',
];
const _flags = {'important', 'completed', 'deleted', 'paused_copy'};
final _formula = RegExp(r"^\s*[=+@'\-\t\r\n]");

String _cell(Object? value) {
  var text = value?.toString() ?? '';
  if (_formula.hasMatch(text)) text = "'$text";
  return '"${text.replaceAll('"', '""')}"';
}

String _csv(List<Map<String, dynamic>> rows) {
  final output = StringBuffer('\ufeff${_columns.join(',')}\r\n');
  for (final row in rows) {
    output.write('${_columns.map((k) => _cell(row[k])).join(',')}\r\n');
    if (output.length > archiveLimit) throw FileLimit();
  }
  return output.toString();
}

Iterable<List<String>> _parseCsv(
  String source, [
  String separator = ',',
]) sync* {
  var row = <String>[];
  var cell = StringBuffer();
  bool quoted = false, closed = false;
  for (var i = 0; i < source.length; i++) {
    final c = source[i];
    if (quoted) {
      if (c != '"') {
        cell.write(c);
      } else if (i + 1 < source.length && source[i + 1] == '"') {
        cell.write('"');
        i++;
      } else {
        quoted = false;
        closed = true;
      }
    } else if (c == separator || c == '\r' || c == '\n') {
      row.add(cell.toString());
      cell.clear();
      closed = false;
      _check(row.length <= _columns.length);
      if (c != separator) {
        if (c == '\r' && i + 1 < source.length && source[i + 1] == '\n') i++;
        yield row;
        row = <String>[];
      }
    } else {
      _check(!closed);
      if (c == '"') {
        _check(cell.isEmpty);
        quoted = true;
      } else {
        cell.write(c);
      }
    }
  }
  _check(!quoted);
  if (cell.isNotEmpty || row.isNotEmpty || closed) {
    yield [...row, cell.toString()];
  }
}

List<Map<String, dynamic>> _fromCsv(String source) {
  final rows = <Map<String, dynamic>>[];
  final it = _parseCsv(source).iterator;
  _check(
    it.moveNext() &&
        it.current.length == _columns.length &&
        it.current.join(',') == _columns.join(','),
  );
  while (it.moveNext()) {
    final cells = it.current;
    _check(cells.length == _columns.length && rows.length < 50000);
    final row = <String, dynamic>{};
    for (final (i, k) in _columns.indexed) {
      var v = cells[i];
      if (v.startsWith("'") && _formula.hasMatch(v.substring(1))) {
        v = v.substring(1);
      }
      if (v.isEmpty && !{'name', 'symbol', 'title', 'note'}.contains(k)) {
        continue;
      }
      if (_flags.contains(k)) {
        row[k] = bool.parse(v);
      } else if (k == 'position' || k == 'created_at') {
        row[k] = int.parse(v);
      } else {
        row[k] = v;
      }
    }
    _check(row['kind'] != 'file');
    rows.add(row);
  }
  return rows;
}

// External CSV never accepts internal entity ids or operation metadata.
enum CsvField { title, note, list, due, reminder, important, completed, repeat }

class CsvTable {
  CsvTable._(this.headers, this.rows);
  final List<String> headers;
  final List<List<String>> rows;

  factory CsvTable.decode(Uint8List bytes) {
    if (bytes.length > archiveLimit) throw FileLimit();
    final source = utf8.decode(bytes);
    _check(!source.contains('\u0000'));
    final delimiters = <String, int>{',': 0, ';': 0, '\t': 0};
    var quoted = false;
    for (final code in source.codeUnits) {
      final c = String.fromCharCode(code);
      if (c == '"') quoted = !quoted;
      if (quoted) continue;
      if (c == '\n' || c == '\r') break;
      if (delimiters.containsKey(c)) delimiters[c] = delimiters[c]! + 1;
    }
    final separator = delimiters.keys.reduce(
      (a, b) => delimiters[a]! >= delimiters[b]! ? a : b,
    );
    final iterator = _parseCsv(source, separator).iterator;
    _check(iterator.moveNext());
    final headers = iterator.current.map((h) => h.trim()).toList();
    _check(
      headers.isNotEmpty &&
          headers.length <= _columns.length &&
          headers.every((h) => h.isNotEmpty && h.length <= 160),
    );
    final rows = <List<String>>[];
    while (iterator.moveNext()) {
      final cells = iterator.current;
      if (cells.every((c) => c.trim().isEmpty)) continue;
      _check(cells.length == headers.length);
      if (rows.length >= 5000) throw FileLimit();
      rows.add(cells);
    }
    _check(rows.isNotEmpty);
    return CsvTable._(headers, rows);
  }

  Map<CsvField, int> guess() {
    const labels = {
      CsvField.title: ['title', 'task', 'название', 'задача', 'дело'],
      CsvField.note: ['note', 'notes', 'description', 'заметка', 'описание'],
      CsvField.list: ['list', 'list name', 'список'],
      CsvField.due: ['due', 'due day', 'due_day', 'due date', 'срок', 'дата'],
      CsvField.reminder: ['reminder', 'напоминание'],
      CsvField.important: ['important', 'важно', 'важность'],
      CsvField.completed: ['completed', 'done', 'выполнено', 'статус'],
      CsvField.repeat: ['repeat', 'recurrence', 'повтор', 'повторение'],
    };
    final result = <CsvField, int>{};
    for (final field in labels.entries) {
      final matches = headers.indexed.where(
        (e) => field.value.contains(e.$2.toLowerCase()),
      );
      if (matches.length == 1) result[field.key] = matches.first.$1;
    }
    return result;
  }

  Future<ImportPlan> preview(
    DataTransfer repo,
    Map<CsvField, int> columns,
    Set<int> selected,
  ) async {
    _check(
      selected.isNotEmpty &&
          columns.containsKey(CsvField.title) &&
          columns.values.toSet().length == columns.length,
    );
    final records = <Map<String, dynamic>>[];
    final seen = <String>{};
    final lists = <String, String>{};
    var skipped = 0;
    final created = DateTime.now().millisecondsSinceEpoch;
    for (final i in selected.toList()..sort()) {
      String read(CsvField field) {
        final index = columns[field];
        return index == null ? '' : rows[i][index].trim();
      }

      bool flag(CsvField field) => switch (read(field).toLowerCase()) {
        '' ||
        '0' ||
        'нет' ||
        'false' ||
        'no' ||
        'open' ||
        'активно' ||
        'не выполнено' => false,
        '1' ||
        'да' ||
        'true' ||
        'yes' ||
        'done' ||
        'выполнено' ||
        'completed' ||
        'важно' => true,
        _ => throw const FormatException('flag'),
      };
      String? date(CsvField field) {
        final raw = read(field);
        if (raw.isEmpty) return null;
        final local = RegExp(r'^(\d{2})\.(\d{2})\.(\d{4})').firstMatch(raw);
        final value = local == null
            ? raw
            : '${local[3]}-${local[2]}-${local[1]}${raw.substring(10)}';
        return value.replaceFirst(' ', 'T');
      }

      final name = read(CsvField.list);
      final listId = name.isEmpty
          ? null
          : lists.putIfAbsent(name, () {
              final id = 'csv_list_${digest(utf8.encode(name))}';
              final list = TaskList(
                id: id,
                name: name,
                symbol: '',
                position: lists.length,
                deleted: false,
              );
              records.add({'kind': 'list', ...list.toJson()});
              return id;
            });
      final repeat = switch (read(CsvField.repeat).toLowerCase()) {
        '' || 'нет' => null,
        'ежедневно' => 'daily',
        'по будням' => 'weekdays',
        'еженедельно' => 'weekly',
        'ежемесячно' => 'monthly',
        'ежегодно' => 'yearly',
        final value => value,
      };
      final title = read(CsvField.title),
          note = read(CsvField.note),
          due = date(CsvField.due),
          reminder = date(CsvField.reminder);
      final important = flag(CsvField.important),
          completed = flag(CsvField.completed);
      final id =
          'csv_task_${digest(utf8.encode(jsonEncode([title, note, listId, due, reminder, important, completed, repeat])))}';
      if (!seen.add(id)) {
        skipped++;
        continue;
      }
      final task = Task(
        id: id,
        title: title,
        note: note,
        listId: listId,
        dueDay: due,
        reminder: reminder,
        important: important,
        completed: completed,
        recurrence: repeat,
        deleted: false,
        pausedCopy: false,
        createdAt: created,
        position: i,
      );
      records.add({'kind': 'task', ...task.toJson()});
    }
    final plan = await repo._previewRows(records);
    return ImportPlan._(plan._new, plan.skipped + skipped);
  }
}
