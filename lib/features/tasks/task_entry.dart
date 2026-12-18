import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:svoido/app/providers.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/features/tasks/composer.dart';
import 'package:svoido/features/tasks/task.dart';

TaskDraft? sharedDraft(String body, String? subject) {
  if (body.length > 32000 || body.contains('\u0000')) return null;
  final text = body.trim().replaceAll(RegExp(r'\r\n?'), '\n');
  if (text.isEmpty) return null;
  final heading = subject?.trim().replaceAll(RegExp(r'[\r\n]+'), ' ') ?? '';
  if (heading.isNotEmpty &&
      heading.length <= 500 &&
      heading != text &&
      !heading.contains('\u0000')) {
    return TaskDraft(title: heading, note: text);
  }
  final split = text.indexOf('\n');
  final line = split < 0 ? text : text.substring(0, split).trim();
  if (line.length > 500) {
    return TaskDraft(
      title: '${String.fromCharCodes(line.runes.take(100))}…',
      note: text,
    );
  }
  return TaskDraft(
    title: line,
    note: RegExp(r'https?://', caseSensitive: false).hasMatch(line)
        ? text
        : split < 0
        ? ''
        : text.substring(split + 1).trim(),
  );
}

Future<void> openTaskEntry(GoRouter router, Map<String, String> entry) async {
  final context = router.routerDelegate.navigatorKey.currentContext;
  if (context == null) return;
  switch (entry['kind']) {
    case 'day':
      router.push('/view/day');
      return;
    case 'search':
      router.push('/view/search');
      return;
    case 'quick':
      final list = entry['list'];
      final repo = ProviderScope.containerOf(
        context,
        listen: false,
      ).read(tasksProvider);
      final exists =
          list != null && list.isNotEmpty && await repo.hasList(list);
      if (!context.mounted) return;
      if (exists) {
        router.push('/list/${Uri.encodeComponent(list)}?add=1');
      } else {
        router.push('/view/inbox?add=1');
      }
      return;
    case 'new':
      router.push('/view/inbox?add=1');
      return;
  }
  final draft = entry['kind'] == 'share'
      ? sharedDraft(entry['body'] ?? '', entry['subject'])
      : null;
  if (draft == null) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.words.shareInvalid)));
    return;
  }
  await showComposer(context, scope: TaskScope.inbox, shared: draft);
}
