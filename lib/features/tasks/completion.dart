import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/common.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/features/tasks/task.dart';

Future<void> toggleCompletion(
  BuildContext context,
  TaskRepository repo,
  TaskItem item,
) async {
  await saveAction(
    context,
    () => item.completed
        ? repo.setCompleted(item.id, false)
        : completeTask(context, repo, item.id, item.draft.title),
  );
}

Future<void> completeTask(
  BuildContext context,
  TaskRepository repo,
  String id,
  String title,
) async {
  // The task row can disappear before the write returns.
  final messenger = ScaffoldMessenger.of(context);
  final words = context.words;
  final result = await repo.completeWithUndo({id});
  if (result == null || !messenger.mounted) return;
  await showTaskUndo(
    messenger,
    words.taskCompleted,
    words.undo,
    words.undoFailed,
    result.undo,
    subject: title,
    icon: Icons.check_circle_outline,
  );
}
