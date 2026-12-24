import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/features/tasks/details.dart';

class TaskPane extends InheritedWidget {
  const TaskPane({
    required this.open,
    required this.session,
    required super.child,
    super.key,
  });
  final ValueChanged<String>? open;
  final TaskEditSession? session;
  String? get id => session?.id;

  static TaskPane? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TaskPane>();

  @override
  bool updateShouldNotify(TaskPane oldWidget) =>
      id != oldWidget.id || open != oldWidget.open;
}

/// Keep both subtrees in the same slots when Android resizes the window.
class AdaptiveWorkspace extends StatefulWidget {
  const AdaptiveWorkspace({
    required this.current,
    required this.child,
    super.key,
  });
  final int current;
  final Widget child;
  @override
  AdaptiveWorkspaceState createState() => AdaptiveWorkspaceState();
}

class AdaptiveWorkspaceState extends State<AdaptiveWorkspace> {
  TaskEditSession? session;
  bool checking = false;

  Future<bool> close() async {
    final active = session;
    if (active == null) return true;
    if (checking) return false;
    checking = true;
    try {
      if (!await active.canLeave() || !mounted || active != session) {
        return false;
      }
      setState(() => session = null);
      return true;
    } finally {
      checking = false;
    }
  }

  void open(String id) async {
    if (session?.id == id || !await close() || !mounted) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(
      () => session = TaskEditSession(id, () {
        if (mounted && session?.id == id) setState(() => session = null);
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final size = media.size;
    final tasks = widget.current == 0 || widget.current == 2;
    final split = tasks && size.width >= 840 && size.height >= 600;
    final active = session;
    final hideList = !split && active != null;
    final left = split
        ? (size.width * .4).clamp(360.0, 520.0)
        : size.shortestSide < 600
        ? size.width
        : size.width.clamp(0.0, 720.0);
    final colors = Theme.of(context).colorScheme;
    Widget pane(double width, Widget child) => MediaQuery(
      data: media.copyWith(size: Size(width, size.height)),
      child: child,
    );
    return PopScope(
      canPop: active == null,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && active != null) close();
      },
      child: ColoredBox(
        color: colors.surface,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Align(
              alignment: split ? Alignment.centerLeft : Alignment.center,
              child: SizedBox(
                width: left,
                child: Offstage(
                  offstage: hideList,
                  child: ExcludeFocus(
                    excluding: hideList,
                    child: pane(
                      left,
                      TaskPane(
                        session: active,
                        open: tasks && size.shortestSide >= 600 ? open : null,
                        child: widget.child,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (split || active != null)
              Positioned.fill(
                left: split ? left : 0,
                child: Container(
                  decoration: split
                      ? BoxDecoration(
                          border: Border(
                            left: BorderSide(color: colors.outlineVariant),
                          ),
                        )
                      : null,
                  child: pane(
                    split ? size.width - left - 1 : size.width,
                    active == null
                        ? const _EmptyPane()
                        : TweenAnimationBuilder<double>(
                            key: ValueKey(active.id),
                            tween: Tween(begin: 0, end: 1),
                            duration: media.disableAnimations
                                ? Duration.zero
                                : const Duration(milliseconds: 150),
                            curve: Curves.easeOut,
                            builder: (_, progress, child) =>
                                Opacity(opacity: progress, child: child),
                            child: ScaffoldMessenger(
                              child: TaskDetailsScreen(
                                active.id,
                                session: active,
                              ),
                            ),
                          ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _EmptyPane extends StatelessWidget {
  const _EmptyPane();
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 36,
                backgroundColor: colors.primaryContainer,
                child: Icon(
                  Icons.task_alt_rounded,
                  size: 36,
                  color: colors.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                context.words.selectTaskHint,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
