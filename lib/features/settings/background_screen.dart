part of 'appearance_screen.dart';

typedef _Selection = ({int pattern, Wall wall, Uint8List? bytes});
List<String> _patterns(BuildContext context) {
  final s = context.words;
  return [
    s.leaves,
    s.stars,
    s.contours,
    s.mountains,
    s.orbits,
    s.plain,
    s.forestLabel,
    s.cubesLabel,
    s.wavesLabel,
    s.dotsLabel,
    s.constellations,
    s.checksLabel,
  ];
}

String _wallLabel(BuildContext context, AppearanceStyle style) =>
    switch (style.wall.kind) {
      WallKind.builtin => _patterns(context)[style.motif],
      WallKind.gradient => context.words.gradientsLabel,
      WallKind.solid => context.words.solidLabel,
      WallKind.photo => context.words.imagesLabel,
    };

class _BackgroundScreen extends StatefulWidget {
  const _BackgroundScreen({
    required this.title,
    required this.style,
    this.bytes,
  });
  final String title;
  final AppearanceStyle style;
  final Uint8List? bytes;
  @override
  State<_BackgroundScreen> createState() => _BackgroundState();
}

class _BackgroundState extends State<_BackgroundScreen> {
  late var pattern = widget.style.pattern;
  late Wall wall = widget.style.wall;
  late Uint8List? bytes = widget.bytes;
  late int tab = switch (wall.kind) {
    WallKind.builtin => 0,
    WallKind.photo => 2,
    _ => 1,
  };
  bool busy = false;
  AppearanceStyle style(Wall value, int index) => AppearanceStyle(
    accent: widget.style.accent,
    rgb: widget.style.rgb,
    opacity: widget.style.opacity,
    pattern: index,
    wall: value,
  );

  Future<void> pick(String source) async {
    setState(() => busy = true);
    try {
      final data = await imageChannel.invokeMethod<Uint8List>('pick', source);
      if (data == null || !mounted) return;
      final id = await PhotoStore.checksum(data);
      if (!mounted) return;
      setState(() {
        bytes = data;
        pattern = 0;
        wall = defaultWall.change(kind: WallKind.photo, image: id);
      });
    } on PlatformException {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.words.photoError)));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget swatch(String label, Wall value, int index, bool selected) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Tooltip(
        message: label,
        child: GestureDetector(
          onTap: () => setState(() {
            wall = value;
            pattern = index;
            bytes = null;
          }),
          child: ClipRRect(
            borderRadius: SvoiDoDesign.controlRadius,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Wallpaper(style: style(value, index), compact: true),
                if (selected) ...[
                  DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(width: 2, color: colors.primary),
                      borderRadius: SvoiDoDesign.controlRadius,
                    ),
                  ),
                  Positioned(
                    right: 6,
                    bottom: 6,
                    child: CircleAvatar(
                      radius: 12,
                      backgroundColor: colors.primary,
                      child: Icon(
                        Icons.check,
                        color: colors.onPrimary,
                        size: 16,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget slider(
    String label,
    int v,
    int min,
    int max,
    Wall Function(int) change, {
    String unit = '%',
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('$label · $v$unit', style: Theme.of(context).textTheme.labelLarge),
      Slider(
        value: v.toDouble(),
        min: min.toDouble(),
        max: max.toDouble(),
        divisions: max - min,
        label: '$v$unit',
        onChanged: (value) => setState(() => wall = change(value.round())),
      ),
    ],
  );
  Widget colour(String label, int rgb, bool first) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(label),
    leading: CircleAvatar(
      backgroundColor: SvoiDoDesign.rgbColour(rgb),
      radius: 16,
    ),
    trailing: Text(hexLabel(rgb)),
    onTap: () async {
      final picked = await pickColour(context, rgb);
      if (picked != null && mounted) {
        setState(() {
          final base =
              wall.kind == WallKind.gradient || wall.kind == WallKind.solid
              ? wall
              : defaultWall.change(kind: WallKind.gradient);
          wall = first
              ? base.change(first: picked)
              : base.change(second: picked);
          bytes = null;
          pattern = 0;
        });
      }
    },
  );
  @override
  Widget build(BuildContext context) {
    final s = context.words;
    final labels = _patterns(context);
    final gradientNames = [
      s.gradientViolet,
      s.gradientSea,
      s.gradientRose,
      s.gradientSky,
      s.gradientPine,
      s.gradientBerry,
    ];
    const pairs = [
      (0x364b9a, 0xba68a7),
      (0x11385c, 0x39c8b7),
      (0x7d4788, 0xff9b76),
      (0x1b63ba, 0x87d9ff),
      (0x154541, 0xabce77),
      (0x4c245b, 0xf16a95),
    ];
    final tabs = [s.patternsLabel, s.gradientsLabel, s.imagesLabel];
    final choices = <Widget>[
      if (tab == 0)
        for (int i = 0; i < labels.length; i++)
          swatch(
            labels[i],
            i < 6 ? defaultWall : defaultWall.change(motif: i),
            i < 6 ? i : 0,
            wall.kind == WallKind.builtin && style(wall, pattern).motif == i,
          ),
      if (tab == 1)
        for (final (i, pair) in pairs.indexed)
          swatch(
            gradientNames[i],
            defaultWall.change(
              kind: WallKind.gradient,
              first: pair.$1,
              second: pair.$2,
            ),
            0,
            wall.kind == WallKind.gradient &&
                wall.first == pair.$1 &&
                wall.second == pair.$2,
          ),
    ];
    final preview = _AppearancePreview(
      title: widget.title,
      style: style(wall, pattern),
      bytes: bytes,
    );
    return GlassScaffold(
      appBar: SvoiDoDesign.pageBar(context, s.background),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: SvoiDoDesign.footerPadding,
        child: FilledButton(
          onPressed: busy
              ? null
              : () => Navigator.pop(context, (
                  wall: wall,
                  pattern: pattern,
                  bytes: bytes,
                )),
          child: Text(s.saveAppearance),
        ),
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, bounds) {
            final pinned =
                bounds.maxHeight - MediaQuery.paddingOf(context).top >= 570 &&
                MediaQuery.textScalerOf(context).scale(16) <= 21;
            final controls = ListView(
              padding: EdgeInsets.fromLTRB(
                16,
                (pinned ? 0 : MediaQuery.paddingOf(context).top) + 8,
                16,
                24,
              ),
              children: [
                if (!pinned) preview,
                const SizedBox(height: 12),
                Wrap(
                  spacing: SvoiDoDesign.compactGap,
                  runSpacing: SvoiDoDesign.compactGap,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final (i, label) in tabs.indexed)
                      ChoiceChip(
                        label: Text(label),
                        selected: i == tab,
                        showCheckmark: false,
                        onSelected: busy
                            ? null
                            : (_) => setState(() => tab = i),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (tab != 2)
                  LayoutBuilder(
                    builder: (context, c) {
                      final cols = c.maxWidth < 265 ? 2 : 3;
                      return Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final option in choices)
                            SizedBox(
                              width: (c.maxWidth - 8 * (cols - 1)) / cols,
                              height: 82,
                              child: option,
                            ),
                        ],
                      );
                    },
                  ),
                if (tab == 1) ...[
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.solidLabel),
                    value: wall.kind == WallKind.solid,
                    onChanged: (v) => setState(() {
                      wall = defaultWall.change(
                        kind: v ? WallKind.solid : WallKind.gradient,
                        first: wall.first,
                        second: wall.second,
                        angle: wall.angle,
                      );
                      pattern = 0;
                      bytes = null;
                    }),
                  ),
                  colour(s.firstColour, wall.first, true),
                  if (wall.kind != WallKind.solid)
                    colour(s.secondColour, wall.second, false),
                  if (wall.kind == WallKind.gradient)
                    slider(
                      s.directionLabel,
                      wall.angle,
                      0,
                      360,
                      (v) => wall.change(angle: v),
                      unit: '°',
                    ),
                ],
                if (tab == 2) ...[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: SvoiDoDesign.actionGap,
                    children: [
                      if (busy) const LinearProgressIndicator(),
                      FilledButton.tonalIcon(
                        icon: const Icon(Icons.photo_library_outlined),
                        label: Text(s.galleryLabel),
                        onPressed: busy ? null : () => pick('gallery'),
                      ),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.folder_outlined),
                        label: Text(s.filesLabel),
                        onPressed: busy ? null : () => pick('files'),
                      ),
                      if (wall.kind == WallKind.photo)
                        TextButton.icon(
                          icon: const Icon(Icons.delete_outline),
                          label: Text(s.removePhoto),
                          onPressed: () => setState(() {
                            bytes = null;
                            wall = defaultWall;
                            pattern = 0;
                          }),
                        ),
                    ],
                  ),
                  if (wall.kind == WallKind.photo) ...[
                    slider(
                      s.zoomLabel,
                      wall.zoom,
                      100,
                      300,
                      (v) => wall.change(zoom: v),
                    ),
                    slider(
                      s.horizontalLabel,
                      wall.x,
                      -100,
                      100,
                      (v) => wall.change(x: v),
                    ),
                    slider(
                      s.verticalLabel,
                      wall.y,
                      -100,
                      100,
                      (v) => wall.change(y: v),
                    ),
                    slider(
                      s.blurLabel,
                      wall.blur,
                      0,
                      20,
                      (v) => wall.change(blur: v),
                      unit: '',
                    ),
                    slider(
                      s.brightnessLabel,
                      wall.brightness,
                      50,
                      150,
                      (v) => wall.change(brightness: v),
                    ),
                    slider(
                      s.shadeLabel,
                      wall.shade,
                      0,
                      80,
                      (v) => wall.change(shade: v),
                    ),
                  ],
                ],
              ],
            );
            if (!pinned) return controls;
            return Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    MediaQuery.paddingOf(context).top + 6,
                    16,
                    2,
                  ),
                  child: preview,
                ),
                Expanded(child: controls),
              ],
            );
          },
        ),
      ),
    );
  }
}
