import 'dart:io';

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
      SELECT t.id, t.completed, t.note FROM tasks t
      LEFT JOIN task_lists l ON l.id=t.list_id
      WHERE NOT t.deleted AND COALESCE(l.deleted,0)=0
    )
    SELECT
      (SELECT count(*) FROM task_lists WHERE NOT deleted) AS lists,
      (SELECT count(*) FROM visible WHERE NOT completed) AS active,
      (SELECT count(*) FROM visible WHERE completed) AS done,
      (SELECT count(*) FROM visible WHERE note!='') AS notes,
      (SELECT count(*) FROM tasks WHERE deleted) AS trash,
      (SELECT count(*) FROM task_steps s JOIN visible v ON v.id=s.task_id WHERE NOT s.deleted) AS steps,
      (SELECT COALESCE(sum(length(payload)),0) FROM attachments) AS files,
      (SELECT page_count FROM pragma_page_count)*(SELECT page_size FROM pragma_page_size) AS bytes,
      next_seq-1-COALESCE((SELECT uploaded FROM disk_link),0) AS pending
    FROM local_identity
  ''').getSingle();
  return row.data.cast<String, int>();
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

final _data = FutureProvider.autoDispose((ref) async {
  final db = ref.watch(databaseProvider);
  final photos = ref.watch(photosProvider);
  final counts = await dataSummary(db);
  return (
    counts: counts,
    photos: await _size(
      () async => Directory('${(await photos.root()).path}/wallpapers'),
    ),
    cache: await _size(getTemporaryDirectory),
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
    return Scaffold(
      appBar: SvoiDoDesign.pageBar(context, s.myDataTitle),
      body: SafeArea(
        child: ListView(
          children: [
            info.when(
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => TextButton(
                onPressed: () => ref.invalidate(_data),
                child: Text(s.retry),
              ),
              data: (value) {
                final c = value.counts;
                return Column(
                  children: [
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
                    ListTile(
                      title: Text(s.cloudTitle),
                      subtitle: Text(s.syncPending(c['pending']!)),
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
