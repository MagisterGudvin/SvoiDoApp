import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/app/providers.dart';

class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});
  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeState();
}

class _WelcomeState extends ConsumerState<WelcomeScreen> {
  bool busy = false;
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
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 510),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(24),
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: BrandMark(),
                ),
                const SizedBox(height: 24),
                Text(
                  s.appTitle,
                  style: theme.textTheme.displayMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(s.tagline, style: theme.textTheme.titleLarge),
                const SizedBox(height: 40),
                Text(s.chooseStorage, style: theme.textTheme.titleMedium),
                const SizedBox(height: 12),
                _Choice(
                  icon: Icons.phone_android_outlined,
                  title: s.deviceTitle,
                  body: s.deviceBody,
                  onTap: busy ? null : start,
                ),
                const SizedBox(height: 10),
                _Choice(
                  icon: Icons.cloud_outlined,
                  title: s.cloudTitle,
                  body: s.cloudBody,
                  onTap: busy ? null : () => context.push('/cloud'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.icon,
    required this.title,
    required this.body,
    required this.onTap,
  });
  final IconData icon;
  final String title, body;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Card.outlined(
    margin: EdgeInsets.zero,
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(body),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    ),
  );
}

class CloudInfoScreen extends ConsumerWidget {
  const CloudInfoScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.words;
    return Scaffold(
      appBar: AppBar(title: Text(s.cloudTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(s.cloudMessage, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 24),
            if (ref.watch(profileProvider).asData?.value == null)
              FilledButton(
                onPressed: () async {
                  final ok = await saveAction(
                    context,
                    ref.read(profilesProvider).start,
                  );
                  if (ok && context.mounted) context.go('/');
                },
                child: Text(s.useDevice),
              )
            else
              OutlinedButton(
                onPressed: () => context.pop(),
                child: Text(s.back),
              ),
          ],
        ),
      ),
    );
  }
}
