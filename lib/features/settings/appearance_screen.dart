import 'package:svoido/app/glass.dart';
import 'package:svoido/features/home/tab_settings.dart';
import 'package:svoido/app/reading.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/backdrop.dart';
import 'package:svoido/app/common.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/features/profile/profile.dart';
import 'package:svoido/features/settings/appearance_store.dart';
import 'package:svoido/features/settings/colour_picker.dart';
import 'package:svoido/features/settings/photo_store.dart';
import 'package:svoido/features/settings/wall_settings.dart';
import 'package:svoido/features/tasks/task.dart';

part 'background_screen.dart';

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
    final smart = id != null && id.startsWith('view/')
        ? TaskScope.values.asNameMap()[id.substring(5)]
        : null;
    final profile = ref.watch(profileProvider).asData?.value;
    return GlassScaffold(
      appBar: SvoiDoDesign.pageBar(
        context,
        id == null ? s.appearance : s.listAppearance,
      ),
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
              title: smart == null ? list?.name ?? s.day : scopeName(s, smart),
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

class _Draft {
  _Draft(AppearanceStyle initial)
    : accent = initial.accent,
      pattern = initial.pattern,
      opacity = initial.opacity,
      rgb = initial.rgb,
      wall = initial.wall;
  int accent, pattern, opacity;
  int? rgb;
  Wall wall;
  Uint8List? pending;

  AppearanceStyle style({
    int percent = 100,
    int spacing = 0,
    AppearanceStyle? light,
  }) => AppearanceStyle(
    accent: accent,
    pattern: pattern,
    opacity: opacity,
    rgb: rgb,
    wall: wall,
    percent: percent,
    spacing: spacing,
    light: light,
  );
}

class _EditorState extends ConsumerState<_AppearanceEditor> {
  late bool inherit = widget.inherited;
  late DisplayTheme mode = widget.profileTheme;
  bool busy = false;
  late int percent = widget.initial.percent, spacing = widget.initial.spacing;
  late bool separate = widget.initial.light != null;
  late bool editLight = separate && activeLight;
  bool get activeLight =>
      mode == DisplayTheme.light ||
      (mode == DisplayTheme.system &&
          MediaQuery.platformBrightnessOf(context) == Brightness.light);
  late _Draft darkDraft = _Draft(widget.initial);
  late _Draft lightDraft = _Draft(widget.initial.light ?? widget.initial);
  _Draft get draft => separate && editLight ? lightDraft : darkDraft;
  AppearanceStyle get current => draft.style();

  void toggleSeparate(bool value) => setState(() {
    if (value) {
      lightDraft = _Draft(current)..pending = draft.pending;
      editLight = activeLight;
    } else if (editLight) {
      darkDraft = lightDraft;
    }
    separate = value;
  });

  Future<void> background(ThemeData previewTheme) async {
    final result = await Navigator.push<_Selection>(
      context,
      MaterialPageRoute(
        builder: (_) => Theme(
          data: previewTheme,
          child: _BackgroundScreen(
            title: widget.title,
            style: current,
            bytes: draft.pending,
          ),
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      draft.wall = result.wall;
      draft.pattern = result.pattern;
      draft.pending = result.bytes;
    });
    await save();
  }

  void reset() => setState(() {
    if (widget.listId == null) mode = DisplayTheme.dark;
    inherit = widget.listId != null;
    separate = false;
    darkDraft = _Draft(const AppearanceStyle());
    percent = 100;
    spacing = 0;
  });

  Future<void> save() async {
    if (busy) return;
    setState(() => busy = true);
    final store = ref.read(appearanceStoreProvider);
    final id = widget.listId;
    final style = darkDraft.style(
      percent: id == null ? percent : 100,
      spacing: id == null ? spacing : 0,
      light: separate ? lightDraft.style() : null,
    );
    final photos = ref.read(photosProvider);
    final images = inherit ? <String>{} : style.photos;
    final uploads = <String, Uint8List>{};
    if (!inherit) {
      for (final item in [darkDraft, if (separate) lightDraft]) {
        if (item.wall.image != null && item.pending != null) {
          uploads[item.wall.image!] = item.pending!;
        }
      }
    }
    final ok = await saveAction(context, () async {
      for (final entry in uploads.entries) {
        await photos.put(entry.key, entry.value);
        if (mounted) ref.invalidate(photoProvider(entry.key));
      }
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
    final unused = ok ? widget.initial.photos.difference(images) : uploads.keys;
    for (final unusedId in unused) {
      try {
        if (!await store.usesPhoto(unusedId)) await photos.remove(unusedId);
      } on Exception {
        // Cleanup is best-effort and never changes the result of saving.
      }
    }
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
    final light = !inherit && separate ? editLight : activeLight;
    final selected = inherit ? global.forLight(light) : current;
    final brightness = light ? Brightness.light : Brightness.dark;
    final previewTheme = SvoiDoDesign.theme(
      brightness,
      amoled: !light && mode == DisplayTheme.amoled,
      accent: selected.accent,
      rgb: selected.rgb,
    );
    final accents = [s.lavender, s.blue, s.mint, s.amber, s.coral, s.orchid];
    final modes = {
      DisplayTheme.light: s.light,
      DisplayTheme.dark: s.dark,
      DisplayTheme.system: s.system,
      DisplayTheme.amoled: s.amoled,
    };
    final theme = Theme.of(context);
    Widget heading(String label) => Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Text(
        label,
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
    );
    final controls = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Theme(
          data: previewTheme,
          child: ReadingLayout.apply(
            percent: id == null ? percent : global.percent,
            spacing: id == null ? spacing : global.spacing,
            child: _AppearancePreview(
              title: widget.title,
              style: selected,
              bytes: inherit ? null : draft.pending,
            ),
          ),
        ),
        if (id != null)
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(s.inheritAppearance),
            value: inherit,
            onChanged: (v) => setState(() => inherit = v),
          ),
        if (id == null) ...[
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.tab),
            title: Text(s.tabsTitle),
            onTap: () => tabSettings(context),
          ),
          heading('${s.fontSizeLabel} · $percent%'),
          Slider(
            value: percent.toDouble(),
            min: 90,
            max: 130,
            divisions: 8,
            label: '$percent%',
            semanticFormatterCallback: (v) => '${v.round()}%',
            onChanged: (v) => setState(() => percent = v.round()),
          ),
          Text(s.textHelp, style: theme.textTheme.bodySmall),
          heading(s.rowDensity),
          Wrap(
            spacing: SvoiDoDesign.compactGap,
            runSpacing: SvoiDoDesign.compactGap,
            children: [
              for (final (i, label) in [
                s.tightRows,
                s.normalRows,
                s.roomyRows,
              ].indexed)
                ChoiceChip(
                  label: Text(label),
                  selected: spacing == i - 1,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => spacing = i - 1),
                ),
            ],
          ),
          heading(s.theme),
          Wrap(
            spacing: SvoiDoDesign.compactGap,
            runSpacing: SvoiDoDesign.compactGap,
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
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(s.separateStyles),
            subtitle: separate ? Text(s.separateHelp) : null,
            value: separate,
            onChanged: busy ? null : toggleSeparate,
          ),
          if (separate)
            Wrap(
              spacing: SvoiDoDesign.compactGap,
              runSpacing: SvoiDoDesign.compactGap,
              children: [
                for (final lightChoice in [true, false])
                  ChoiceChip(
                    label: Text(lightChoice ? s.lightStyle : s.darkStyle),
                    selected: editLight == lightChoice,
                    onSelected: (_) => setState(() => editLight = lightChoice),
                  ),
              ],
            ),
          heading(s.accent),
          Wrap(
            children: [
              for (var i = 0; i < accents.length; i++)
                Semantics(
                  selected: draft.rgb == null && draft.accent == i,
                  child: IconButton(
                    tooltip: accents[i],
                    onPressed: () => setState(() {
                      draft.accent = i;
                      draft.rgb = null;
                    }),
                    icon: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: SvoiDoDesign.accents[i],
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: draft.rgb == null && draft.accent == i
                              ? theme.colorScheme.onSurface
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: draft.rgb == null && draft.accent == i
                          ? const Icon(
                              Icons.check_rounded,
                              color: Color(0xff181426),
                              size: 21,
                            )
                          : null,
                    ),
                  ),
                ),
              Semantics(
                selected: draft.rgb != null,
                child: IconButton(
                  tooltip: s.customAccent,
                  onPressed: () async {
                    final colour = await pickColour(
                      context,
                      draft.rgb ??
                          (SvoiDoDesign.accents[draft.accent].toARGB32() &
                              0xffffff),
                    );
                    if (colour != null && mounted) {
                      setState(() => draft.rgb = colour);
                    }
                  },
                  icon: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: draft.rgb == null
                          ? null
                          : SvoiDoDesign.rgbColour(draft.rgb!),
                      gradient: draft.rgb != null
                          ? null
                          : const SweepGradient(
                              colors: [
                                Colors.red,
                                Colors.amber,
                                Colors.green,
                                Colors.blue,
                                Colors.purple,
                                Colors.red,
                              ],
                            ),
                      border: Border.all(
                        color: draft.rgb == null
                            ? Colors.transparent
                            : theme.colorScheme.onSurface,
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      Icons.colorize,
                      size: 18,
                      color:
                          draft.rgb != null &&
                              SvoiDoDesign.rgbColour(draft.rgb!)
                                      .computeLuminance() >
                                  .35
                          ? Colors.black
                          : Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (draft.rgb != null)
            Text(
              '${hexLabel(draft.rgb!)} · ${s.colourNote}',
              style: theme.textTheme.bodySmall,
            ),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: ClipRRect(
              borderRadius: SvoiDoDesign.smallRadius,
              child: SizedBox(
                width: 52,
                height: 46,
                child: Theme(
                  data: previewTheme,
                  child: Wallpaper(
                    style: selected,
                    compact: true,
                    photo: draft.pending,
                  ),
                ),
              ),
            ),
            title: Text(s.background),
            subtitle: Text(_wallLabel(context, selected)),
            trailing: const Icon(Icons.chevron_right),
            onTap: busy ? null : () => background(previewTheme),
          ),
          if (selected.wall.image case final imageId?)
            if (draft.pending == null &&
                ref.watch(photoProvider(imageId)).hasValue &&
                ref.watch(photoProvider(imageId)).asData?.value == null)
              Text(
                s.missingPhoto,
                style: TextStyle(color: theme.colorScheme.error),
              ),
          heading(s.cardOpacity),
          Row(
            children: [
              Expanded(
                child: Slider(
                  value: draft.opacity.toDouble(),
                  min: 55,
                  max: 100,
                  divisions: 45,
                  label: '${draft.opacity}%',
                  semanticFormatterCallback: (n) => '${n.round()}%',
                  onChanged: (v) => setState(() => draft.opacity = v.round()),
                ),
              ),
              Text('${draft.opacity}%', textAlign: TextAlign.end),
            ],
          ),
        ],
        const SizedBox(height: 20),
        TextButton(onPressed: busy ? null : reset, child: Text(s.resetStyle)),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              16,
              MediaQuery.paddingOf(context).top + 8,
              16,
              8,
            ),
            child: controls,
          ),
        ),
        Padding(
          padding: SvoiDoDesign.footerPadding,
          child: FilledButton(
            onPressed: busy ? null : save,
            child: Text(s.save),
          ),
        ),
      ],
    );
  }
}

class _AppearancePreview extends StatefulWidget {
  const _AppearancePreview({
    required this.title,
    required this.style,
    this.bytes,
  });
  final String title;
  final AppearanceStyle style;
  final Uint8List? bytes;
  @override
  State<_AppearancePreview> createState() => _PreviewState();
}

class _PreviewState extends State<_AppearancePreview> {
  final done = {2};
  final stars = {1};
  int count = 3;
  void toggle(Set<int> items, int i) => setState(() {
    if (!items.add(i)) items.remove(i);
  });
  @override
  Widget build(BuildContext context) {
    final s = context.words,
        theme = Theme.of(context),
        colors = theme.colorScheme;
    final labels = [s.previewOne, s.previewTwo, s.previewThree, s.taskTitle];
    return ClipRRect(
      borderRadius: SvoiDoDesign.controlRadius,
      child: Wallpaper(
        style: widget.style,
        compact: true,
        photo: widget.bytes,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          s.dayHeadingDate(DateTime.now()),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton.filled(
                    tooltip: count == 3 ? s.addTask : s.remove,
                    onPressed: () => setState(() => count = count == 3 ? 4 : 3),
                    icon: Icon(count == 3 ? Icons.add : Icons.remove),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              for (int i = 0; i < count; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    borderRadius: SvoiDoDesign.controlRadius,
                    color: colors.surfaceContainer.withValues(
                      alpha: widget.style.opacity / 100,
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: 3.0 + 3 * ReadingLayout.spacingOf(context),
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: done.contains(i) ? s.reopen : s.finish,
                            onPressed: () => toggle(done, i),
                            color: colors.primary,
                            icon: Icon(
                              done.contains(i)
                                  ? Icons.check_circle
                                  : Icons.radio_button_unchecked,
                              size: 20,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              labels[i],
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                decoration: done.contains(i)
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: stars.contains(i)
                                ? s.unmarkImportant
                                : s.markImportant,
                            onPressed: () => toggle(stars, i),
                            color: stars.contains(i)
                                ? colors.primary
                                : colors.onSurfaceVariant,
                            icon: Icon(
                              stars.contains(i)
                                  ? Icons.star
                                  : Icons.star_border,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
