import 'package:flutter/widgets.dart';

/// Apply the user's preference to Android's (possibly nonlinear) scale once.
class _AppScale extends TextScaler {
  const _AppScale(this.system, this.percent);
  final TextScaler system;
  final int percent;

  @override
  double scale(double fontSize) => system.scale(fontSize) * percent / 100;
  @override
  double get textScaleFactor => scale(14) / 14;
  @override
  bool operator ==(Object other) =>
      other is _AppScale && other.system == system && other.percent == percent;
  @override
  int get hashCode => Object.hash(system, percent);
}

class ReadingLayout extends InheritedWidget {
  const ReadingLayout._(this.spacing, {required super.child});
  final int spacing;

  static int spacingOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ReadingLayout>()?.spacing ?? 0;

  static Widget apply({
    required int percent,
    required int spacing,
    required Widget child,
  }) => ReadingLayout._(
    spacing,
    // Keep the host (including Android widget updates) outside the
    // dependency on every window-inset change.
    child: Builder(
      builder: (context) {
        final media = MediaQuery.of(context);
        final current = media.textScaler;
        final system = current is _AppScale ? current.system : current;
        return MediaQuery(
          data: media.copyWith(
            textScaler: percent == 100 ? system : _AppScale(system, percent),
          ),
          child: child,
        );
      },
    ),
  );

  @override
  bool updateShouldNotify(ReadingLayout old) => old.spacing != spacing;
}
