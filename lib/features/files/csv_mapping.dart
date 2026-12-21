import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/glass.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/features/files/files.dart';

typedef CsvSelection = ({Map<CsvField, int> columns, Set<int> rows});

class CsvMapping extends StatefulWidget {
  const CsvMapping(this.table, {super.key});
  final CsvTable table;
  @override
  State<CsvMapping> createState() => _MappingState();
}

class _MappingState extends State<CsvMapping> {
  late final columns = widget.table.guess();
  late final selected = widget.table.rows.indexed.map((e) => e.$1).toSet();
  @override
  Widget build(BuildContext context) {
    final s = context.words;
    final labels = [
      s.taskTitle,
      s.note,
      s.list,
      s.due,
      s.reminder,
      s.important,
      s.dataDone,
      s.repeatTask,
    ];
    final title = columns[CsvField.title];
    final table = widget.table;
    final valid =
        title != null &&
        selected.isNotEmpty &&
        columns.values.toSet().length == columns.length;
    return GlassScaffold(
      appBar: SvoiDoDesign.pageBar(context, s.csvExternal),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton(
            onPressed: valid
                ? () =>
                      Navigator.pop(context, (columns: columns, rows: selected))
                : null,
            child: Text('${s.importPreview} (${selected.length})'),
          ),
        ),
      ),
      body: GlassBody(
        builder: (insets) => ListView.builder(
          padding: insets + const EdgeInsets.all(16),
          itemCount: table.rows.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(s.csvHint),
                  for (final field in CsvField.values)
                    InputDecorator(
                      decoration: InputDecoration(
                        labelText: labels[field.index],
                        errorText:
                            columns.containsKey(field) &&
                                columns.values
                                        .where((v) => v == columns[field])
                                        .length >
                                    1
                            ? s.repeatedLine
                            : null,
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          isExpanded: true,
                          value: columns[field] ?? -1,
                          items: [
                            DropdownMenuItem(
                              value: -1,
                              child: Text(
                                field == CsvField.title ? '—' : s.csvIgnore,
                              ),
                            ),
                            for (final (i, h) in table.headers.indexed)
                              DropdownMenuItem(
                                value: i,
                                child: Text(
                                  '${i + 1} · $h',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (v) => setState(() {
                            if (v == null || v < 0) {
                              columns.remove(field);
                            } else {
                              columns[field] = v;
                            }
                          }),
                        ),
                      ),
                    ),
                  CheckboxListTile(
                    value: selected.length == table.rows.length,
                    title: Text(s.selectTasks),
                    onChanged: (v) => setState(() {
                      if (v == true) {
                        selected.addAll(table.rows.indexed.map((e) => e.$1));
                      } else {
                        selected.clear();
                      }
                    }),
                  ),
                ],
              );
            }
            final i = index - 1, row = table.rows[i];
            return CheckboxListTile(
              value: selected.contains(i),
              title: Text(
                row[title ?? 0],
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                [
                  for (final e in columns.entries)
                    if (e.key != CsvField.title && row[e.value].isNotEmpty)
                      '${labels[e.key.index]} · ${row[e.value]}',
                ].join('\n'),
                maxLines: 7,
                overflow: TextOverflow.ellipsis,
              ),
              onChanged: (v) => setState(() {
                if (v == true) {
                  selected.add(i);
                } else {
                  selected.remove(i);
                }
              }),
            );
          },
        ),
      ),
    );
  }
}
