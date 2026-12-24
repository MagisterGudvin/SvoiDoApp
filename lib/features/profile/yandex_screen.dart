import 'package:svoido/app/glass.dart';
import 'package:svoido/features/home/navigation.dart';
import 'package:svoido/features/synchronization/disk_sync.dart';

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/app/providers.dart';

import 'package:svoido/features/profile/yandex_identity.dart';

export 'yandex_identity.dart' show accountChannel;

class CloudInfoScreen extends ConsumerStatefulWidget {
  const CloudInfoScreen({this.signIn = false, this.onSelect, super.key});
  final DockSelection? onSelect;
  final bool signIn;
  @override
  ConsumerState<CloudInfoScreen> createState() => _CloudState();
}

class _CloudState extends ConsumerState<CloudInfoScreen> {
  String? state, error, name, account, avatar;
  int? pendingCount, diskStatus;
  DiskOperation? failedOperation;

  void recordFailure(PlatformException failure) {
    error = failure.code;
    if (failure.details case int status when status >= 300 && status <= 599) {
      diskStatus = status;
    }
  }

  bool automatic = false, wifi = true, linked = false;
  String latest = '';

  Future<void> configure(bool enabled, bool wifiOnly) async {
    if (busy || account == null || (enabled && !linked)) return;
    await request('schedule', {
      'account': account,
      'automatic': enabled,
      'wifi': wifiOnly,
    });
  }

  ({int sent, int received})? report;

  Future<void> refreshQueue() async {
    final id = account;
    pendingCount = null;
    linked = false;
    if (id == null ||
        !mounted ||
        ref.read(profileProvider).asData?.value == null) {
      return;
    }
    try {
      final preview = await ref.read(diskSyncProvider).preview(id);
      pendingCount = preview.pending;
      linked = !preview.first;
    } on WrongAccount {
      error = 'wrongAccount';
    } on Exception {
      error = 'storage';
    }
  }

  Future<void> synchronize() async {
    final id = account;
    if (id == null || busy) return;
    setState(() {
      busy = true;
      verified = false;
      error = null;
      diskStatus = null;
      failedOperation = null;
      report = null;
    });
    final disk = AndroidDisk(id);
    try {
      final service = ref.read(diskSyncProvider);
      final info = await service.preview(id);
      if (!mounted) return;
      if (info.first) {
        final s = context.words;
        setState(() => busy = false);
        final yes = await showDialog<bool>(
          context: context,
          builder: (c) => SvoiDoDesign.dialog(
            title: Text(s.syncTitle),
            content: Text(
              '${name ?? ""}\n\n${s.syncConfirm(info.lists, info.tasks)}',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(s.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: Text(s.mergeAction, textAlign: TextAlign.center),
              ),
            ],
          ),
        );
        if (yes != true || !mounted) return;
        setState(() => busy = true);
      }
      await accountChannel.invokeMethod<bool>('acquire');
      try {
        report = await service.sync(id, disk, consent: info.first);
      } finally {
        await accountChannel.invokeMethod<void>('release', report != null);
      }
    } on WrongAccount {
      error = 'wrongAccount';
    } on PlatformException catch (e) {
      failedOperation = disk.failedOperation;
      recordFailure(e);
      if (error == 'expired') {
        state = 'expired';
        if (mounted) ref.invalidate(identityProvider);
        account = null;
      }
    } on SyncBusy {
      error = 'busy';
    } on Object {
      error = 'invalid';
    } finally {
      await refreshQueue();
      if (mounted) setState(() => busy = false);
    }
  }

  bool busy = false, verified = false;

  @override
  void initState() {
    super.initState();
    initialize();
  }

  Future<void> initialize() async {
    await request('status');
    if (!mounted || !widget.signIn || error != null) return;
    if (state == 'local' || state == 'expired') {
      await request('connect');
    } else if (state == 'connected') {
      await finishOnboarding();
    }
  }

  Future<void> finishOnboarding() async {
    if (ref.read(profileProvider).asData?.value != null) return;
    final ok = await saveAction(context, ref.read(profilesProvider).start);
    if (ok && mounted) context.go('/');
  }

  Future<void> request(
    String command, [
    Map<String, Object?>? arguments,
  ]) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
      diskStatus = null;
      failedOperation = null;
      verified = false;
      report = null;
    });
    try {
      final pending = accountChannel.invokeMapMethod<String, String>(
        command,
        arguments,
      );
      final response = await pending.timeout(switch (command) {
        'status' => const Duration(seconds: 5),
        'connect' => const Duration(minutes: 4),
        _ => const Duration(seconds: 60),
      });
      if (!mounted) return;
      state = response?['state'] ?? 'disabled';
      name = response?['name'];
      avatar = response?['avatar'];
      if (command == 'connect' ||
          command == 'refreshProfile' ||
          command == 'disconnect' ||
          state == 'expired') {
        ref.invalidate(identityProvider);
        if (command == 'refreshProfile') ref.invalidate(accountPhotoProvider);
      }
      if (command == 'connect' && state == 'connected') {
        await finishOnboarding();
      }
      verified = response?['disk'] == 'ok';
      account = response?['account'];
      automatic = response?['automatic'] == 'true';
      wifi = response?['wifi'] != 'false';
      latest = response?['latest'] ?? '';
      await refreshQueue();
    } on TimeoutException {
      error = 'timeout';
    } on MissingPluginException {
      state = 'disabled';
    } on PlatformException catch (e) {
      recordFailure(e);
      if (mounted && error == 'expired') {
        state = 'expired';
        account = null;
        ref.invalidate(identityProvider);
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.words;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final width = MediaQuery.sizeOf(context).width;
    final labelSize = MediaQuery.textScalerOf(context).scale(16);
    // Allow for page gutters, the leading icon or trailing switch, and padding.
    final actionStyle = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(0, SvoiDoDesign.tapSize)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
      textStyle: WidgetStatePropertyAll(
        theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
    final shortAction = width - 92 < labelSize * 10;
    final shortSwitch = width - 132 < labelSize * 10;
    final connected = state == 'connected';
    final reason = switch (error) {
      'diskMissing' => switch (failedOperation) {
        DiskOperation.readPacket ||
        DiskOperation.putPacket => s.diskFileMissing,
        _ => s.diskFolderMissing,
      },
      'diskRequest' => s.diskRequest,
      'diskLocked' => s.diskLocked,
      'diskResponse' => s.diskResponse,
      'conflict' => s.diskConflict,
      'unavailable' when diskStatus != null => s.diskUnavailable,
      'timeout' => s.authTimeout,
      'busy' => s.syncRunning,
      'wifi' => s.wifiWait,
      'wrongAccount' => s.syncWrong,
      'invalid' => s.syncInvalid,
      'rate' => s.syncRate,
      'full' => s.syncFull,
      'denied' => s.accountDenied,
      'network' => s.accountNetwork,
      'storage' => s.accountStorage,
      'expired' => s.accountExpired,
      'cancelled' => s.accountCancelled,
      _ => s.accountError,
    };
    final stage = switch (failedOperation) {
      DiskOperation.listPackets => s.diskListingFailed,
      DiskOperation.readPacket => s.diskDownloadFailed,
      DiskOperation.putPacket => s.diskUploadFailed,
      null => null,
    };
    final message = [
      ?stage,
      reason,
      if (diskStatus != null) '(HTTP $diskStatus)',
    ].join(' ');
    final screen = PopScope(
      canPop: !busy || state == null,
      child: GlassScaffold(
        workspace: true,
        backgroundColor: widget.onSelect == null ? null : Colors.transparent,
        appBar: SvoiDoDesign.pageBar(
          context,
          s.cloudTitle,
          backgroundColor: widget.onSelect == null ? null : Colors.transparent,
        ),
        body: GlassBody(
          builder: (insets) => SingleChildScrollView(
            padding: insets + const EdgeInsets.all(SvoiDoDesign.gutter),
            child: Column(
              spacing: SvoiDoDesign.actionGap,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(SvoiDoDesign.gutter),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: SvoiDoDesign.actionGap,
                      children: [
                        Row(
                          children: [
                            AccountPhoto(
                              account,
                              connected ? avatar : null,
                              fallback: const YandexMark(),
                            ),
                            const SizedBox(width: SvoiDoDesign.actionGap),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: 4,
                                children: [
                                  Text(
                                    connected && name != null
                                        ? name!
                                        : s.cloudTitle,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  if (connected)
                                    Text(
                                      s.accountConnected,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            color: colors.onSurfaceVariant,
                                          ),
                                    ),
                                ],
                              ),
                            ),
                            if (connected)
                              IconButton(
                                tooltip: s.refreshProfile,
                                onPressed: busy
                                    ? null
                                    : () => request('refreshProfile', {
                                        'account': account,
                                      }),
                                icon: const Icon(Icons.refresh),
                              ),
                          ],
                        ),
                        if (state != null)
                          Text(switch (state) {
                            'disabled' => s.cloudMessage,
                            'connected' => s.accountLocal,
                            'expired' => s.accountExpired,
                            _ => s.accountIntro,
                          }),
                        if (pendingCount != null)
                          Text(
                            s.syncPending(pendingCount!),
                            style: theme.textTheme.labelLarge,
                          ),
                        if (report case final result?)
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              s.syncResult(result.received, result.sent),
                            ),
                          ),
                        if (busy) const LinearProgressIndicator(),
                        if (error != null || verified)
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              verified && error == null ? s.diskOk : message,
                              style: TextStyle(
                                color: verified || error == 'cancelled'
                                    ? colors.onPrimaryContainer
                                    : colors.error,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (connected &&
                    account != null &&
                    ref.watch(profileProvider).asData?.value != null)
                  FilledButton.icon(
                    style: actionStyle,
                    onPressed: busy || error == 'wrongAccount'
                        ? null
                        : synchronize,
                    icon: const Icon(Icons.sync),
                    label: Text(
                      shortAction ? s.syncNowShort : s.syncNow,
                      textAlign: TextAlign.center,
                    ),
                  ),
                if (connected)
                  OutlinedButton.icon(
                    style: actionStyle,
                    onPressed: busy ? null : () => request('checkDisk'),
                    icon: const Icon(Icons.folder_outlined),
                    label: Text(s.diskCheck, textAlign: TextAlign.center),
                  )
                else if (state == 'local' || state == 'expired')
                  FilledButton.icon(
                    style: actionStyle,
                    onPressed: busy ? null : () => request('connect'),
                    icon: const YandexMark(),
                    label: Text(s.connectYandex, textAlign: TextAlign.center),
                  )
                else if (state == null && error != null)
                  OutlinedButton.icon(
                    style: actionStyle,
                    onPressed: busy ? null : () => request('status'),
                    icon: const Icon(Icons.refresh),
                    label: Text(s.accountRetry, textAlign: TextAlign.center),
                  ),
                if (connected && account != null && pendingCount != null)
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SwitchListTile.adaptive(
                          contentPadding: const EdgeInsetsDirectional.only(
                            start: 16,
                            end: 8,
                          ),
                          title: Text(s.wifiOnly),
                          subtitle: Text(s.wifiHelp),
                          value: wifi,
                          onChanged: busy
                              ? null
                              : (v) => configure(automatic, v),
                        ),
                        Divider(
                          height: 1,
                          indent: 16,
                          endIndent: 16,
                          color: colors.outlineVariant,
                        ),
                        SwitchListTile.adaptive(
                          contentPadding: const EdgeInsetsDirectional.only(
                            start: 16,
                            end: 8,
                          ),
                          title: Text(
                            shortSwitch ? s.autoSyncShort : s.automaticSync,
                            style: !linked
                                ? TextStyle(color: colors.onSurfaceVariant)
                                : null,
                          ),
                          subtitle: Text(
                            linked ? s.autoHelp : s.autoFirst,
                            style: TextStyle(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          value: automatic,
                          onChanged: busy || !linked
                              ? null
                              : (v) => configure(v, wifi),
                        ),
                        if (automatic && latest.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                            child: Text(switch (latest) {
                              'ok' => s.autoOk,
                              'wifi' => s.wifiWait,
                              'rate' => s.syncRate,
                              'full' => s.syncFull,
                              _ => s.autoFail,
                            }, style: theme.textTheme.bodySmall),
                          ),
                      ],
                    ),
                  ),
                if (connected || state == 'expired')
                  Text(
                    s.exitHelp,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                if (connected || state == 'expired' || error == 'storage')
                  OutlinedButton.icon(
                    style: actionStyle,
                    onPressed: busy ? null : () => request('disconnect'),
                    icon: const Icon(Icons.logout_rounded),
                    label: Text(s.accountExit, textAlign: TextAlign.center),
                  ),
                if (ref.watch(profileProvider).asData?.value == null)
                  OutlinedButton.icon(
                    style: actionStyle,
                    onPressed: busy && state != null
                        ? null
                        : () async {
                            final ok = await saveAction(
                              context,
                              ref.read(profilesProvider).start,
                            );
                            if (ok && context.mounted) context.go('/');
                          },
                    icon: const Icon(Icons.phone_android_rounded),
                    label: Text(s.useDevice, textAlign: TextAlign.center),
                  )
                else
                  OutlinedButton.icon(
                    style: actionStyle,
                    onPressed: busy ? null : () => context.pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                    label: Text(s.back, textAlign: TextAlign.center),
                  ),
              ],
            ),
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
