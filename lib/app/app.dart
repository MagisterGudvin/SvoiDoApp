import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/features/home/home.dart';
import 'package:svoido/features/onboarding/welcome.dart';
import 'package:svoido/features/profile/profile.dart';
import 'package:svoido/features/settings/settings.dart';
import 'package:svoido/features/tasks/details.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:svoido/features/tasks/task_list.dart';
import 'package:svoido/l10n/strings.dart';

final _routerProvider = Provider.autoDispose.family<GoRouter, bool>((
  ref,
  ready,
) {
  final router = GoRouter(
    initialLocation: ready ? '/' : '/welcome',
    redirect: (_, state) {
      if (!ready && !['/welcome', '/cloud'].contains(state.uri.path)) {
        return '/welcome';
      }
      if (ready && state.uri.path == '/welcome') return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
      GoRoute(path: '/welcome', builder: (_, _) => const WelcomeScreen()),
      GoRoute(path: '/cloud', builder: (_, _) => const CloudInfoScreen()),
      GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
      GoRoute(
        path: '/view/:scope',
        builder: (_, state) {
          final scope = TaskScope.values
              .asNameMap()[state.pathParameters['scope']];
          if (scope == null || scope == TaskScope.list) {
            return const _MissingRoute();
          }
          return TaskListScreen(scope: scope, key: ValueKey(scope));
        },
      ),
      GoRoute(
        path: '/list/:id',
        builder: (_, state) => TaskListScreen(
          scope: TaskScope.list,
          listId: state.pathParameters['id'],
          key: ValueKey(state.pathParameters['id']),
        ),
      ),
      GoRoute(
        path: '/task/:id',
        builder: (_, state) => TaskDetailsScreen(state.pathParameters['id']!),
      ),
    ],
    errorBuilder: (_, _) => const _MissingRoute(),
  );
  ref.onDispose(router.dispose);
  return router;
});

class _MissingRoute extends StatelessWidget {
  const _MissingRoute();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: Center(child: Text(context.words.notFound)),
  );
}

class SvoiDoApp extends ConsumerWidget {
  const SvoiDoApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(profileProvider);
    if (!session.hasValue) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        localizationsDelegates: Strings.localizationsDelegates,
        supportedLocales: Strings.supportedLocales,
        home: Builder(
          builder: (c) => Scaffold(
            body: SafeArea(
              child: Center(
                child: session.hasError
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(c.words.storageError),
                          TextButton(
                            onPressed: () => ref.invalidate(profileProvider),
                            child: Text(c.words.retry),
                          ),
                        ],
                      )
                    : const CircularProgressIndicator(),
              ),
            ),
          ),
        ),
      );
    }
    final profile = session.asData?.value;
    final language = profile?.language ?? AppLanguage.system;
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => context.words.appTitle,
      localizationsDelegates: Strings.localizationsDelegates,
      supportedLocales: Strings.supportedLocales,
      locale: language == AppLanguage.system ? null : Locale(language.name),
      theme: SvoiDoDesign.theme(Brightness.light),
      darkTheme: SvoiDoDesign.theme(
        Brightness.dark,
        amoled: profile?.theme == DisplayTheme.amoled,
      ),
      themeMode: SvoiDoDesign.mode(profile?.theme),
      routerConfig: ref.watch(_routerProvider(profile != null)),
    );
  }
}
