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
  const CloudInfoScreen({this.signIn = false, super.key});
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
          builder: (c) => AlertDialog(
            scrollable: true,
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
                child: Text(s.syncNow),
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
        await accountChannel.invokeMethod<void>('release');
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
    return PopScope(
      canPop: !busy || state == null,
      child: Scaffold(
        appBar: AppBar(title: Text(s.cloudTitle)),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            AccountPhoto(
                              account,
                              connected ? avatar : null,
                              fallback: const YandexMark(),
                            ),
                            const Spacer(),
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
                        const SizedBox(height: 12),
                        Text(
                          connected ? s.accountConnected : s.cloudTitle,
                          style: theme.textTheme.titleLarge,
                        ),
                        if (connected && name != null)
                          Text(
                            name!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium,
                          ),
                        const SizedBox(height: 10),
                        if (state != null)
                          Text(switch (state) {
                            'disabled' => s.cloudMessage,
                            'connected' => s.accountLocal,
                            'expired' => s.accountExpired,
                            _ => s.accountIntro,
                          }),
                        if (pendingCount != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(
                              s.syncPending(pendingCount!),
                              style: theme.textTheme.labelLarge,
                            ),
                          ),
                        if (report case final result?)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Semantics(
                              liveRegion: true,
                              child: Text(
                                s.syncResult(result.received, result.sent),
                              ),
                            ),
                          ),
                        if (busy)
                          const Padding(
                            padding: EdgeInsets.only(top: 16),
                            child: LinearProgressIndicator(),
                          ),
                        if (error != null || verified)
                          Padding(
                            padding: const EdgeInsets.only(top: 14),
                            child: Semantics(
                              liveRegion: true,
                              child: Text(
                                verified && error == null ? s.diskOk : message,
                                style: TextStyle(
                                  color: verified || error == 'cancelled'
                                      ? theme.colorScheme.primary
                                      : theme.colorScheme.error,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                if (connected &&
                    account != null &&
                    ref.watch(profileProvider).asData?.value != null)
                  FilledButton.icon(
                    onPressed: busy || error == 'wrongAccount'
                        ? null
                        : synchronize,
                    icon: const Icon(Icons.sync),
                    label: Text(s.syncNow),
                  ),
                if (connected)
                  OutlinedButton.icon(
                    onPressed: busy ? null : () => request('checkDisk'),
                    icon: const Icon(Icons.folder_outlined),
                    label: Text(s.diskCheck),
                  )
                else if (state == 'local' || state == 'expired')
                  FilledButton.icon(
                    onPressed: busy ? null : () => request('connect'),
                    icon: const YandexMark(),
                    label: Text(s.connectYandex),
                  )
                else if (state == null && error != null)
                  OutlinedButton(
                    onPressed: busy ? null : () => request('status'),
                    child: Text(s.accountRetry),
                  ),
                if (connected && account != null && pendingCount != null) ...[
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.wifiOnly),
                    subtitle: Text(s.wifiHelp),
                    value: wifi,
                    onChanged: busy ? null : (v) => configure(automatic, v),
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.automaticSync),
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
                    Text(switch (latest) {
                      'ok' => s.autoOk,
                      'wifi' => s.wifiWait,
                      'rate' => s.syncRate,
                      'full' => s.syncFull,
                      _ => s.autoFail,
                    }, style: theme.textTheme.bodySmall),
                ],
                if (connected || state == 'expired')
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(s.exitHelp, style: theme.textTheme.bodySmall),
                  ),
                if (connected || state == 'expired' || error == 'storage')
                  TextButton(
                    onPressed: busy ? null : () => request('disconnect'),
                    child: Text(s.accountExit),
                  ),
                const SizedBox(height: 14),
                if (ref.watch(profileProvider).asData?.value == null)
                  OutlinedButton(
                    onPressed: busy && state != null
                        ? null
                        : () async {
                            final ok = await saveAction(
                              context,
                              ref.read(profilesProvider).start,
                            );
                            if (ok && context.mounted) context.go('/');
                          },
                    child: Text(s.useDevice),
                  )
                else
                  OutlinedButton(
                    onPressed: busy ? null : () => context.pop(),
                    child: Text(s.back),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
