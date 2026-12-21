import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/common.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/features/tasks/steps.dart';
import 'package:uuid/uuid.dart';

class StepsPanel extends ConsumerWidget {
  const StepsPanel({required this.taskId, super.key});
  final String taskId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.words, repo = ref.read(stepsRepositoryProvider);
    Future<void> edit([TaskStep? step]) async {
      final result = await showDialog<String>(
        context: context,
        builder: (_) => _StepDialog(initial: step?.title),
      );
      if (result == null || !context.mounted) return;
      await saveAction(
        context,
        () => step == null
            ? repo.add(const Uuid().v4(), taskId, result)
            : repo.rename(step.id, result),
      );
    }

    return LoadView(
      value: ref.watch(stepsProvider(taskId)),
      onRetry: () => ref.invalidate(stepsProvider(taskId)),
      data: (steps) => Column(
        children: [
          for (final step in steps)
            ListTile(
              key: ValueKey(step.id),
              contentPadding: EdgeInsets.zero,
              leading: Checkbox(
                value: step.completed,
                semanticLabel: step.title,
                onChanged: (v) =>
                    saveAction(context, () => repo.complete(step.id, v!)),
              ),
              title: Text(
                step.title,
                style: TextStyle(
                  decoration: step.completed
                      ? TextDecoration.lineThrough
                      : null,
                ),
              ),
              onTap: () => edit(step),
              trailing: IconButton(
                tooltip: s.remove,
                icon: const Icon(Icons.close),
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  await saveAction(context, () async {
                    final undo = await repo.trash(step.id);
                    if (messenger.mounted) {
                      showTaskUndo(
                        messenger,
                        s.stepDeleted,
                        s.undo,
                        s.undoFailed,
                        undo,
                        subject: step.title,
                      );
                    }
                  });
                },
              ),
            ),
          ListTile(
            leading: const Icon(Icons.add),
            title: Text(s.addStep),
            onTap: edit,
          ),
        ],
      ),
    );
  }
}

class _StepDialog extends StatefulWidget {
  const _StepDialog({this.initial});
  final String? initial;
  @override
  State<_StepDialog> createState() => _StepDialogState();
}

class _StepDialogState extends State<_StepDialog> {
  late String value = widget.initial ?? '';
  void submit() {
    if (value.trim().isNotEmpty && value.trim().runes.length <= 500) {
      Navigator.pop(context, value.trim());
    }
  }

  @override
  Widget build(BuildContext context) => SvoiDoDesign.dialog(
    hasInput: true,
    title: Text(
      widget.initial == null ? context.words.addStep : context.words.editStep,
    ),
    content: TextFormField(
      initialValue: value,
      autofocus: true,
      maxLength: 500,
      decoration: InputDecoration(
        errorText: value.trim().runes.length > 500
            ? context.words.longName
            : null,
      ),
      onChanged: (v) => setState(() => value = v),
      onFieldSubmitted: (_) => submit(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.words.cancel),
      ),
      FilledButton(
        onPressed: value.trim().isEmpty || value.trim().runes.length > 500
            ? null
            : submit,
        child: Text(context.words.save),
      ),
    ],
  );
}
