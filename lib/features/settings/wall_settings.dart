import 'dart:convert';

enum WallKind { builtin, gradient, solid, photo }

typedef Wall = ({
  WallKind kind,
  int motif,
  int first,
  int second,
  int angle,
  String? image,
  int zoom,
  int x,
  int y,
  int blur,
  int shade,
  int brightness,
});

const defaultWall = (
  kind: WallKind.builtin,
  motif: 0,
  first: 0x364b9a,
  second: 0xba68a7,
  angle: 45,
  image: null as String?,
  zoom: 100,
  x: 0,
  y: 0,
  blur: 0,
  shade: 0,
  brightness: 100,
);

extension WallOptions on Wall {
  Wall change({
    WallKind? kind,
    int? motif,
    int? first,
    int? second,
    int? angle,
    String? image,
    int? zoom,
    int? x,
    int? y,
    int? blur,
    int? shade,
    int? brightness,
  }) => (
    kind: kind ?? this.kind,
    motif: motif ?? this.motif,
    first: first ?? this.first,
    second: second ?? this.second,
    angle: angle ?? this.angle,
    image: image ?? this.image,
    zoom: zoom ?? this.zoom,
    x: x ?? this.x,
    y: y ?? this.y,
    blur: blur ?? this.blur,
    shade: shade ?? this.shade,
    brightness: brightness ?? this.brightness,
  );
  Map<String, Object?> get fields => {
    'kind': kind.name,
    'motif': motif,
    'first': first,
    'second': second,
    'angle': angle,
    'image': image,
    'zoom': zoom,
    'x': x,
    'y': y,
    'blur': blur,
    'shade': shade,
    'brightness': brightness,
  };
}

typedef Visual = ({int? rgb, Wall wall, int percent, int spacing});
Visual readVisual(String? raw) {
  const fallback = (
    rgb: null as int?,
    wall: defaultWall,
    percent: 100,
    spacing: 0,
  );
  if (raw == null) return fallback;
  try {
    final map = jsonDecode(raw) as Map<String, dynamic>;
    int value(String key, int min, int max) {
      final v = map[key] as int;
      if (v < min || v > max) throw FormatException(key);
      return v;
    }

    final image = map['image'] as String?;
    if (image != null && !RegExp(r'^[a-f0-9]{64}$').hasMatch(image)) {
      return fallback;
    }
    return (
      percent: map['percent'] == null ? 100 : value('percent', 90, 130),
      spacing: map['spacing'] == null ? 0 : value('spacing', -1, 1),
      rgb: map['rgb'] == null ? null : value('rgb', 0, 0xffffff),
      wall: (
        kind: WallKind.values.byName(map['kind'] as String),
        motif: value('motif', 0, 11),
        first: value('first', 0, 0xffffff),
        second: value('second', 0, 0xffffff),
        angle: value('angle', 0, 360),
        image: image,
        zoom: value('zoom', 100, 300),
        x: value('x', -100, 100),
        y: value('y', -100, 100),
        blur: value('blur', 0, 20),
        shade: value('shade', 0, 80),
        brightness: value('brightness', 50, 150),
      ),
    );
  } on Object {
    return fallback;
  }
}
