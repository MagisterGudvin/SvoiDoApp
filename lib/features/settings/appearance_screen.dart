import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/backdrop.dart';
import 'package:svoido/app/common.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/features/profile/profile.dart';
import 'package:svoido/features/settings/appearance_store.dart';

class AppearanceScreen extends ConsumerWidget {
  const AppearanceScreen({this.listId, super.key});
  final String? listId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.words;
    final id = listId;
    final overrideState = id == null
        ? const AsyncData(false)
        : ref.watch(appearanceOverrideProvider(id));
    final lists = ref.watch(listsProvider).asData?.value;
    final list = lists?.where((l) => l.id == id).firstOrNull;
    final profile = ref.watch(profileProvider).asData?.value;
    return Scaffold(
      appBar: AppBar(title: Text(id == null ? s.appearance : s.listAppearance)),
      body: SafeArea(
        top: false,
        child: LoadView(
          value: ref.watch(appearanceProvider(id)),
          onRetry: () => ref.invalidate(appearanceProvider(id)),
          data: (style) => LoadView(
            value: overrideState,
            onRetry: () {
              if (id != null) ref.invalidate(appearanceOverrideProvider(id));
            },
            data: (hasOverride) => _AppearanceEditor(
              key: ValueKey(id),
              listId: id,
              title: list?.name ?? s.day,
              initial: style,
              inherited: id != null && !hasOverride,
              profileTheme: profile?.theme ?? DisplayTheme.dark,
            ),
          ),
        ),
      ),
    );
  }
}

class _AppearanceEditor extends ConsumerStatefulWidget {
  const _AppearanceEditor({
    required this.listId,
    required this.title,
    required this.initial,
    required this.inherited,
    required this.profileTheme,
    super.key,
  });
  final String? listId;
  final String title;
  final AppearanceStyle initial;
  final bool inherited;
  final DisplayTheme profileTheme;
  @override
  ConsumerState<_AppearanceEditor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_AppearanceEditor> {
  late int accent = widget.initial.accent,
      pattern = widget.initial.pattern,
      opacity = widget.initial.opacity;
  late bool inherit = widget.inherited;
  late DisplayTheme mode = widget.profileTheme;
  bool busy = false;

  Future<void> save() async {
    if (busy) return;
    setState(() => busy = true);
    final store = ref.read(appearanceStoreProvider);
    final id = widget.listId;
    final style = AppearanceStyle(
      accent: accent,
      pattern: pattern,
      opacity: opacity,
    );
    final ok = await saveAction(context, () async {
      if (id == null) {
        await store.applyApp(
          style: style == widget.initial ? null : style,
          theme: mode == widget.profileTheme ? null : mode,
        );
      } else if (inherit) {
        if (!widget.inherited) await store.reset(id);
      } else if (widget.inherited || style != widget.initial) {
        await store.set(id, style);
      }
    });
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.words, id = widget.listId;
    final global =
        ref.watch(appearanceProvider(null)).asData?.value ??
        const AppearanceStyle();
    final selected = inherit
        ? global
        : AppearanceStyle(accent: accent, pattern: pattern, opacity: opacity);
    final brightness = switch (mode) {
      DisplayTheme.amoled || DisplayTheme.dark => Brightness.dark,
      DisplayTheme.light => Brightness.light,
      DisplayTheme.system => MediaQuery.platformBrightnessOf(context),
    };
    final previewTheme = SvoiDoDesign.theme(
      brightness,
      amoled: mode == DisplayTheme.amoled,
      accent: selected.accent,
    );
    final patterns = [
      s.leaves,
      s.stars,
      s.contours,
      s.mountains,
      s.orbits,
      s.plain,
    ];
    final accents = [s.lavender, s.blue, s.mint, s.amber, s.coral, s.orchid];
    final modes = {
      DisplayTheme.light: s.light,
      DisplayTheme.dark: s.dark,
      DisplayTheme.system: s.system,
      DisplayTheme.amoled: s.amoled,
    };
    final theme = Theme.of(context);
    Widget heading(String label) => Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Text(
        label,
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      children: [
        Theme(
          data: previewTheme,
          child: _AppearancePreview(title: widget.title, style: selected),
        ),
        if (id != null)
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(s.inheritAppearance),
            value: inherit,
            onChanged: (v) => setState(() => inherit = v),
          ),
        if (id == null) ...[
          heading(s.theme),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final m in modes.entries)
                ChoiceChip(
                  label: Text(m.value),
                  selected: mode == m.key,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => mode = m.key),
                ),
            ],
          ),
        ],
        if (!inherit) ...[
          heading(s.accent),
          Wrap(
            children: [
              for (var i = 0; i < accents.length; i++)
                Semantics(
                  selected: accent == i,
                  child: IconButton(
                    tooltip: accents[i],
                    onPressed: () => setState(() => accent = i),
                    icon: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: SvoiDoDesign.accents[i],
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: accent == i
                              ? theme.colorScheme.onSurface
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: accent == i
                          ? const Icon(
                              Icons.check_rounded,
                              color: Color(0xff181426),
                              size: 21,
                            )
                          : null,
                    ),
                  ),
                ),
            ],
          ),
          heading(s.background),
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth < 260 ? 2 : 3;
              final width = (constraints.maxWidth - 8 * (cols - 1)) / cols;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < patterns.length; i++)
                    Semantics(
                      button: true,
                      selected: pattern == i,
                      label: patterns[i],
                      child: Tooltip(
                        message: patterns[i],
                        child: SizedBox(
                          width: width,
                          height: 76,
                          child: Material(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => setState(() => pattern = i),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Theme(
                                    data: previewTheme,
                                    child: Wallpaper(
                                      style: AppearanceStyle(
                                        accent: accent,
                                        pattern: i,
                                      ),
                                      compact: true,
                                    ),
                                  ),
                                  if (pattern == i)
                                    DecoratedBox(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(13),
                                        border: Border.all(
                                          color: theme.colorScheme.primary,
                                          width: 2,
                                        ),
                                      ),
                                    ),
                                  if (pattern == i)
                                    Positioned(
                                      right: 5,
                                      bottom: 5,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          color: theme.colorScheme.primary,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.all(3),
                                          child: Icon(
                                            Icons.check,
                                            size: 16,
                                            color: theme.colorScheme.onPrimary,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          heading(s.cardOpacity),
          Row(
            children: [
              Expanded(
                child: Slider(
                  value: opacity.toDouble(),
                  min: 55,
                  max: 100,
                  divisions: 45,
                  label: '$opacity%',
                  semanticFormatterCallback: (n) => '${n.round()}%',
                  onChanged: (v) => setState(() => opacity = v.round()),
                ),
              ),
              SizedBox(
                width: 48,
                child: Text('$opacity%', textAlign: TextAlign.end),
              ),
            ],
          ),
        ],
        const SizedBox(height: 20),
        FilledButton(onPressed: busy ? null : save, child: Text(s.save)),
      ],
    );
  }
}

class _AppearancePreview extends StatelessWidget {
  const _AppearancePreview({required this.title, required this.style});
  final String title;
  final AppearanceStyle style;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Wallpaper(
          style: style,
          compact: true,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                for (final width in [.63, .41, .53])
                  Container(
                    margin: const EdgeInsets.only(bottom: 3),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surface.withValues(
                        alpha: style.opacity / 100,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.radio_button_unchecked,
                          size: 16,
                          color: colors.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: width,
                              child: Container(
                                height: 5,
                                decoration: BoxDecoration(
                                  color: colors.onSurfaceVariant.withValues(
                                    alpha: .42,
                                  ),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
