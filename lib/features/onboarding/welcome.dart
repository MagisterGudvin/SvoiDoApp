import 'package:svoido/features/profile/yandex_identity.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/app/providers.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({this.loading = false, super.key});
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final s = context.words;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xff0e1020),
        body: CustomPaint(
          painter: const _WelcomeWaves(),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: CustomScrollView(
                  slivers: [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 24, 24, 22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Spacer(flex: 2),
                            const Center(child: BrandMark(size: 108)),
                            const SizedBox(height: 17),
                            Text(
                              s.appTitle,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.displayMedium
                                  ?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -1.6,
                                  ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              s.tagline,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(color: const Color(0xffefecff)),
                            ),
                            const SizedBox(height: 32),
                            const Spacer(flex: 4),
                            // Reserve the action's measured height during cold start.
                            Visibility.maintain(
                              visible: !loading,
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 15,
                                  ),
                                  backgroundColor: const Color(0xffb7aaff),
                                  foregroundColor: const Color(0xff161026),
                                ),
                                onPressed: loading
                                    ? null
                                    : () => context.go('/welcome/profile'),
                                child: Text(loading ? ' ' : s.getStarted),
                              ),
                            ),
                          ],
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
    );
  }
}

class _WelcomeWaves extends CustomPainter {
  const _WelcomeWaves();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff0c0d19), Color(0xff171b38), Color(0xff100f22)],
        ).createShader(rect),
    );
    final transform = Matrix4.diagonal3Values(
      size.width,
      size.height,
      1,
    ).storage;
    final band = Path()
      ..moveTo(0, .79)
      ..cubicTo(.26, .71, .48, .79, .69, .66)
      ..cubicTo(.82, .58, .86, .54, 1, .515)
      ..lineTo(1, .79)
      ..cubicTo(.73, .84, .39, .87, 0, .86)
      ..close();
    canvas.drawPath(
      band.transform(transform),
      Paint()
        ..shader =
            const LinearGradient(
              begin: Alignment(.6, -1),
              end: Alignment(.25, 1),
              colors: [Color(0xff9b6dc2), Color(0xff65529d), Color(0xff293c7d)],
            ).createShader(
              Rect.fromLTRB(
                0,
                size.height * .51,
                size.width,
                size.height * .86,
              ),
            ),
    );
    final ribbon = Path()
      ..moveTo(0, .63)
      ..cubicTo(.29, .63, .42, .77, .68, .75)
      ..cubicTo(.81, .75, .91, .71, 1, .68)
      ..lineTo(1, .86)
      ..cubicTo(.7, .86, .48, .76, .25, .765)
      ..cubicTo(.12, .77, .06, .79, 0, .81)
      ..close();
    canvas.drawPath(
      ribbon.transform(transform),
      Paint()
        ..shader =
            const LinearGradient(
              begin: Alignment(-.1, -1),
              end: Alignment(.4, 1),
              colors: [Color(0xff20294e), Color(0xff353874), Color(0xff232749)],
            ).createShader(
              Rect.fromLTRB(
                0,
                size.height * .63,
                size.width,
                size.height * .86,
              ),
            ),
    );
    final foreground = Path()
      ..moveTo(0, .81)
      ..cubicTo(.37, .702, .59, .856, 1, .86)
      ..lineTo(1, 1)
      ..lineTo(0, 1)
      ..close();
    canvas.drawPath(
      foreground.transform(transform),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment(-.65, .52),
          end: Alignment(-.4, .9),
          colors: [Color(0xff354683), Color(0xff1a2149), Color(0xff0d1023)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_WelcomeWaves oldDelegate) => false;
}

class ProfileChoiceScreen extends ConsumerStatefulWidget {
  const ProfileChoiceScreen({super.key});

  @override
  ConsumerState<ProfileChoiceScreen> createState() => _ProfileChoiceState();
}

class _ProfileChoiceState extends ConsumerState<ProfileChoiceScreen> {
  bool busy = false;

  Future<void> openAccount({bool signIn = false}) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await context.push('/cloud', extra: signIn);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> start() async {
    if (busy) return;
    setState(() => busy = true);
    await saveAction(context, ref.read(profilesProvider).start);
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.words, theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    s.chooseProfile,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  s.chooseStorage,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                _ProfileCard(
                  icon: Icons.phone_android_outlined,
                  title: s.localProfile,
                  description: s.storedOnDevice,
                  benefits: [s.worksOffline, s.noAccountNeeded],
                  button: FilledButton.tonal(
                    onPressed: busy ? null : start,
                    child: Text(s.useDevice),
                  ),
                ),
                const SizedBox(height: 12),
                _ProfileCard(
                  icon: Icons.cloud_outlined,
                  title: s.cloudProfile,
                  description: s.cloudBody,
                  benefits: const [],
                  button: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FilledButton.icon(
                        onPressed: busy
                            ? null
                            : () => openAccount(signIn: true),
                        icon: const YandexMark(),
                        label: Text(s.signInYandex),
                      ),
                      TextButton(
                        onPressed: busy ? null : openAccount,
                        child: Text(s.cloudDetails),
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

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.benefits,
    required this.button,
  });
  final IconData icon;
  final String title, description;
  final List<String> benefits;
  final Widget button;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), colors = theme.colorScheme;
    return Card.outlined(
      color: colors.surfaceContainer,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 35, color: colors.primary),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        description,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (benefits.isNotEmpty) const SizedBox(height: 12),
            for (final benefit in benefits)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Icon(Icons.check_rounded, size: 18, color: colors.tertiary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(benefit, style: theme.textTheme.bodyMedium),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 15),
            button,
          ],
        ),
      ),
    );
  }
}
