import 'package:svoido/features/profile/yandex_identity.dart';
import 'package:svoido/app/reading.dart';
import 'package:svoido/features/home/list_symbols.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/common.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/app/providers.dart';

import 'package:svoido/features/tasks/task.dart';

class AccountHeader extends ConsumerWidget {
  const AccountHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.words, theme = Theme.of(context);
    final colors = theme.colorScheme;
    final profile = ref.watch(profileProvider).asData?.value;
    if (profile == null) return const SizedBox.shrink();
    final identity = ref.watch(identityProvider).asData?.value;
    final display = identity?['name'] ?? profile.name;
    final name = display.isEmpty ? s.localProfile : display;
    final avatar = Container(
      width: 46,
      height: 46,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff1463f3), Color(0xff184cb3)],
        ),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: display.isEmpty
          ? const Icon(Icons.person_outline_rounded, color: Colors.white)
          : Text(
              name.characters.first.toUpperCase(),
              style: theme.textTheme.titleLarge?.copyWith(color: Colors.white),
            ),
    );
    return Tooltip(
      message: s.profileMenu,
      child: InkWell(
        borderRadius: SvoiDoDesign.controlRadius,
        child: Row(
          children: [
            ExcludeSemantics(
              child: AccountPhoto(
                identity?['account'],
                identity?['avatar'],
                fallback: avatar,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                display.isEmpty ? name : s.greet(name),
                maxLines: SvoiDoDesign.shortLandscape(context) ? 1 : 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        onTap: () async {
          final route = await choose(context, s.account, [
            (value: '/settings', label: s.settings),
            (value: '/cloud', label: s.cloudTitle),
          ]);
          if (route != null && context.mounted) context.push(route);
        },
      ),
    );
  }
}

void _showEditor(
  BuildContext context, {
  required bool group,
  PersonalList? item,
  ListGroupItem? folder,
}) {
  showDialog<void>(
    context: context,
    builder: (_) => _CreateDialog(group: group, item: item, folder: folder),
  );
}

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.words, theme = Theme.of(context);
    final profile = ref.watch(profileProvider).asData?.value;
    if (profile == null) return const SizedBox.shrink();
    final day =
        ref.watch(todayProvider).asData?.value ?? calendarDay(DateTime.now());
    // Start all reads before the first layout. Otherwise the smart rows
    // occupy the viewport until folders arrive and displace them again.
    final lists = ref.watch(listsProvider);
    final groups = ref.watch(groupsProvider);
    final counts = ref.watch(countsProvider(day));
    final dark = theme.brightness == Brightness.dark;
    const smart = [
      (
        TaskScope.day,
        Icons.wb_sunny_outlined,
        Color(0xff85bdff),
        Color(0xff21609b),
      ),
      (
        TaskScope.important,
        Icons.star_outline_rounded,
        Color(0xffff978d),
        Color(0xffa44239),
      ),
      (
        TaskScope.planned,
        Icons.calendar_month_outlined,
        Color(0xff81dfd0),
        Color(0xff176c65),
      ),
      (
        TaskScope.inbox,
        Icons.inbox_outlined,
        Color(0xff9faff7),
        Color(0xff515b9e),
      ),
      (
        TaskScope.all,
        Icons.layers_outlined,
        Color(0xffb1a3ff),
        Color(0xff6a4da5),
      ),
      (
        TaskScope.done,
        Icons.check_circle_outline_rounded,
        Color(0xff65e3b4),
        Color(0xff167458),
      ),
    ];
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: LoadView(
                    value: counts,
                    onRetry: () => ref.invalidate(countsProvider(day)),
                    data: (values) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: CustomScrollView(
                        scrollCacheExtent: const ScrollCacheExtent.pixels(140),
                        slivers: [
                          _PersonalLists(
                            counts: values,
                            groups: groups,
                            lists: lists,
                          ),
                          SliverList.list(
                            children: [
                              const SizedBox(height: 2),
                              for (final (scope, icon, darkColor, lightColor)
                                  in smart)
                                _OverviewRow(
                                  leading: Icon(
                                    icon,
                                    color: dark ? darkColor : lightColor,
                                  ),
                                  title: scopeName(s, scope),
                                  trailing: _CountPill(values[scope.name] ?? 0),
                                  onTap: () =>
                                      context.push('/view/${scope.name}'),
                                ),
                              if ((values['trash'] ?? 0) > 0)
                                _OverviewRow(
                                  leading: Icon(
                                    Icons.delete_outline_rounded,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                  title: s.trash,
                                  trailing: _CountPill(values['trash']!),
                                  onTap: () => context.push('/view/trash'),
                                ),
                              const Padding(
                                padding: EdgeInsets.fromLTRB(8, 12, 8, 4),
                                child: Divider(height: 1),
                              ),
                            ],
                          ),

                          const SliverToBoxAdapter(child: SizedBox(height: 12)),
                        ],
                      ),
                    ),
                  ),
                ),
                if (!SvoiDoDesign.shortLandscape(context))
                  Padding(
                    padding: SvoiDoDesign.footerPadding,
                    child: FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        backgroundColor: theme.colorScheme.primaryContainer,
                        foregroundColor: theme.colorScheme.onPrimaryContainer,
                      ),
                      onPressed: () => _showEditor(context, group: false),
                      icon: const Icon(Icons.add_rounded, size: 26),
                      label: Text(s.newList),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PersonalLists extends ConsumerStatefulWidget {
  const _PersonalLists({
    required this.counts,
    required this.groups,
    required this.lists,
  });
  final AsyncValue<List<PersonalList>> lists;
  final AsyncValue<List<ListGroupItem>> groups;
  final Map<String, int> counts;

  @override
  ConsumerState<_PersonalLists> createState() => _PersonalListsState();
}

class _PersonalListsState extends ConsumerState<_PersonalLists> {
  bool showLists = true;
  bool manageLists = false;

  Widget personal(PersonalList item, int index, int length) => _OverviewRow(
    title: item.name,
    leading: ListSymbol(item.symbol),
    tone: symbolColor(context, item.symbol),
    count: widget.counts[item.id] ?? 0,
    trailing: manageLists
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final up in [true, false])
                IconButton(
                  tooltip: up ? context.words.moveUp : context.words.moveDown,
                  onPressed: (up ? index == 0 : index == length - 1)
                      ? null
                      : () => saveAction(
                          context,
                          () =>
                              ref.read(tasksProvider).moveList(item.id, up: up),
                        ),
                  icon: Icon(
                    up
                        ? Icons.arrow_upward_rounded
                        : Icons.arrow_downward_rounded,
                    size: 20,
                  ),
                ),
              const Icon(Icons.edit_outlined, size: 18),
            ],
          )
        : const Icon(Icons.chevron_right_rounded),
    onTap: () {
      if (manageLists) {
        _showEditor(context, group: false, item: item);
      } else {
        context.push('/list/${item.id}');
      }
    },
    onLongPress: () => _showEditor(context, group: false, item: item),
  );

  Widget _groupTile(ListGroupItem group, List<PersonalList> members) {
    final s = context.words, theme = Theme.of(context);
    return ExpansionTile(
      key: PageStorageKey(group.id),
      expansionAnimationStyle: SvoiDoDesign.sheetMotion(context),
      tilePadding: const EdgeInsets.symmetric(horizontal: 10),
      childrenPadding: const EdgeInsetsDirectional.only(start: 22),
      shape: const Border(),
      collapsedShape: const Border(),
      leading: Icon(Icons.folder_outlined, color: theme.colorScheme.primary),
      title: Text(group.name, style: theme.textTheme.bodyLarge),
      trailing: manageLists
          ? IconButton(
              tooltip: s.edit,
              icon: const Icon(Icons.edit_outlined, size: 20),
              onPressed: () => _showEditor(context, group: true, folder: group),
            )
          : null,
      children: [
        if (members.isEmpty)
          ListTile(title: Text(s.emptyGroup, style: theme.textTheme.bodySmall))
        else
          // Do not allocate cards or their callbacks for collapsed folders.
          Builder(
            builder: (_) => Column(
              children: [
                for (final (index, item) in members.indexed)
                  personal(item, index, members.length),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.words;
    final lists = widget.lists, groups = widget.groups;
    final items = lists.asData?.value;
    final folders = groups.asData?.value;
    final hasLists =
        (items?.isNotEmpty ?? false) || (folders?.isNotEmpty ?? false);
    final members = <String?, List<PersonalList>>{};
    if (showLists && items != null) {
      for (final item in items) {
        (members[item.groupId] ??= []).add(item);
      }
    }
    final landscape = SvoiDoDesign.shortLandscape(context);
    final loose = members[null] ?? const <PersonalList>[];
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: landscape ? kToolbarHeight : SvoiDoDesign.toolbar,
                  child: Row(
                    children: [
                      const Expanded(child: AccountHeader()),
                      if (landscape)
                        IconButton.filled(
                          tooltip: s.newList,
                          icon: const Icon(Icons.add_rounded),
                          onPressed: () => _showEditor(context, group: false),
                        ),
                      if (manageLists)
                        IconButton(
                          tooltip: s.finishManagingLists,
                          onPressed: () => setState(() => manageLists = false),
                          icon: const Icon(Icons.check_rounded),
                        )
                      else
                        IconButton(
                          tooltip: s.search,
                          onPressed: () => context.push('/view/search'),
                          icon: const Icon(Icons.search_rounded),
                        ),
                      PopupMenuButton<String>(
                        tooltip: s.more,
                        popUpAnimationStyle: SvoiDoDesign.menuMotion(context),
                        onSelected: (value) {
                          if (value == 'templates') _chooseTemplate(context);
                          if (value == 'group') {
                            _showEditor(context, group: true);
                          }
                          if (value == 'manage') {
                            setState(() {
                              manageLists = !manageLists;
                              showLists = true;
                            });
                          }
                        },
                        itemBuilder: (_) => [
                          if (hasLists)
                            RoundedMenuItem(
                              value: 'manage',
                              child: Text(
                                manageLists
                                    ? s.finishManagingLists
                                    : s.manageLists,
                              ),
                            ),
                          RoundedMenuItem(
                            value: 'templates',
                            child: Text(s.listTemplates),
                          ),
                          RoundedMenuItem(
                            value: 'group',
                            child: Text(s.newGroup),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: SvoiDoDesign.titleInset),
                Semantics(
                  header: true,
                  expanded: showLists,
                  button: true,
                  child: InkWell(
                    borderRadius: SvoiDoDesign.controlRadius,
                    onTap: () => setState(() => showLists = !showLists),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Align(
                        alignment: AlignmentDirectional.topStart,
                        child: Text(
                          s.yourLists,
                          style: landscape
                              ? SvoiDoDesign.sectionTitle
                              : SvoiDoDesign.screenTitle,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (showLists)
          if (items == null || folders == null)
            SliverToBoxAdapter(
              child: LoadView(
                value: lists,
                onRetry: () => ref.invalidate(listsProvider),
                data: (_) => LoadView(
                  value: groups,
                  onRetry: () => ref.invalidate(groupsProvider),
                  data: (_) => const SizedBox.shrink(),
                ),
              ),
            )
          else if (!hasLists)
            SliverToBoxAdapter(
              child: ListTile(
                leading: const Icon(Icons.dashboard_customize_outlined),
                title: Text(s.listTemplates),
                onTap: () => _chooseTemplate(context),
              ),
            )
          else
            SliverList.builder(
              itemCount: loose.length + folders.length,
              itemBuilder: (context, index) {
                if (index < loose.length) {
                  return personal(loose[index], index, loose.length);
                }
                final group = folders[index - loose.length];
                return _groupTile(group, members[group.id] ?? const []);
              },
            ),
      ],
    );
  }
}

class _OverviewRow extends StatelessWidget {
  const _OverviewRow({
    required this.leading,
    this.count,
    this.tone,
    required this.title,
    required this.trailing,
    required this.onTap,
    this.onLongPress,
  });
  final Widget leading;
  final int? count;
  final Color? tone;
  final String title;
  final Widget trailing;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: colors.surfaceContainer,
        borderRadius: SvoiDoDesign.controlRadius,
        child: InkWell(
          borderRadius: SvoiDoDesign.controlRadius,
          onTap: onTap,
          onLongPress: onLongPress,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight:
                  (count == null ? 52.0 : 68.0) +
                  6 * ReadingLayout.spacingOf(context),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: count == null ? 32 : 48,
                      height: count == null ? 32 : 48,
                      alignment: Alignment.center,
                      decoration: tone == null
                          ? null
                          : BoxDecoration(
                              color: tone!.withValues(alpha: .13),
                              borderRadius: SvoiDoDesign.tileRadius,
                            ),
                      child: leading,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (count != null)
                          Text(
                            context.words.listTotal(count!),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconTheme.merge(
                    data: IconThemeData(color: colors.onSurfaceVariant),
                    child: trailing,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CountPill extends StatelessWidget {
  const _CountPill(this.count);
  final int count;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: const StadiumBorder(),
        color: theme.colorScheme.surfaceContainerHighest,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        child: Text(
          '$count',
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

typedef _Template = ({String name, String icon, String tasks});

Future<void> _chooseTemplate(BuildContext context) async {
  final s = context.words;
  final templates = <_Template>[
    (name: s.homeTemplate, icon: '🏠', tasks: s.homeTasks),
    (name: s.parentsTemplate, icon: '🎒', tasks: s.parentsTasks),
    (name: s.fitnessTemplate, icon: '🌿', tasks: s.fitnessTasks),
    (name: s.projectTemplate, icon: '🚀', tasks: s.projectTasks),
    (name: s.booksTemplate, icon: '📚', tasks: s.booksTasks),
    (name: s.billsTemplate, icon: '🧾', tasks: s.billsTasks),
  ];
  final selected = await choose(context, s.listTemplates, [
    for (final template in templates)
      (value: template, label: '${template.icon}  ${template.name}'),
  ]);
  if (selected == null || !context.mounted) return;
  final id = await showDialog<String>(
    context: context,
    builder: (_) => _CreateDialog(group: false, template: selected),
  );
  if (id != null && context.mounted) context.push('/list/$id');
}

class _CreateDialog extends ConsumerStatefulWidget {
  const _CreateDialog({
    required this.group,
    this.item,
    this.folder,
    this.template,
  });
  final _Template? template;
  final PersonalList? item;
  final ListGroupItem? folder;
  bool get editing => item != null || folder != null;
  final bool group;
  @override
  ConsumerState<_CreateDialog> createState() => _CreateState();
}

class _CreateState extends ConsumerState<_CreateDialog> {
  late final text = TextEditingController(
    text:
        widget.item?.name ?? widget.folder?.name ?? widget.template?.name ?? '',
  );
  late String symbol = widget.item?.symbol ?? widget.template?.icon ?? '';
  late String? groupId = widget.item?.groupId;
  late String taskText = widget.template?.tasks ?? '';
  List<String> get titles => taskText
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();
  bool get tooLong => titles.any((line) => line.length > 500);
  bool busy = false;
  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  Future<void> removeList(PersonalList item) async {
    final s = context.words;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => SvoiDoDesign.dialog(
        title: Text(item.name),
        content: Text(s.moveListToTrash),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(s.remove),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || busy) return;
    setState(() => busy = true);
    late UndoDelete undo;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await saveAction(context, () async {
      undo = await ref.read(tasksProvider).trashList(item.id);
    });
    if (ok && messenger.mounted) {
      showTaskUndo(
        messenger,
        s.listDeleted,
        s.undo,
        s.undoFailed,
        undo,
        subject: item.name,
      );
    }
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() => busy = false);
    }
  }

  Future<void> submit() async {
    if (busy || text.text.trim().isEmpty || tooLong) return;
    String? createdId;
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
        createdId = await repo.createList(
          text.text,
          symbol,
          groupId,
          initialTasks: titles,
        );
      }
    });
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, widget.template == null ? null : createdId);
    } else {
      setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.words,
        groups = ref.watch(groupsProvider).asData?.value ?? [];
    return SvoiDoDesign.dialog(
      hasInput: true,
      title: Text(
        widget.editing
            ? s.edit
            : widget.group
            ? s.newGroup
            : s.newList,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: text,
            autofocus: widget.template == null,
            maxLength: 160,
            decoration: InputDecoration(labelText: s.name),
            onChanged: (_) => setState(() {}),
            onSubmitted: widget.template == null ? (_) => submit() : null,
          ),
          if (widget.template != null) ...[
            const SizedBox(height: SvoiDoDesign.compactGap),
            TextFormField(
              initialValue: taskText,
              enabled: !busy,
              minLines: 3,
              maxLines: 7,
              keyboardType: TextInputType.multiline,
              decoration: InputDecoration(
                labelText: s.templateTasks,
                errorText: tooLong ? s.longTask : null,
              ),
              onChanged: (value) => setState(() => taskText = value),
            ),
            const SizedBox(height: 12),
          ],
          if (!widget.group) ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: ListSymbol(symbol),
              title: Text(s.listIcon),
              trailing: const Icon(Icons.chevron_right),
              onTap: busy
                  ? null
                  : () async {
                      final value = await chooseSymbol(context, symbol);
                      if (mounted && value != null) {
                        setState(() => symbol = value);
                      }
                    },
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
      actions: [
        if (widget.item case final item?)
          IconButton(
            tooltip: s.deleteList,
            icon: const Icon(Icons.delete_outline),
            onPressed: busy ? null : () => removeList(item),
          ),

        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: Text(s.cancel),
        ),
        FilledButton(
          onPressed: busy || text.text.trim().isEmpty || tooLong
              ? null
              : submit,
          child: Text(widget.editing ? s.save : s.create),
        ),
      ],
    );
  }
}
