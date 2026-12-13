import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const accountChannel = MethodChannel('app.svoido.android/yandex');

final identityProvider = FutureProvider.autoDispose((ref) async {
  final listener = AppLifecycleListener(onResume: ref.invalidateSelf);
  ref.onDispose(listener.dispose);
  try {
    final summary = await accountChannel.invokeMapMethod<String, String>(
      'status',
    );
    return summary?['state'] == 'connected' ? summary : null;
  } on MissingPluginException {
    return null;
  } on PlatformException {
    return null;
  }
});

class YandexMark extends StatelessWidget {
  const YandexMark({super.key});
  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: CircleAvatar(
      radius: 13,
      backgroundColor: Colors.white,
      child: CustomPaint(size: Size(13, 19), painter: _YandexGlyph()),
    ),
  );
}

class _YandexGlyph extends CustomPainter {
  const _YandexGlyph();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(13, 0)
      ..lineTo(13, 19)
      ..lineTo(9.7, 19)
      ..lineTo(9.7, 2.6)
      ..lineTo(8, 2.6)
      ..cubicTo(5.5, 2.6, 4.2, 3.8, 4.2, 6)
      ..cubicTo(4.2, 8, 5.1, 9, 7.1, 10.4)
      ..lineTo(8.7, 11.5)
      ..lineTo(3.7, 19)
      ..lineTo(0, 19)
      ..lineTo(4.6, 12.3)
      ..cubicTo(2.2, 10.6, 0.8, 9, 0.8, 6)
      ..cubicTo(0.8, 2.3, 3.4, 0, 8, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xffff0000));
  }

  @override
  bool shouldRepaint(_YandexGlyph oldDelegate) => false;
}

final accountPhotoProvider = FutureProvider.autoDispose
    .family<MemoryImage?, (String, String)>((ref, key) async {
      try {
        final data = await accountChannel.invokeMapMethod<String, String>(
          'photo',
          {'account': key.$1, 'avatar': key.$2},
        );
        final value = data?['photo'];
        if (value == null || !ref.mounted) return null;
        final image = MemoryImage(base64Decode(value));
        ref.onDispose(() {
          image.evict();
        });
        return image;
      } on PlatformException {
        return null;
      } on MissingPluginException {
        return null;
      } on FormatException {
        return null;
      }
    });

class AccountPhoto extends ConsumerWidget {
  const AccountPhoto(
    this.owner,
    this.avatar, {
    required this.fallback,
    super.key,
  });
  final String? owner, avatar;
  final Widget fallback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = owner, id = avatar;
    if (account == null || id == null) return fallback;
    final image = ref.watch(accountPhotoProvider((account, id))).asData?.value;
    if (image == null) return fallback;
    return ClipOval(
      child: Image(
        image: image,
        width: 46,
        height: 46,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
        frameBuilder: (_, child, frame, _) => frame == null ? fallback : child,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}
