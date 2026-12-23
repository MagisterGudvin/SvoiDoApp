import 'package:svoido/app/glass.dart';
import 'package:svoido/features/tasks/smart_input.dart';
import 'package:svoido/features/tasks/composer.dart';
import 'package:svoido/features/settings/data_summary.dart';
import 'package:svoido/features/tasks/input_settings.dart';
import 'package:svoido/features/updates/updates.dart';
import 'package:svoido/features/profile/yandex_identity.dart';
import 'package:svoido/features/synchronization/recovery.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/common.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/features/profile/profile.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.words;
    final identity = ref.watch(identityProvider).value;
    final repo = ref.read(profilesProvider);
    final profile = ref.watch(profileProvider).asData?.value;
    if (profile == null) return const SizedBox.shrink();
    ref.watch(suggestedTimes);
    final themes = {
      DisplayTheme.system: s.system,
      DisplayTheme.light: s.light,
      DisplayTheme.dark: s.dark,
      DisplayTheme.amoled: s.amoled,
    };
    final languages = {
      AppLanguage.system: s.system,
      AppLanguage.ru: s.russian,
      AppLanguage.en: s.english,
    };
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 20;
    Widget section(List<Widget> children) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Material(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: SvoiDoDesign.controlRadius,
        clipBehavior: Clip.antiAlias,
        child: ListTileTheme.merge(
          contentPadding: largeText
              ? const EdgeInsets.symmetric(horizontal: 12)
              : null,
          horizontalTitleGap: largeText ? 8 : null,
          child: Column(children: children),
        ),
      ),
    );
    return GlassScaffold(
      workspace: true,
      backgroundColor: Colors.transparent,
      appBar: SvoiDoDesign.pageBar(
        context,
        s.profile,
        backgroundColor: Colors.transparent,
      ),
      body: GlassList(
        padding: const EdgeInsets.all(16),
        children: [
          section([
            if (identity != null)
              ListTile(
                leading: const ProfileAvatar(),
                title: Text(
                  identity['name'] ?? s.cloudProfile,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                subtitle: Text(s.cloudTitle),
                onTap: () => context.push('/cloud'),
              ),
            ListTile(
              leading: identity == null
                  ? const ProfileAvatar()
                  : const Icon(Icons.person_outline),
              title: Text(
                profile.name.isEmpty ? s.localProfile : profile.name,
                style: identity == null
                    ? Theme.of(context).textTheme.titleLarge
                    : null,
              ),
              subtitle: Text(identity == null ? s.displayName : s.localName),
              trailing: const Icon(Icons.edit_outlined, size: 20),
              onTap: () async {
                final name = await showDialog<String>(
                  context: context,
                  builder: (context) => _NameDialog(profile.name),
                );
                if (name != null && context.mounted) {
                  await saveAction(context, () => repo.rename(name));
                }
              },
            ),
            if (identity == null)
              ListTile(
                leading: const YandexMark(),
                title: Text(s.cloudTitle),
                subtitle: Text(
                  s.diskSettings,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => context.push('/cloud'),
              ),
            ListTile(
              leading: const Icon(Icons.restore),
              title: Text(s.recoveryTitle),
              subtitle: Text(s.recoveryHint),
              onTap: () => showDialog<void>(
                context: context,
                builder: (_) => const _RecoveryDialog(),
              ),
            ),
          ]),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Semantics(
              header: true,
              child: Text(
                s.settings,
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          section([
            ListTile(
              leading: const Icon(Icons.palette_outlined),
              title: Text(s.appearance),
              subtitle: Text('${themes[profile.theme]!} · ${s.appearanceHint}'),
              onTap: () => context.push('/appearance'),
            ),
            ListTile(
              leading: const Icon(Icons.language),
              title: Text(s.language),
              subtitle: Text(
                '${languages[profile.language]!} · ${s.languageHint}',
              ),
              onTap: () async {
                final v = await choose(context, s.language, [
                  for (final e in languages.entries)
                    (value: e.key, label: e.value),
                ]);
                if (v != null && context.mounted) {
                  await saveAction(context, () => repo.setLanguage(v));
                }
              },
            ),
          ]),
          section([
            ListTile(
              leading: const Icon(Icons.import_export_rounded),
              title: Text(s.dataTransfer),
              subtitle: Text(s.transferHint),
              onTap: () => context.push('/transfer'),
            ),
            for (final item in {
              'smart': (s.smartInput, s.smartHint),
              'keepList': (s.keepList, s.keepListHint),
              'review': (s.reviewDay, s.reviewHintSettings),
            }.entries)
              SwitchListTile(
                title: Text(item.value.$1),
                subtitle: Text(item.value.$2),
                value:
                    ref.watch(inputOption(item.key)).asData?.value ??
                    (item.key != 'review'),
                onChanged: (value) async {
                  final saved = await saveAction(context, () async {
                    await inputChannel.invokeMethod<void>(item.key, value);
                  });
                  if (saved && context.mounted) {
                    ref.invalidate(inputOption(item.key));
                  }
                },
              ),
            ListTile(
              leading: const Icon(Icons.schedule),
              title: Text(s.partTimes),
              subtitle: Text(s.partTimesHint),
              onTap: () async {
                final times =
                    ref.read(suggestedTimes).asData?.value ?? defaultTimes;
                final labels = [
                  s.partMorning,
                  s.partAfternoon,
                  s.partEvening,
                  s.partNight,
                ];
                TimeOfDay at(int i) =>
                    TimeOfDay(hour: times[i] ~/ 60, minute: times[i] % 60);
                final index = await choose(context, s.partTimes, [
                  for (var i = 0; i < 4; i++)
                    (
                      value: i,
                      label: '${labels[i]} · ${at(i).format(context)}',
                    ),
                ]);
                if (index == null || !context.mounted) return;
                final time = await showTimePicker(
                  context: context,
                  initialTime: at(index),
                );
                if (time == null || !context.mounted) return;
                final changed = times.toList()
                  ..[index] = time.hour * 60 + time.minute;
                final saved = await saveAction(context, () async {
                  await inputChannel.invokeMethod<void>('setTimes', changed);
                });
                if (saved && context.mounted) ref.invalidate(suggestedTimes);
              },
            ),
            ListTile(
              leading: const Icon(Icons.storage_outlined),
              title: Text(s.myDataTitle),
              subtitle: Text(s.dataHint),
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const DataSummary())),
            ),
            ListTile(
              leading: const Icon(Icons.widgets_outlined),
              title: Text(s.quickWidget),
              subtitle: Text(s.widgetListHint),
              onTap: () => saveAction(context, () async {
                final widgets =
                    await inputChannel.invokeMapMethod<String, String>(
                      'widgets',
                    ) ??
                    {};
                if (!context.mounted) return;
                if (widgets.isEmpty) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(s.quickWidgetHelp)));
                  return;
                }
                final lists = await ref.read(tasksProvider).readLists();
                if (!context.mounted) return;
                final id = widgets.length == 1
                    ? widgets.keys.single
                    : await choose(context, s.quickWidget, [
                        for (final item in widgets.entries)
                          (
                            value: item.key,
                            label:
                                '#${item.key} · ${lists.where((l) => l.id == item.value).firstOrNull?.name ?? s.inbox}',
                          ),
                      ]);
                if (id == null || !context.mounted) return;
                final list = await pickList(context, lists);
                if (list != null) {
                  await inputChannel.invokeMethod<void>('setWidget', {
                    'id': id,
                    'list': list,
                  });
                }
              }),
            ),
            const UpdateTile(),
            ListTile(
              leading: const Icon(Icons.lock_outline),
              title: Text(s.privacyPolicy),
              subtitle: Text(s.privacyHint),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push("/privacy"),
            ),
          ]),
        ],
      ),
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog(this.initial);
  final String initial;
  @override
  State<_NameDialog> createState() => _NameState();
}

class _NameState extends State<_NameDialog> {
  late final text = TextEditingController(text: widget.initial);
  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SvoiDoDesign.dialog(
    hasInput: true,
    title: Text(context.words.displayName),
    content: TextField(
      controller: text,
      maxLength: 100,
      autofocus: true,
      textInputAction: TextInputAction.done,
      onSubmitted: (v) => Navigator.pop(context, v),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.words.cancel),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, text.text),
        child: Text(context.words.saveName),
      ),
    ],
  );
}

class _RecoveryDialog extends ConsumerStatefulWidget {
  const _RecoveryDialog();
  @override
  ConsumerState<_RecoveryDialog> createState() => _RecoveryState();
}

class _RecoveryState extends ConsumerState<_RecoveryDialog> {
  late final plan = ref.read(recoveryProvider).preview();
  bool busy = false, failed = false, done = false;
  @override
  Widget build(BuildContext context) {
    final s = context.words;
    return FutureBuilder<RestorePlan?>(
      future: plan,
      builder: (context, snapshot) {
        final data = snapshot.data;
        final loading = snapshot.connectionState != ConnectionState.done;
        final ready =
            !done && !failed && data != null && !data.empty && !data.restored;
        return PopScope(
          canPop: !busy,
          child: SvoiDoDesign.dialog(
            title: Text(s.recoveryTitle),
            content: loading || busy
                ? const LinearProgressIndicator()
                : Text(
                    failed || snapshot.hasError
                        ? s.recoveryError
                        : done || data?.restored == true
                        ? s.recoveryDone
                        : data == null || data.empty
                        ? s.recoveryEmpty
                        : '${s.recoveryCount(data.steps.length, data.tasks.length)}\n\n${s.recoveryHelp}',
                  ),
            actions: [
              TextButton(
                onPressed: busy ? null : () => Navigator.pop(context),
                child: Text(ready ? s.cancel : s.close),
              ),
              if (ready)
                FilledButton(
                  onPressed: busy
                      ? null
                      : () async {
                          setState(() => busy = true);
                          try {
                            await ref
                                .read(recoveryProvider)
                                .restore(data, s.recoverGroup, s.inbox);
                            done = true;
                          } on Object {
                            failed = true;
                          } finally {
                            if (mounted) setState(() => busy = false);
                          }
                        },
                  child: Text(s.recoverCopies),
                ),
            ],
          ),
        );
      },
    );
  }
}

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.words;
    final text = Theme.of(context).textTheme;
    final sections = [
      (s.privacyHeading0, s.privacyBody0),
      (s.privacyHeading1, s.privacyBody1),
      (s.privacyHeading2, s.privacyBody2),
      (s.privacyHeading3, s.privacyBody3),
      (s.privacyHeading4, s.privacyBody4),
      (s.privacyHeading5, s.privacyBody5),
    ];
    return GlassScaffold(
      appBar: AppBar(title: Text(s.about)),
      body: GlassBody(
        builder: (insets) => SingleChildScrollView(
          padding: insets + const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: SelectionArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(s.privacyPolicy, style: text.headlineSmall),
                    ),
                    const SizedBox(height: 8),
                    Text(s.privacyDate, style: text.bodyMedium),
                    for (final (heading, body) in sections) ...[
                      const SizedBox(height: 24),
                      Semantics(
                        header: true,
                        child: Text(heading, style: text.titleLarge),
                      ),
                      const SizedBox(height: 8),
                      Text(body, style: text.bodyLarge?.copyWith(height: 1.5)),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
