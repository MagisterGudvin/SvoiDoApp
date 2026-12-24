class TaskConflict extends StateError {
  TaskConflict() : super('task_changed');
}

String checkedName(String input, int limit) {
  final name = input.trim();
  if (name.isEmpty || name.runes.length > limit || name.contains('\u0000')) {
    throw const FormatException('name');
  }
  return name;
}

enum TaskSort { newest, important, due, title, day, manual, suggestions }

enum TaskAction { complete, reopen, important, unmark, today, trash, restore }

enum TaskScope {
  inbox,
  day,
  important,
  planned,
  all,
  done,
  list,
  search,
  trash,
}

typedef TaskQuery = ({
  TaskScope scope,
  String? listId,
  String today,
  String phrase,
  int limit,
});

String calendarDay(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

class TaskDraft {
  const TaskDraft({
    required this.title,
    this.listId,
    this.note = '',
    this.important = false,
    this.dueDay,
    this.myDay,
    this.reminder,
    this.recurrence,
  });
  final String title;
  final String? listId;
  final String note;
  final bool important;
  final String? dueDay;
  final String? myDay;
  final String? reminder;
  final String? recurrence;
}

class TaskItem {
  const TaskItem({
    required this.id,
    required this.draft,
    required this.completed,
    required this.deleted,
    required this.created,
  });
  final String id;
  final TaskDraft draft;
  final bool completed;
  final bool deleted;
  final DateTime created;
}

typedef PersonalList = ({
  String id,
  String name,
  String symbol,
  String? groupId,
});
typedef ListGroupItem = ({String id, String name});

typedef AlarmEntry = ({String id, String title, String time, int? minutes});

typedef CompletionUndo = ({int count, Future<void> Function() undo});
typedef UndoDelete = Future<void> Function();

abstract interface class TaskRepository {
  Future<T> withSelection<T>(
    Set<String> ids,
    TaskQuery query,
    Future<T> Function() action, {
    bool onlyOpen = false,
  });
  Future<UndoDelete> trashTasks(Set<String> ids, {TaskItem? expected});
  Future<UndoDelete> trashList(String id);
  Stream<List<TaskItem>> watchReminders();
  Stream<List<AlarmEntry>> watchAlarmSchedule();
  Stream<List<TaskItem>> watchTasks(
    TaskQuery query, {
    TaskSort sort = TaskSort.newest,
    // Cards only. Editing and exports must always read complete tasks.
    bool includeNotes = true,
  });
  Future<void> applyTasks(Set<String> ids, TaskAction action, {String? today});
  Future<void> moveTask(String id, {required bool up});
  Stream<TaskItem?> watchTask(String id);
  Future<List<PersonalList>> readLists();
  Future<bool> hasList(String id);
  Stream<List<PersonalList>> watchLists({bool deleted = false});
  Future<void> moveList(String id, {required bool up});
  Future<TaskDraft?> readDraft(String scope);
  Future<void> saveDraft(String scope, TaskDraft? draft);
  Future<void> submitDraft(String scope, String id, TaskDraft draft);
  Future<void> setListDeleted(String id, bool deleted);
  Stream<List<ListGroupItem>> watchGroups();
  Stream<Map<String, int>> watchCounts(String today);
  Future<UndoDelete> createBatch(List<TaskDraft> tasks, List<String> steps);
  Future<void> createTask(String id, TaskDraft draft);
  Future<void> editTask(String id, TaskDraft original, TaskDraft draft);
  Future<CompletionUndo?> completeWithUndo(Set<String> ids);
  Future<void> setCompleted(String id, bool value);
  Future<void> setImportant(String id, bool value);
  Future<void> setDeleted(String id, bool value);
  Future<String> createList(
    String name,
    String symbol,
    String? groupId, {
    List<String> initialTasks = const [],
  });
  Future<void> updateList(
    PersonalList original,
    String name,
    String symbol,
    String? groupId,
  );
  Future<void> renameGroup(String id, String name);
  Future<String> createGroup(String name);
}
