import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/app/providers.dart';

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

// Yandex ID Suggest SDK 1.92.0, yaPreloadingSuggestBlockSvgYa (44×44).
// https://yastatic.net/s3/passport-static/autofill/1.92.0/client/suggest.js
class YandexMark extends StatelessWidget {
  const YandexMark({super.key});
  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: CustomPaint(size: Size.square(26), painter: _YandexGlyph()),
  );
}

class _YandexGlyph extends CustomPainter {
  const _YandexGlyph();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 44, size.height / 44);
    canvas.drawCircle(
      const Offset(22, 22),
      22,
      Paint()..color = const Color(0xfffc3f1d),
    );
    final path = Path()
      ..moveTo(24.7407, 33.9778)
      ..lineTo(29.0889, 33.9778)
      ..lineTo(29.0889, 9.04443)
      ..lineTo(22.7592, 9.04443)
      ..cubicTo(16.3929, 9.04443, 13.0538, 12.303, 13.0538, 17.1176)
      ..cubicTo(13.0538, 21.2731, 15.2187, 23.6163, 19.0532, 26.1609)
      ..lineTo(21.3832, 27.6987)
      ..lineTo(18.3927, 25.1907)
      ..lineTo(12.4667, 33.9778)
      ..lineTo(17.1818, 33.9778)
      ..lineTo(23.5115, 24.5317)
      ..lineTo(21.3098, 23.0671)
      ..cubicTo(18.6496, 21.2731, 17.3469, 19.8818, 17.3469, 16.8613)
      ..cubicTo(17.3469, 14.2068, 19.2183, 12.4128, 22.7776, 12.4128)
      ..lineTo(24.7223, 12.4128)
      ..lineTo(24.7223, 33.9778)
      ..close();
    canvas.drawPath(path, Paint()..color = Colors.white);
    canvas.restore();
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

/// The dock and the profile share one cached Yandex photo and local fallback.
class ProfileAvatar extends ConsumerWidget {
  const ProfileAvatar({this.dock = false, super.key});
  final bool dock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final identity = ref.watch(identityProvider).value;
    final local = ref.watch(profileProvider.select((p) => p.value?.name));
    final name = (identity?['name'] ?? local ?? '').trim();
    final avatar = SizedBox.square(
      dimension: dock ? 24 : 46,
      child: FittedBox(
        child: AccountPhoto(
          identity?['account'],
          identity?['avatar'],
          fallback: Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xff1463f3), Color(0xff184cb3)],
              ),
            ),
            child: name.isEmpty
                ? const Icon(
                    Icons.person_outline_rounded,
                    color: Colors.white,
                    size: 32,
                  )
                : Text(
                    name.characters.first.toUpperCase(),
                    textScaler: TextScaler.noScaling,
                    style: const TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
          ),
        ),
      ),
    );
    return Semantics(
      excludeSemantics: true,
      label: dock ? (name.isEmpty ? context.words.localProfile : name) : null,
      child: avatar,
    );
  }
}
