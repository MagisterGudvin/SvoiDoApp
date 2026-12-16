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
      value: Theme.of(context).brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        body: SafeArea(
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
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -1.6,
                                ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            s.tagline,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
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
    );
  }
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
    return Card(
      shape: const RoundedRectangleBorder(
        borderRadius: SvoiDoDesign.controlRadius,
      ),
      elevation: 0,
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
