import 'package:svoido/features/updates/updates.dart';
import 'package:svoido/features/profile/yandex_identity.dart';
import 'package:svoido/features/files/file_ui.dart';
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
    final identity = ref.watch(identityProvider).asData?.value;
    final repo = ref.read(profilesProvider);
    final profile = ref.watch(profileProvider).asData?.value;
    if (profile == null) return const SizedBox.shrink();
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
    return Scaffold(
      appBar: AppBar(title: Text(s.settings, style: SvoiDoDesign.sectionTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            section([
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(identity == null ? s.displayName : s.localName),
                subtitle: Text(
                  profile.name.isEmpty ? s.localProfile : profile.name,
                ),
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
              ListTile(
                leading: AccountPhoto(
                  identity?["account"],
                  identity?["avatar"],
                  fallback: const YandexMark(),
                ),
                title: Text(s.cloudTitle),
                subtitle: Text(
                  identity?["name"] ?? s.diskSettings,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => context.push('/cloud'),
              ),
              ListTile(
                leading: const Icon(Icons.restore),
                title: Text(s.recoveryTitle),
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (_) => const _RecoveryDialog(),
                ),
              ),
            ]),
            section([
              ListTile(
                leading: const Icon(Icons.palette_outlined),
                title: Text(s.appearance),
                subtitle: Text(themes[profile.theme]!),
                onTap: () => context.push('/appearance'),
              ),
              ListTile(
                leading: const Icon(Icons.language),
                title: Text(s.language),
                subtitle: Text(languages[profile.language]!),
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
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const TransferScreen(),
                  ),
                ),
              ),
              const UpdateTile(),
              ListTile(
                leading: const Icon(Icons.lock_outline),
                title: Text(s.about),
                subtitle: Text(s.privacyText),
              ),
            ]),
          ],
        ),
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
