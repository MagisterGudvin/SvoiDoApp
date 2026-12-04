import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/common.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/features/profile/profile.dart';
import 'package:svoido/features/tasks/task.dart';

class AccountHeader extends StatelessWidget {
  const AccountHeader(this.profile, {super.key});
  final LocalProfile profile;
  @override
  Widget build(BuildContext context) {
    final s = context.words,
        name = profile.name.isEmpty ? s.localProfile : profile.name;
    return Row(
      children: [
        Expanded(
          child: ListTile(
            leading: CircleAvatar(
              child: Text(name.characters.first.toUpperCase()),
            ),
            title: Text(name, style: Theme.of(context).textTheme.titleMedium),
            subtitle: Text(s.syncOff),
            trailing: const Icon(Icons.expand_more),
            onTap: () async {
              final route = await choose(context, s.account, [
                (value: '/settings', label: s.settings),
                (value: '/cloud', label: s.connectYandex),
              ]);
              if (route != null && context.mounted) context.push(route);
            },
          ),
        ),
        IconButton(
          tooltip: s.search,
          onPressed: () => context.push('/view/search'),
          icon: const Icon(Icons.search),
        ),
        const SizedBox(width: 8),
      ],
    );
  }
}

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.words, profile = ref.watch(profileProvider).asData?.value;
    if (profile == null) return const SizedBox.shrink();
    final day =
        ref.watch(todayProvider).asData?.value ?? calendarDay(DateTime.now());
    final counts = ref.watch(countsProvider(day));
    final lists = ref.watch(listsProvider), groups = ref.watch(groupsProvider);
    final smart = [
      (TaskScope.day, Icons.wb_sunny_outlined),
      (TaskScope.important, Icons.star_outline),
      (TaskScope.planned, Icons.event_outlined),
      (TaskScope.inbox, Icons.inbox_outlined),
      (TaskScope.all, Icons.layers_outlined),
      (TaskScope.done, Icons.task_alt),
    ];
    Widget personal(PersonalList item, Map<String, int> values) => ListTile(
      leading: item.symbol.isEmpty
          ? const Icon(Icons.list_alt)
          : Text(item.symbol, style: Theme.of(context).textTheme.titleLarge),
      title: Text(item.name),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${values[item.id] ?? 0}'),
          IconButton(
            tooltip: s.edit,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => _CreateDialog(group: false, item: item),
            ),
          ),
        ],
      ),
      onTap: () => context.push('/list/${item.id}'),
    );
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AccountHeader(profile),
            const Divider(height: 1),
            Expanded(
              child: LoadView(
                value: counts,
                onRetry: () => ref.invalidate(countsProvider(day)),
                data: (values) => ListView(
                  children: [
                    for (final (scope, icon) in smart)
                      ListTile(
                        leading: Icon(
                          icon,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        title: Text(scopeName(s, scope)),
                        trailing: Text('${values[scope.name] ?? 0}'),
                        onTap: () => context.push('/view/${scope.name}'),
                      ),
                    if ((values['trash'] ?? 0) > 0)
                      ListTile(
                        leading: const Icon(Icons.delete_outline),
                        title: Text(s.trash),
                        trailing: Text('${values['trash']}'),
                        onTap: () => context.push('/view/trash'),
                      ),
                    const Divider(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                      child: Text(
                        s.yourLists,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    LoadView(
                      value: lists,
                      onRetry: () => ref.invalidate(listsProvider),
                      data: (items) => LoadView(
                        value: groups,
                        onRetry: () => ref.invalidate(groupsProvider),
                        data: (folders) => Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final item in items.where(
                              (l) => l.groupId == null,
                            ))
                              personal(item, values),
                            for (final group in folders)
                              ExpansionTile(
                                key: PageStorageKey(group.id),
                                leading: const Icon(Icons.folder_outlined),
                                title: Row(
                                  children: [
                                    Expanded(child: Text(group.name)),
                                    IconButton(
                                      tooltip: s.edit,
                                      icon: const Icon(Icons.edit_outlined),
                                      onPressed: () => showDialog<void>(
                                        context: context,
                                        builder: (_) => _CreateDialog(
                                          group: true,
                                          folder: group,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                children:
                                    items.any((l) => l.groupId == group.id)
                                    ? [
                                        for (final item in items.where(
                                          (l) => l.groupId == group.id,
                                        ))
                                          personal(item, values),
                                      ]
                                    : [ListTile(title: Text(s.emptyGroup))],
                              ),
                            if (items.isEmpty && folders.isEmpty)
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Text(s.noLists),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: TextButton.icon(
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (_) => const _CreateDialog(group: false),
                      ),
                      icon: const Icon(Icons.add),
                      label: Text(s.newList),
                    ),
                  ),
                  IconButton(
                    tooltip: s.newGroup,
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (_) => const _CreateDialog(group: true),
                    ),
                    icon: const Icon(Icons.create_new_folder_outlined),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateDialog extends ConsumerStatefulWidget {
  const _CreateDialog({required this.group, this.item, this.folder});
  final PersonalList? item;
  final ListGroupItem? folder;
  bool get editing => item != null || folder != null;
  final bool group;
  @override
  ConsumerState<_CreateDialog> createState() => _CreateState();
}

class _CreateState extends ConsumerState<_CreateDialog> {
  late final text = TextEditingController(
    text: widget.item?.name ?? widget.folder?.name ?? '',
  );
  late String symbol = widget.item?.symbol ?? '';
  late String? groupId = widget.item?.groupId;
  bool busy = false;
  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy || text.text.trim().isEmpty) return;
    setState(() => busy = true);
    final repo = ref.read(tasksProvider);
    final ok = await saveAction(context, () async {
      if (widget.item case final item?) {
        await repo.updateList(item, text.text, symbol, groupId);
      } else if (widget.folder case final folder?) {
        await repo.renameGroup(folder.id, text.text);
      } else if (widget.group) {
        await repo.createGroup(text.text);
      } else {
        await repo.createList(text.text, symbol, groupId);
      }
    });
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.words,
        groups = ref.watch(groupsProvider).asData?.value ?? [];
    return AlertDialog(
      title: Text(
        widget.editing
            ? s.edit
            : widget.group
            ? s.newGroup
            : s.newList,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: text,
              autofocus: true,
              maxLength: 160,
              decoration: InputDecoration(labelText: s.name),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => submit(),
            ),
            if (!widget.group) ...[
              Wrap(
                spacing: 4,
                children: [
                  for (final v in ['', '🏠', '📚', '🌿', '⭐', '🛒'])
                    ChoiceChip(
                      label: v.isEmpty ? const Icon(Icons.list_alt) : Text(v),
                      selected: symbol == v,
                      tooltip: v.isEmpty ? s.listIcon : v,
                      onSelected: (_) => setState(() => symbol = v),
                    ),
                ],
              ),
              if (groups.isNotEmpty)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(s.group),
                  subtitle: Text(
                    groups.where((g) => g.id == groupId).firstOrNull?.name ??
                        s.ungrouped,
                  ),
                  onTap: () async {
                    final result = await choose(context, s.group, [
                      (value: '', label: s.ungrouped),
                      for (final g in groups) (value: g.id, label: g.name),
                    ]);
                    if (result != null && mounted) {
                      setState(() => groupId = result.isEmpty ? null : result);
                    }
                  },
                ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: Text(s.cancel),
        ),
        FilledButton(
          onPressed: busy || text.text.trim().isEmpty ? null : submit,
          child: Text(widget.editing ? s.save : s.create),
        ),
      ],
    );
  }
}
