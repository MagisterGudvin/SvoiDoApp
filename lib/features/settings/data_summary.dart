import 'dart:io';

import 'package:svoido/app/glass.dart';
import 'package:svoido/features/profile/yandex_identity.dart'
    show accountChannel;

import 'package:flutter/services.dart'
    show PlatformException, MissingPluginException;
import 'package:svoido/features/files/files.dart' show fileChannel;

import 'package:drift/drift.dart' show Variable;
import 'package:svoido/features/tasks/task.dart' show calendarDay;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/core/storage/database.dart';
import 'package:svoido/features/settings/photo_store.dart';

Future<Map<String, int>> dataSummary(WorkspaceDatabase db) async {
  final row = await db.customSelect('''
    WITH visible AS (
      SELECT t.id, t.completed, t.note!='' AS has_note FROM tasks t
      LEFT JOIN task_lists l ON l.id=t.list_id
      WHERE NOT t.paused_copy AND NOT t.deleted AND COALESCE(l.deleted,0)=0
    )
    SELECT
      (SELECT count(*) FROM task_lists WHERE NOT deleted) AS lists,
      (SELECT count(*) FROM visible WHERE NOT completed) AS active,
      (SELECT count(*) FROM visible WHERE completed) AS done,
      (SELECT count(*) FROM visible WHERE has_note) AS notes,
      (SELECT count(*) FROM tasks WHERE deleted) AS trash,
      (SELECT count(*) FROM task_steps s JOIN visible v ON v.id=s.task_id WHERE NOT s.deleted) AS steps,
      (SELECT COALESCE(sum(length(payload)),0) FROM attachments) AS files,
      (SELECT page_count FROM pragma_page_count)*(SELECT page_size FROM pragma_page_size) AS bytes,
      EXISTS(SELECT 1 FROM disk_link) AS linked,
      next_seq-1-COALESCE((SELECT uploaded FROM disk_link),0) AS pending
    FROM local_identity
  ''').getSingle();
  return row.data.cast<String, int>();
}

Future<List<({String? name, int active, int late})>> openByList(
  WorkspaceDatabase db,
  String today,
) async {
  final rows = await db
      .customSelect(
        '''
    SELECT l.name, count(*) AS active,
           count(CASE WHEN t.due_day < ? THEN 1 END) AS late
    FROM tasks t LEFT JOIN task_lists l ON l.id=t.list_id
    WHERE NOT t.paused_copy AND NOT t.deleted AND NOT t.completed
      AND COALESCE(l.deleted,0)=0
    GROUP BY t.list_id ORDER BY active DESC,l.name,t.list_id
  ''',
        variables: [Variable.withString(today)],
      )
      .get();
  return [
    for (final row in rows)
      (
        name: row.readNullable<String>('name'),
        active: row.read<int>('active'),
        late: row.read<int>('late'),
      ),
  ];
}

Future<({int today, int week, int month, Map<DateTime, int> trend})>
completionHistory(WorkspaceDatabase db, DateTime now) async {
  DateTime ago(int n) => DateTime(now.year, now.month, now.day - n);
  final monday = calendarDay(ago(now.weekday - 1));
  final month = calendarDay(DateTime(now.year, now.month));
  final start = calendarDay(ago(6));
  final today = calendarDay(now);
  final rows = await db
      .customSelect(
        '''
    SELECT c.day,count(*) AS n FROM local_completions c
    JOIN tasks t ON t.id=c.task_id LEFT JOIN task_lists l ON l.id=t.list_id
    WHERE c.day BETWEEN ? AND ? AND t.completed AND NOT t.deleted
      AND NOT t.paused_copy AND COALESCE(l.deleted,0)=0
    GROUP BY c.day
  ''',
        variables: [
          Variable.withString(month.compareTo(start) < 0 ? month : start),
          Variable.withString(today),
        ],
      )
      .get();
  final counts = {
    for (final row in rows) row.read<String>('day'): row.read<int>('n'),
  };
  int since(String day) => counts.entries
      .where((e) => e.key.compareTo(day) >= 0)
      .fold(0, (a, e) => a + e.value);
  return (
    today: counts[today] ?? 0,
    week: since(monday),
    month: since(month),
    trend: {
      for (var i = 6; i >= 0; i--) ago(i): counts[calendarDay(ago(i))] ?? 0,
    },
  );
}

final _stats = FutureProvider.autoDispose((ref) async {
  final db = ref.watch(databaseProvider);
  final now = DateTime.now();
  return db.transaction(
    () async => (
      rows: await openByList(db, calendarDay(now)),
      history: await completionHistory(db, now),
    ),
  );
});

class _StatsPage extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.words;
    return GlassScaffold(
      appBar: SvoiDoDesign.pageBar(context, s.taskStats),
      body: SafeArea(
        top: false,
        bottom: false,
        child: ref
            .watch(_stats)
            .when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => Center(
                child: TextButton(
                  onPressed: () => ref.invalidate(_stats),
                  child: Text(s.retry),
                ),
              ),
              data: (data) {
                final rows = data.rows;
                final history = data.history;
                final peak = history.trend.values.fold(
                  0,
                  (a, n) => a > n ? a : n,
                );
                final total = rows.fold(0, (sum, row) => sum + row.active);
                final late = rows.fold(0, (sum, row) => sum + row.late);
                return ListView.builder(
                  itemCount: rows.length + 4,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return ListTile(
                        title: Text(s.dataTasks),
                        trailing: Text('$total'),
                      );
                    }
                    if (index == 1) {
                      return ListTile(
                        title: Text(s.lateCount),
                        trailing: Text('$late'),
                      );
                    }
                    if (index == 2) {
                      return ExpansionTile(
                        title: Text(s.completedHere),
                        subtitle: Text(s.historyScope),
                        children: [
                          for (final item in {
                            s.today: history.today,
                            s.thisWeekStats: history.week,
                            s.thisMonthStats: history.month,
                          }.entries)
                            ListTile(
                              dense: true,
                              title: Text(item.key),
                              trailing: Text('${item.value}'),
                            ),
                          ListTile(title: Text(s.weekTrend)),
                          for (final day in history.trend.entries)
                            ListTile(
                              dense: true,
                              title: Text(
                                MaterialLocalizations.of(context)
                                    .formatMediumDate(day.key),
                              ),
                              trailing: Text('${day.value}'),
                              subtitle: LinearProgressIndicator(
                                value: peak == 0 ? 0 : day.value / peak,
                              ),
                            ),
                        ],
                      );
                    }
                    if (index == 3) {
                      return total == 0
                          ? const SizedBox.shrink()
                          : ListTile(
                              title: Text(
                                s.openByList,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            );
                    }
                    final row = rows[index - 4];
                    return ListTile(
                      title: Text(row.name ?? s.inbox),
                      trailing: Text('${row.active}'),
                      subtitle: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: LinearProgressIndicator(
                          value: row.active / total,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
      ),
    );
  }
}

Future<int?> _size(Future<Directory> Function() locate) async {
  try {
    final dir = await locate();
    if (!await dir.exists()) return 0;
    var total = 0;
    await for (final entry in dir.list(recursive: true, followLinks: false)) {
      if (entry is File) total += await entry.length();
    }
    return total;
  } on Exception {
    return null;
  }
}

final storageSizesProvider = Provider((ref) {
  final photos = ref.watch(photosProvider);
  return () => (
    _size(() async => Directory('${(await photos.root()).path}/wallpapers')),
    _size(getTemporaryDirectory),
  ).wait;
});

final _data = FutureProvider.autoDispose((ref) async {
  final db = ref.watch(databaseProvider);
  final sizes = ref.watch(storageSizesProvider)();
  final counts = await dataSummary(db);
  int? synced;
  if (counts['linked'] == 1) {
    try {
      synced = await accountChannel.invokeMethod<int>('successAt');
    } on Exception {
      synced = null;
    }
  }
  int? saved;
  try {
    saved = await fileChannel.invokeMethod<int>('backupDate');
  } on MissingPluginException {
    saved = null;
  } on PlatformException {
    saved = null;
  }
  final (photoBytes, cacheBytes) = await sizes;
  return (
    counts: counts,
    synced: synced == null || synced <= 0
        ? null
        : DateTime.fromMillisecondsSinceEpoch(synced),
    backup: saved == null || saved <= 0
        ? null
        : DateTime.fromMillisecondsSinceEpoch(saved),
    photos: photoBytes,
    cache: cacheBytes,
  );
});

class DataSummary extends ConsumerWidget {
  const DataSummary({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.words;
    final info = ref.watch(_data);
    String size(int? n) =>
        n == null ? '—' : '${(n / 1048576).toStringAsFixed(2)} MiB';
    return GlassScaffold(
      appBar: SvoiDoDesign.pageBar(context, s.myDataTitle),
      body: SafeArea(
        top: false,
        bottom: false,
        child: ListView(
          children: [
            info.when(
              skipLoadingOnRefresh: false,
              loading: () => Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: CircularProgressIndicator(
                    semanticsLabel: s.myDataTitle,
                  ),
                ),
              ),
              error: (_, _) => TextButton(
                onPressed: () => ref.invalidate(_data),
                child: Text(s.retry),
              ),
              data: (value) {
                final c = value.counts;
                return Column(
                  children: [
                    ListTile(
                      title: Text(s.taskStats),
                      leading: const Icon(Icons.bar_chart),
                      onTap: () => Navigator.of(
                        context,
                      ).push(MaterialPageRoute(builder: (_) => _StatsPage())),
                    ),
                    for (final item in {
                      s.dataLists: c['lists'],
                      s.dataTasks: c['active'],
                      s.dataDone: c['done'],
                      s.dataSteps: c['steps'],
                      s.dataNotes: c['notes'],
                      s.dataDeleted: c['trash'],
                      s.dataDb: size(c['bytes']),
                      s.dataFiles: size(c['files']),
                      s.dataPhotos: size(value.photos),
                      s.dataCache: size(value.cache),
                    }.entries)
                      ListTile(
                        dense: true,
                        title: Text(item.key),
                        trailing: Text('${item.value}'),
                      ),
                    if (value.synced case final stamp?)
                      ListTile(
                        title: Text(s.syncDate),
                        subtitle: Text(
                          '${MaterialLocalizations.of(context).formatMediumDate(stamp)} · ${TimeOfDay.fromDateTime(stamp).format(context)}',
                        ),
                      ),
                    if (value.backup case final date?)
                      ListTile(
                        title: Text(s.backupDate),
                        subtitle: Text(
                          MaterialLocalizations.of(context)
                              .formatMediumDate(date),
                        ),
                      ),
                    ListTile(
                      title: Text(s.clearOldViews),
                      onTap: () async {
                        var ok = false;
                        try {
                          ok =
                              await fileChannel.invokeMethod<bool>(
                                'clearOldViews',
                              ) ==
                              true;
                        } on Exception {
                          ok = false;
                        }
                        if (!context.mounted) return;
                        ref.invalidate(_data);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(ok ? s.viewsCleared : s.viewsFailed),
                          ),
                        );
                      },
                    ),
                    ListTile(
                      title: Text(s.cloudTitle),
                      subtitle: Text(
                        "${c['linked'] == 1 ? s.diskPaired : s.diskLocal}\n${s.syncPending(c['pending']!)}",
                      ),
                      onTap: () async {
                        await context.push('/cloud');
                        if (context.mounted) ref.invalidate(_data);
                      },
                    ),
                  ],
                );
              },
            ),
            ListTile(
              title: Text(s.dataTransfer),
              subtitle: Text(s.fileBackup),
              onTap: () async {
                await context.push('/transfer');
                if (context.mounted) ref.invalidate(_data);
              },
            ),
            ListTile(
              title: Text(s.privacyPolicy),
              onTap: () => context.push('/privacy'),
            ),
          ],
        ),
      ),
    );
  }
}
