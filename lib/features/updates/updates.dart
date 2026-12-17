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

class UpdateTile extends StatelessWidget {
  const UpdateTile({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: _busy,
    builder: (context, busy, _) => ListTile(
      leading: const Icon(Icons.system_update_rounded),
      title: Text(context.words.checkAppUpdate),
      subtitle: Text(context.words.updatePolicy),
      trailing: busy && ModalRoute.isCurrentOf(context) == true
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : null,
      onTap: busy
          ? null
          : () => checkUpdates(Scaffold.of(context).context, manual: true),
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
      message(s.downloadingUpdate);
      await _channel.invokeMethod<void>('download', requested);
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
