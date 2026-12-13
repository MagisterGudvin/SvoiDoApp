import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/design.dart';

class LoadView<T> extends StatelessWidget {
  const LoadView({
    required this.value,
    required this.onRetry,
    required this.data,
    super.key,
  });
  final AsyncValue<T> value;
  final VoidCallback onRetry;
  final Widget Function(T) data;
  @override
  Widget build(BuildContext context) => value.when(
    data: data,
    loading: () => const Center(child: CircularProgressIndicator()),
    error: (_, _) => Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(context.words.storageError),
          TextButton(onPressed: onRetry, child: Text(context.words.retry)),
        ],
      ),
    ),
  );
}

Future<T?> choose<T>(
  BuildContext context,
  String title,
  List<({T value, String label})> options,
) => showModalBottomSheet<T>(
  context: context,
  useSafeArea: true,
  sheetAnimationStyle: SvoiDoDesign.sheetMotion(context),
  showDragHandle: true,
  builder: (context) => ListView(
    shrinkWrap: true,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Text(title, style: Theme.of(context).textTheme.titleLarge),
      ),
      for (final option in options)
        ListTile(
          title: Text(option.label),
          onTap: () => Navigator.pop(context, option.value),
        ),
    ],
  ),
);

Future<bool> confirmDiscard(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.words.discardDraft),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.words.keepEditing),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.words.discard),
          ),
        ],
      ),
    ) ??
    false;

void showTaskUndo(
  ScaffoldMessengerState messenger,
  String message,
  String label,
  String error,
  Future<void> Function() undo,
) {
  messenger.clearSnackBars();
  messenger.showSnackBar(
    SnackBar(
      content: Text(message),
      persist: false,
      duration: const Duration(seconds: 5),
      action: SnackBarAction(
        label: label,
        onPressed: () async {
          try {
            await undo();
          } catch (_) {
            if (messenger.mounted) {
              messenger.showSnackBar(SnackBar(content: Text(error)));
            }
          }
        },
      ),
    ),
  );
}
