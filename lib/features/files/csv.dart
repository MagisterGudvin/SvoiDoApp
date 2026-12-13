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

Iterable<List<String>> _parseCsv(String source) sync* {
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
    } else if (c == ',' || c == '\r' || c == '\n') {
      row.add(cell.toString());
      cell.clear();
      closed = false;
      _check(row.length <= _columns.length);
      if (c != ',') {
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
