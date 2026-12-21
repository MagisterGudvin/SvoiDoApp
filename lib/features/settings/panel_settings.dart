import 'package:svoido/app/glass.dart';
import 'package:svoido/app/common.dart';

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/features/tasks/composer.dart';
import 'package:svoido/features/tasks/schedule_picker.dart';
import 'package:svoido/l10n/strings.dart';

String _name(String kind, Strings s) => switch (kind) {
  'week' => s.weekPanel,
  'focus' => s.focusPanel,
  _ => s.list,
};

Future<void> openPanelSettings(BuildContext context) async {
  final s = context.words;
  final all =
      await reminderChannel.invokeMapMethod<String, String>('panels') ?? {};
  if (!context.mounted) return;
  if (all.isEmpty) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(s.panelHelp)));
    return;
  }
  final key = all.length == 1
      ? all.keys.first
      : await choose(context, s.plannerPanels, [
          for (final e in all.entries)
            (
              value: e.key,
              label: '${_name(jsonDecode(e.value)["kind"], s)} · #${e.key}',
            ),
        ]);
  if (key != null && context.mounted) {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => PanelSettings(key)));
  }
}

class PanelSettings extends ConsumerStatefulWidget {
  const PanelSettings(this.id, {super.key});
  final String id;
  @override
  ConsumerState<PanelSettings> createState() => _PanelState();
}

class _PanelState extends ConsumerState<PanelSettings> {
  Map<String, dynamic>? config;
  bool saving = false;
  bool missing = false, failed = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    if (failed) setState(() => failed = false);
    try {
      final all = await reminderChannel.invokeMapMethod<String, String>(
        'panels',
      );
      if (all == null) throw const FormatException();
      final raw = all[widget.id];
      if (raw != null && mounted) {
        setState(() => config = jsonDecode(raw));
        return;
      }
    } on Exception {
      if (mounted) setState(() => failed = true);
      return;
    }
    if (mounted) setState(() => missing = true);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.words;
    final cfg = config;
    if (cfg == null) {
      return GlassScaffold(
        appBar: SvoiDoDesign.pageBar(context, s.plannerPanels),
        body: Center(
          child: failed
              ? FilledButton(onPressed: load, child: Text(s.retry))
              : missing
              ? Text(s.panelHelp)
              : const CircularProgressIndicator(),
        ),
      );
    }
    final kind = cfg['kind'] as String;
    final list = cfg['list'] ?? '';
    Widget toggle(String key, String label, [bool initial = false]) =>
        SwitchListTile(
          title: Text(label),
          value: cfg[key] ?? initial,
          onChanged: (v) => setState(() => cfg[key] = v),
        );
    Widget slider(String key, String label, int initial, int min, int max) {
      final value = cfg[key] ?? initial;
      return ListTile(
        title: Text('$label · $value'),
        subtitle: Slider(
          value: value.toDouble(),
          min: min.toDouble(),
          max: max.toDouble(),
          divisions: max - min,
          onChanged: (v) => setState(() => cfg[key] = v.round()),
        ),
      );
    }

    return GlassScaffold(
      appBar: SvoiDoDesign.pageBar(
        context,
        '${_name(kind, s)} · #${widget.id}',
      ),
      body: AbsorbPointer(
        absorbing: saving,
        child: GlassList(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            if (kind == 'list') ...[
              LoadView(
                value: ref.watch(listsProvider),
                onRetry: () => ref.invalidate(listsProvider),
                data: (lists) => ListTile(
                  title: Text(s.chooseList),
                  subtitle: Text(
                    list == ''
                        ? s.inbox
                        : lists.where((l) => l.id == list).firstOrNull?.name ??
                              s.listDeleted,
                  ),
                  onTap: () async {
                    final value = await pickList(context, lists);
                    if (value != null && mounted) {
                      setState(() => cfg['list'] = value);
                    }
                  },
                ),
              ),
              toggle('done', s.panelDone),
              toggle('compact', s.panelCompact),
              slider('rows', s.panelRows, 5, 1, 7),
            ],
            toggle('hidden', switch (kind) {
              'week' => s.panelHideTimes,
              'focus' => s.panelHideFocus,
              _ => s.panelPrivate,
            }),
            toggle('header', s.panelHeader, true),
            ListTile(
              title: Text(s.theme),
              subtitle: Text(
                {'light': s.light, 'dark': s.dark}[cfg['theme']] ?? s.system,
              ),
              onTap: () async {
                final theme = await choose(context, s.theme, [
                  (value: 'system', label: s.system),
                  (value: 'light', label: s.light),
                  (value: 'dark', label: s.dark),
                ]);
                if (theme != null && mounted) {
                  setState(() => cfg['theme'] = theme);
                }
              },
            ),
            toggle('green', s.panelGreen),
            slider('font', s.panelText, 14, 12, 20),
            slider('opacity', s.panelOpacity, 100, 55, 100),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton(
            onPressed: saving
                ? null
                : () async {
                    setState(() => saving = true);
                    final ok = await saveAction(
                      context,
                      () => reminderChannel.invokeMethod<void>('setPanel', {
                        'id': widget.id,
                        'config': jsonEncode(cfg),
                      }),
                    );
                    if (!context.mounted) return;
                    if (ok) {
                      Navigator.pop(context);
                    } else {
                      setState(() => saving = false);
                    }
                  },
            child: Text(s.save),
          ),
        ),
      ),
    );
  }
}
