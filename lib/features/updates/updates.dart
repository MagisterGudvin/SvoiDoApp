import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/design.dart';

const _channel = MethodChannel('app.svoido.android/updates');
final _busy = ValueNotifier<bool>(false);
final _currentNotice = Expando<bool>();

// Keep the first deadline even on repeated taps. Never clear unrelated
// messages such as a pending undo action.
void _showCurrent(BuildContext context) {
  final messenger = ScaffoldMessenger.of(context);
  if (_currentNotice[messenger] == true) return;
  final notice = messenger.showSnackBar(
    SnackBar(
      duration: const Duration(milliseconds: 1500),
      content: Text(context.words.appCurrent),
    ),
  );
  _currentNotice[messenger] = true;
  notice.closed.whenComplete(() => _currentNotice[messenger] = null);
}

// Android retains the corresponding offer and revalidates the APK before
// installation. Keep only the prompt that could not be shown in this session.
Map<String, dynamic>? _deferred;
bool get hasDeferredUpdate => _deferred != null;

typedef _Transfer = ({int percent, bool banner});
final _progress = ValueNotifier<_Transfer?>(null);

class _DownloadBar extends StatelessWidget {
  const _DownloadBar(this.percent);
  final int percent;

  @override
  Widget build(BuildContext context) {
    final label = percent == 100
        ? context.words.verifyingUpdate
        : context.words.downloadingUpdate;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(label, style: Theme.of(context).textTheme.bodySmall),
            ),
            const SizedBox(width: 8),
            Text('$percent%', style: Theme.of(context).textTheme.labelLarge),
          ],
        ),
        const SizedBox(height: 6),
        LinearProgressIndicator(
          value: percent / 100,
          minHeight: 5,
          borderRadius: BorderRadius.circular(8),
          semanticsLabel: label,
        ),
      ],
    );
  }
}

Future<void> _download(OverlayState? overlay, bool requested) async {
  OverlayEntry? banner;
  _progress.value = (percent: 0, banner: overlay != null);
  _channel.setMethodCallHandler((call) async {
    final value = call.arguments;
    if (call.method == 'progress' &&
        value is int &&
        value <= 100 &&
        value > (_progress.value?.percent ?? 100)) {
      _progress.value = (percent: value, banner: banner != null);
    }
  });
  try {
    // Manual downloads use the settings row. Automatic downloads can start
    // on any tab, so show a dismissible, non-modal panel above the dock.
    if (overlay != null) {
      final entry = OverlayEntry(
        builder: (c) => Positioned(
          left: 16,
          right: 16,
          bottom: MediaQuery.paddingOf(c).bottom + 96,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Material(
                color: Theme.of(c).colorScheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: ValueListenableBuilder<_Transfer?>(
                          valueListenable: _progress,
                          builder: (_, value, _) =>
                              _DownloadBar(value?.percent ?? 0),
                        ),
                      ),
                      CloseButton(
                        onPressed: () {
                          banner?.remove();
                          banner?.dispose();
                          banner = null;
                          final current = _progress.value;
                          if (current != null) {
                            _progress.value = (
                              percent: current.percent,
                              banner: false,
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      overlay.insert(entry);
      banner = entry;
    }
    await _channel.invokeMethod<void>('download', requested);
  } finally {
    _channel.setMethodCallHandler(null);
    banner?.remove();
    banner?.dispose();
    _progress.value = null;
  }
}

class UpdateTile extends StatelessWidget {
  const UpdateTile({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: _busy,
    builder: (context, busy, _) => ValueListenableBuilder<_Transfer?>(
      valueListenable: _progress,
      builder: (context, value, _) => ListTile(
        leading: const Icon(Icons.system_update_rounded),
        title: Text(context.words.checkAppUpdate),
        subtitle: value == null || value.banner
            ? Text(context.words.updatePolicy)
            : _DownloadBar(value.percent),
        trailing:
            busy && value == null && ModalRoute.isCurrentOf(context) == true
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : null,
        onTap: busy
            ? null
            : () => checkUpdates(Scaffold.of(context).context, manual: true),
      ),
    ),
  );
}

Future<void> checkUpdates(BuildContext context, {bool manual = false}) async {
  bool visible() =>
      context.mounted &&
      ModalRoute.of(context)?.isCurrent == true &&
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  if (_busy.value || !visible()) return;
  if (manual &&
      !hasDeferredUpdate &&
      _currentNotice[ScaffoldMessenger.of(context)] == true) {
    return;
  }
  _busy.value = true;
  final s = context.words;

  void message(String value) {
    if (visible()) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(value)));
    }
  }

  Future<bool> confirm(String title, String body, String action) async {
    if (!visible()) return false;
    return await showDialog<bool>(
          context: context,
          builder: (dialog) => SvoiDoDesign.dialog(
            title: Text(title),
            content: Text(body),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog, false),
                child: Text(s.updateLater),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: Text(action),
              ),
            ],
          ),
        ) ??
        false;
  }

  var requested = manual;
  try {
    // A deferred download prompt still requires consent on unmetered Wi-Fi.
    final deferred = _deferred;
    final release =
        deferred ??
        await _channel.invokeMapMethod<String, dynamic>('check', manual);
    _deferred = null;
    if (release?['storeOpened'] == true) return;
    if (release == null) {
      if (manual && context.mounted && visible()) _showCurrent(context);
      return;
    }
    final version = 'SvoiDo ${release['version']} (${release['code']})';
    final size = ((release['size'] as int) / 1000000).ceil();
    if (release['ready'] != true) {
      if (manual || deferred != null || release['unmetered'] != true) {
        if (!visible()) {
          _deferred = release;
          return;
        }
        if (!await confirm(
          s.updateAvailable,
          '$version · ${s.updateSize(size)}',
          s.downloadUpdate,
        )) {
          return;
        }
        requested = true;
      }
      final overlay = !manual && context.mounted && visible()
          ? Overlay.of(context)
          : null;
      await _download(overlay, requested);
    }
    if (!visible()) {
      _deferred = {...release, 'ready': true};
      return;
    }
    requested = true;
    if (!await confirm(
      s.updateReady,
      '$version\n${s.installNotice}',
      s.installUpdate,
    )) {
      return;
    }
    while (await _channel.invokeMethod<bool>('install') == false) {
      // Keep the explicit action available when the user returns from settings.
      if (!context.mounted) return;
      final retry = await showDialog<bool>(
        context: context,
        builder: (dialog) => SvoiDoDesign.dialog(
          title: Text(s.updateReady),
          content: Text(s.allowInstaller),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(s.updateLater),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(s.installUpdate),
            ),
          ],
        ),
      );
      if (retry != true) return;
    }
  } on PlatformException catch (e) {
    if (e.code == 'signature') {
      message(s.updateRejected);
    } else if (requested) {
      message(s.updateFailed);
    }
  } on MissingPluginException {
    if (manual) message(s.updateFailed);
  } finally {
    _busy.value = false;
  }
}
