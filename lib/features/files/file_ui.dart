import 'package:svoido/app/glass.dart';
import 'package:svoido/features/files/auto_copies.dart';
import 'package:svoido/features/files/csv_mapping.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:svoido/features/files/password.dart';

import 'dart:convert';

import 'package:svoido/app/providers.dart';
import 'package:svoido/features/tasks/input_settings.dart';
import 'package:svoido/features/tasks/paste.dart';
import 'package:svoido/features/tasks/schedule_picker.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:svoido/features/home/navigation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/common.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/features/files/files.dart';

void _message(BuildContext context, String text) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}

Future<bool> _confirm(
  BuildContext context,
  String title,
  String body,
  String action,
) async {
  final s = context.words;
  return await showDialog<bool>(
        context: context,
        builder: (c) => SvoiDoDesign.dialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;
}

class AttachmentsPanel extends ConsumerStatefulWidget {
  const AttachmentsPanel(this.taskId, {super.key});
  final String taskId;
  @override
  ConsumerState<AttachmentsPanel> createState() => _AttachmentsState();
}

class _AttachmentsState extends ConsumerState<AttachmentsPanel> {
  bool busy = false;
  Future<void> act([FileInfo? file]) async {
    if (busy) return;
    final s = context.words;
    final repo = ref.read(filesProvider);
    setState(() => busy = true);
    try {
      if (file == null) {
        final choice = await choose(context, s.addFile, [
          (value: 'photo', label: s.galleryLabel),
          (value: 'pick', label: s.filesLabel),
        ]);
        if (choice == null || !mounted) return;
        final data = await fileChannel.invokeMapMethod<String, dynamic>(choice);
        if (data == null || !mounted) return;
        await repo.add(
          widget.taskId,
          data['name'] as String,
          data['mime'] as String,
          data['bytes'] as Uint8List,
        );
      } else {
        final choice = await choose(context, file.name, [
          (value: 'view', label: s.fileOpen),
          (value: 'save', label: s.fileSave),
          (value: 'delete', label: s.remove),
        ]);
        if (choice == null || !mounted) return;
        if (choice == 'delete') {
          if (await _confirm(
            context,
            s.fileDelete,
            '${file.name}\n\n${s.fileDeleteHint}',
            s.remove,
          )) {
            await repo.remove(file.id);
          }
        } else {
          final content = await repo.get(file.id);
          if (!mounted) return;
          final ok = await fileChannel.invokeMethod<bool>(choice, {
            'name': content.name,
            'mime': content.mime,
            'bytes': content.payload,
          });
          if (mounted && ok == true && choice == 'save') {
            _message(context, s.fileSaved);
          }
        }
      }
    } on Object catch (e) {
      if (mounted) {
        _message(context, switch (e) {
          DuplicateFile() => s.fileExists,
          FileLimit() || PlatformException(code: 'limit') => s.fileBig,
          PlatformException(code: 'viewer') => s.fileViewer,
          _ => s.fileError,
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.words, theme = Theme.of(context);
    final provider = taskFilesProvider(widget.taskId);
    return LoadView(
      value: ref.watch(provider),
      onRetry: () => ref.invalidate(provider),
      data: (files) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(height: 24),
          Row(
            children: [
              const Icon(Icons.attach_file_rounded, size: 21),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${s.attachmentHeader} (${files.length})',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: s.addFile,
                onPressed: busy ? null : () => act(),
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          for (final f in files)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                f.mime.startsWith('image/')
                    ? Icons.image_outlined
                    : Icons.description_outlined,
                color: theme.colorScheme.primary,
              ),
              title: Text(f.name, maxLines: 2, overflow: TextOverflow.ellipsis),
              subtitle: Text(
                f.size < 1024
                    ? '${f.size} ${s.bytesUnit}'
                    : f.size < 1048576
                    ? '${(f.size / 1024).ceil()} ${s.kiloUnit}'
                    : '${(f.size / 1048576).toStringAsFixed(1)} ${s.megaUnit}',
              ),
              trailing: const Icon(Icons.more_vert),
              onTap: busy ? null : () => act(f),
            ),
          Text(
            s.attachmentLocal,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class TransferScreen extends ConsumerStatefulWidget {
  const TransferScreen({this.onSelect, super.key});
  final DockSelection? onSelect;
  @override
  ConsumerState<TransferScreen> createState() => _TransferState();
}

class _TransferState extends ConsumerState<TransferScreen> {
  bool busy = false;
  String? report;
  Future<void> run(String format) async {
    if (busy) return;
    final s = context.words, repo = ref.read(transferProvider);
    final microsoft = format == 'microsoft';
    var applying = false;
    setState(() {
      busy = true;
      report = null;
    });
    try {
      if (format == 'text' || format == 'clipboard') {
        String raw;
        if (format == 'clipboard') {
          raw = (await Clipboard.getData(Clipboard.kTextPlain))?.text ?? '';
        } else {
          final data = await fileChannel.invokeMapMethod<String, dynamic>(
            'import',
            {'mime': 'text/*'},
          );
          if (data == null || !mounted) return;
          final bytes = data['bytes'] as Uint8List;
          if (bytes.length > 1048576) throw const FormatException('text');
          raw = utf8.decode(bytes);
        }
        if (!mounted) return;
        if (raw.length > 1048576 ||
            utf8.encode(raw).length > 1048576 ||
            raw.contains('\u0000')) {
          throw const FormatException('text');
        }
        final lists = await ref.read(tasksProvider).readLists();
        if (!mounted) return;
        final smart = await ref.read(inputOption('smart').future);
        if (!mounted) return;
        final times = await ref.read(suggestedTimes.future);
        if (!mounted) return;
        final plan = await previewPaste(
          context,
          raw,
          const TaskDraft(title: ''),
          lists,
          smart,
          times: times,
        );
        if (!mounted || plan == null) return;
        final alarms =
            plan.tasks.map((t) => t.reminder).whereType<String>().toList()
              ..sort();
        if (alarms.isNotEmpty) {
          final time = await validateReminder(
            context,
            DateTime.parse(alarms.first),
          );
          if (time == null || !mounted) return;
        }
        applying = true;
        final undo = await ref
            .read(tasksProvider)
            .createBatch(plan.tasks, plan.steps);
        if (!mounted) return;
        showTaskUndo(
          ScaffoldMessenger.of(context),
          s.importComplete(plan.tasks.length),
          s.undo,
          s.undoFailed,
          undo,
          icon: Icons.playlist_add_check,
        );
      } else if (format == 'import' || microsoft || format == 'external') {
        final data = await fileChannel.invokeMapMethod<String, dynamic>(
          'import',
        );
        if (!mounted || data == null) return;
        var bytes = data['bytes'] as Uint8List;
        if (format == "import" &&
            bytes.length >= 4 &&
            bytes[0] == 83 &&
            bytes[1] == 86 &&
            bytes[2] == 66 &&
            bytes[3] == 75) {
          final password = await showDialog<String>(
            context: context,
            builder: (_) => const BackupPassword(create: false),
          );
          if (password == null || !mounted) return;
          bytes = (await fileChannel.invokeMethod<Uint8List>('decrypt', {
            'password': password,
            'bytes': bytes,
          }))!;
          if (!mounted) return;
        }
        final ImportPlan plan;
        if (format == 'external') {
          final table = await compute(CsvTable.decode, bytes);
          if (!mounted) return;
          final mapping = await Navigator.of(context).push<CsvSelection>(
            MaterialPageRoute(builder: (_) => CsvMapping(table)),
          );
          if (!mounted || mapping == null) return;
          plan = await table.preview(repo, mapping.columns, mapping.rows);
        } else if (microsoft) {
          final source = MicrosoftTodo.decode(bytes);
          if (source.length == 0) {
            report = s.noLists;
            return;
          }
          final selection = await Navigator.of(context).push<Set<int>>(
            MaterialPageRoute(builder: (_) => _SelectLists(source)),
          );
          if (selection == null || !mounted) return;
          plan = await source.preview(repo, selection);
        } else {
          plan = await repo.preview(bytes);
        }
        if (!mounted) return;
        final summary = s.importSummary(
          plan.number('file'),
          plan.number('group'),
          plan.number('list'),
          plan.skipped,
          plan.number('step'),
          plan.number('task'),
        );
        if (plan.count == 0) {
          report = summary;
          return;
        }
        setState(() => busy = false);
        final accepted = await _confirm(
          context,
          s.importPreview,
          '$summary\n\n${microsoft ? s.msNotice : s.importNotice}\n\n${s.backupSafety}',
          s.importNow,
        );
        if (!accepted || !mounted) return;
        setState(() => busy = true);
        applying = true;
        await repo.apply(plan);
        report = '${s.importComplete(plan.count)}\n$summary';
      } else {
        final csv = format == 'csv';
        final protect = format == 'svbk';
        final password = protect
            ? await showDialog<String>(
                context: context,
                builder: (_) => const BackupPassword(create: true),
              )
            : null;
        if (!mounted || (protect && password == null)) return;
        var bytes = await repo.export(csv: csv);
        if (!mounted) return;
        if (protect) {
          if (bytes.length > archiveLimit - 49) throw FileLimit();
          bytes = (await fileChannel.invokeMethod<Uint8List>('encrypt', {
            'password': password,
            'bytes': bytes,
          }))!;
        }
        if (!mounted) return;
        final date = DateTime.now().toIso8601String().substring(0, 10);
        final ok = await fileChannel.invokeMethod<bool>('save', {
          'name': 'SvoiDo-$date.$format',
          'backup': !csv,
          'mime': protect
              ? 'application/octet-stream'
              : csv
              ? 'text/csv'
              : 'application/json',
          'bytes': bytes,
        });
        if (ok == true) report = s.fileSaved;
      }
    } on Object catch (e) {
      report = switch (e) {
        FileLimit() || PlatformException(code: 'limit') => s.importLimit,
        PlatformException(code: 'unlock') => s.badPassword,
        PlatformException(code: 'unsupported') => s.backupUnsupported,
        ChangedWorkspace() => s.importAgain,
        PlatformException() => s.fileError,
        _ when applying => s.importFailed,
        _ when format == 'text' || format == 'clipboard' => s.badText,
        _ when format == 'external' => s.csvInvalid,
        _ when microsoft => s.msInvalid,
        _ => format == 'import' ? s.importInvalid : s.fileError,
      };
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.words, theme = Theme.of(context);
    final screen = GlassScaffold(
      workspace: true,
      backgroundColor: widget.onSelect == null ? null : Colors.transparent,
      appBar: SvoiDoDesign.pageBar(
        context,
        s.dataTransfer,
        backgroundColor: widget.onSelect == null ? null : Colors.transparent,
      ),
      body: GlassBody(
        builder: (insets) => SingleChildScrollView(
          padding: insets + const EdgeInsets.all(SvoiDoDesign.gutter),
          child: Column(
            spacing: SvoiDoDesign.compactGap,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (busy) const LinearProgressIndicator(),
              if (report != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Semantics(liveRegion: true, child: Text(report!)),
                  ),
                ),
              for (final (format, icon, title, body) in [
                (
                  'json',
                  Icons.inventory_2_outlined,
                  s.fileBackup,
                  s.backupHelp,
                ),
                ('csv', Icons.table_chart_outlined, s.fileCsv, s.csvHelp),
                (
                  'import',
                  Icons.file_download_outlined,
                  s.fileImport,
                  s.importHelp,
                ),
                (
                  'microsoft',
                  Icons.playlist_add_check_rounded,
                  s.msTitle,
                  s.msHelp,
                ),
                (
                  'svbk',
                  Icons.lock_outline,
                  s.protectedBackup,
                  s.backupWarning,
                ),
                (
                  'external',
                  Icons.table_rows_outlined,
                  s.csvExternal,
                  s.csvHint,
                ),
                ('text', Icons.description_outlined, s.importText, s.textLimit),
                (
                  'clipboard',
                  Icons.content_paste,
                  s.readClipboard,
                  s.textLimit,
                ),
              ])
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    leading: Icon(icon, color: theme.colorScheme.primary),
                    title: Text(title),
                    subtitle: Text(body),
                    onTap: busy ? null : () => run(format),
                  ),
                ),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.backup_outlined),
                  title: Text(s.autoCopies),
                  onTap: busy
                      ? null
                      : () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const AutoCopies()),
                        ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(s.filePrivacy, style: theme.textTheme.bodySmall),
              ),
            ],
          ),
        ),
      ),
    );
    final select = widget.onSelect;
    if (select == null) return screen;
    return WorkspaceFrame(
      current: 3,
      onSelect: (i, colors) {
        if (!busy) select(i, colors);
      },
      child: screen,
    );
  }
}

class _SelectLists extends StatefulWidget {
  const _SelectLists(this.source);
  final MicrosoftTodo source;

  @override
  State<_SelectLists> createState() => _SelectListsState();
}

class _SelectListsState extends State<_SelectLists> {
  final chosen = <int>{};

  @override
  Widget build(BuildContext context) {
    final s = context.words, source = widget.source;
    return GlassScaffold(
      appBar: SvoiDoDesign.pageBar(context, s.msChoose),
      body: SafeArea(
        top: false,
        bottom: false,
        child: ListView.builder(
          itemCount: source.length + 2,
          itemBuilder: (_, index) {
            if (index == 0) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Text(s.msFields),
              );
            }
            if (index == 1) {
              return CheckboxListTile(
                value: chosen.length == source.length,
                title: Text(s.msAll),
                onChanged: (all) => setState(() {
                  chosen.clear();
                  if (all == true) {
                    chosen.addAll(Iterable.generate(source.length));
                  }
                }),
              );
            }
            final i = index - 2;
            return CheckboxListTile(
              value: chosen.contains(i),
              title: Text(source.name(i)),
              subtitle: Text(s.msCount(source.tasks(i))),
              onChanged: (v) => setState(() {
                if (v == true) {
                  chosen.add(i);
                } else {
                  chosen.remove(i);
                }
              }),
            );
          },
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: chosen.isEmpty
                ? null
                : () => Navigator.pop(context, chosen),
            child: Text(s.msReview),
          ),
        ),
      ),
    );
  }
}
