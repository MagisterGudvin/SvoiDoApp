import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/design.dart';

const backupChannel = MethodChannel('app.svoido.android/backups');

class AutoCopies extends StatefulWidget {
  const AutoCopies({super.key});
  @override
  State<AutoCopies> createState() => _CopiesState();
}

class _CopiesState extends State<AutoCopies> {
  Map<String, dynamic>? status;
  bool busy = false, failed = false;
  int keep = 7;
  @override
  void initState() {
    super.initState();
    load('status');
  }

  Future<void> load(String action) async {
    if (busy) return;
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      final data = await backupChannel.invokeMapMethod<String, dynamic>(
        action,
        action == 'choose' ? keep : null,
      );
      if (mounted) {
        setState(() {
          status = data;
          keep = data?['keep'] ?? 7;
        });
      }
    } on Exception {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.words;
    final active = status?['enabled'] == true;
    final last = DateTime.fromMillisecondsSinceEpoch(status?['last'] ?? 0);
    return Scaffold(
      appBar: SvoiDoDesign.pageBar(
        context,
        s.autoCopies,
        actions: [
          IconButton(
            tooltip: s.retry,
            onPressed: busy ? null : () => load('status'),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (busy) const LinearProgressIndicator(),
            if (failed || status?['failed'] == true)
              Text(
                s.autoFailed,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (active)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(status!['folder']),
                subtitle: Text(
                  last.millisecondsSinceEpoch == 0
                      ? s.autoPending
                      : '${s.backupDate} · ${MaterialLocalizations.of(context).formatMediumDate(last)} · ${TimeOfDay.fromDateTime(last).format(context)}',
                ),
              )
            else if (status != null)
              Text(s.autoOff),
            const SizedBox(height: 12),
            Text(s.autoExplain),
            const SizedBox(height: 18),
            Text(s.autoKeep, style: Theme.of(context).textTheme.titleMedium),
            Wrap(
              spacing: 8,
              children: [
                for (final n in [3, 7, 14, 30])
                  ChoiceChip(
                    label: Text('$n'),
                    selected: keep == n,
                    onSelected: busy ? null : (_) => setState(() => keep = n),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: busy ? null : () => load('choose'),
              child: Text(s.autoSelect),
            ),
            if (active)
              TextButton(
                onPressed: busy ? null : () => load('disable'),
                child: Text(s.autoDisable),
              ),
          ],
        ),
      ),
    );
  }
}
