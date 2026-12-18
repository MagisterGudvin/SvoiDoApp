import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/core/storage/database.dart';

class Workload {
  Workload(this.db);
  final WorkspaceDatabase db;

  Future<void> save(String id, int? minutes) => db.transaction(() async {
    if (minutes == null) {
      await (db.delete(
        db.taskEstimates,
      )..where((t) => t.taskId.equals(id))).go();
      return;
    }
    RangeError.checkValueInInterval(minutes, 1, 1440);
    await db
        .into(db.taskEstimates)
        .insertOnConflictUpdate(TaskEstimate(taskId: id, minutes: minutes));
  });

  Future<({int known, int minutes})> sum(Set<String> ids) =>
      db.transaction(() async {
        var known = 0, minutes = 0;
        final list = ids.toList();
        for (var i = 0; i < list.length; i += 256) {
          final rows = await (db.select(
            db.taskEstimates,
          )..where((t) => t.taskId.isIn(list.skip(i).take(256)))).get();
          known += rows.length;
          for (final row in rows) {
            minutes += row.minutes;
          }
        }
        return (known: known, minutes: minutes);
      });
}

Future<void> estimateTime(
  BuildContext context,
  WorkspaceDatabase db,
  Set<String> ids, {
  bool edit = false,
}) async {
  final repo = Workload(db);
  final s = context.words;
  await saveAction(context, () async {
    final sum = await repo.sum(ids);
    if (!context.mounted) return;
    if (!edit) {
      await showDialog<void>(
        context: context,
        builder: (c) => SvoiDoDesign.dialog(
          title: Text(s.taskDuration),
          content: Text(
            '${sum.known == 0 ? s.noEstimate : s.durationSum(sum.minutes ~/ 60, sum.minutes % 60)}\n${s.timeCoverage(sum.known, ids.length)}',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: Text(s.close)),
          ],
        ),
      );
      return;
    }
    final result = await showDialog<int>(
      context: context,
      builder: (_) => _EstimateDialog(sum.minutes),
    );
    if (result != null) {
      await repo.save(ids.single, result == 0 ? null : result);
    }
  });
}

class _EstimateDialog extends StatefulWidget {
  const _EstimateDialog(this.minutes);
  final int minutes;
  @override
  State<_EstimateDialog> createState() => _EstimateDialogState();
}

class _EstimateDialogState extends State<_EstimateDialog> {
  late final field = TextEditingController(
    text: widget.minutes == 0 ? '' : '${widget.minutes}',
  );
  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.words;
    final value = field.text.isEmpty ? 0 : int.tryParse(field.text) ?? -1;
    final valid = field.text.isEmpty || (value >= 1 && value <= 1440);
    return SvoiDoDesign.dialog(
      title: Text(s.taskDuration),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.localEstimate),
            const SizedBox(height: 12),
            TextField(
              controller: field,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(4),
              ],
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: s.focusMinutes,
                errorText: valid ? null : s.focusMinutes,
              ),
            ),
            Wrap(
              spacing: 6,
              children: [
                for (final n in [5, 10, 15, 30, 60, 120])
                  ChoiceChip(
                    label: Text('$n'),
                    selected: value == n,
                    onSelected: (_) => setState(() => field.text = '$n'),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(s.cancel),
        ),
        FilledButton(
          onPressed: valid ? () => Navigator.pop(context, value) : null,
          child: Text(s.save),
        ),
      ],
    );
  }
}
