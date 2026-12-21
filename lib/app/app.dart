import 'package:svoido/features/home/tab_preferences.dart';
import 'package:svoido/features/home/smart_tabs.dart';
import 'package:svoido/features/settings/panel_settings.dart';
import 'package:svoido/features/tasks/focus.dart';
import 'package:svoido/features/files/file_ui.dart';
import 'package:svoido/features/home/navigation.dart';
import 'package:svoido/features/profile/yandex_screen.dart';
import 'package:svoido/app/reading.dart';
import 'package:svoido/features/tasks/reminder_host.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/app/providers.dart';
import 'package:svoido/features/home/home.dart';
import 'package:svoido/features/onboarding/welcome.dart';
import 'package:svoido/features/profile/profile.dart';
import 'package:svoido/features/settings/settings.dart';
import 'package:svoido/features/settings/appearance_screen.dart';
import 'package:svoido/features/settings/appearance_store.dart';
import 'package:svoido/features/tasks/details.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:svoido/features/tasks/task_list.dart';
import 'package:svoido/l10n/strings.dart';

final _routerProvider = Provider.autoDispose.family<GoRouter, bool>((
  ref,
  ready,
) {
  final workspace = GlobalKey<WorkspaceTabsState>();
  final tasks = GlobalKey<SmartTabsState>();
  late final GoRouter router;
  void selectTab(int index) {
    FocusManager.instance.primaryFocus?.unfocus();
    workspace.currentState?.select(index);
    router.go('/');
  }

  router = GoRouter(
    initialLocation: ready ? '/' : '/welcome',
    redirect: (_, state) {
      if (!ready &&
          ![
            '/welcome',
            '/privacy',
            '/welcome/profile',
            '/cloud',
          ].contains(state.uri.path)) {
        return '/welcome';
      }
      if (ready && state.uri.path.startsWith('/welcome')) return '/';
      return null;
    },
    routes: [
      GoRoute(
        path: '/panel/:id',
        builder: (_, state) => PanelSettings(state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/',
        builder: (_, _) => WorkspaceTabs(
          key: workspace,
          pages: [
            _ActiveTaskTheme(
              child: SmartTabs(
                key: tasks,
                onManage: () => workspace.currentState?.select(1),
                page: (scope, id, key, memory) => _StyledTasks(
                  scope,
                  listId: id,
                  dashboard: true,
                  viewKey: key,
                  memory: memory,
                ),
              ),
            ),
            HomeScreen(
              onCreated: (id) {
                tasks.currentState?.selectCreated(id);
                workspace.currentState?.select(0);
              },
            ),
            const _StyledTasks(TaskScope.planned),
            const SettingsScreen(),
          ],
        ),
      ),
      GoRoute(
        path: '/welcome',
        builder: (_, _) => const WelcomeScreen(),
        routes: [
          GoRoute(
            path: 'profile',
            builder: (_, _) => const ProfileChoiceScreen(),
          ),
        ],
      ),
      GoRoute(path: '/appearance', builder: (_, _) => const AppearanceScreen()),
      GoRoute(path: '/privacy', builder: (_, _) => const PrivacyScreen()),
      GoRoute(
        path: '/cloud',
        builder: (_, state) => CloudInfoScreen(
          signIn: state.extra == true,
          onSelect: ready ? selectTab : null,
        ),
      ),
      GoRoute(
        path: '/transfer',
        builder: (_, _) => TransferScreen(onSelect: selectTab),
      ),
      GoRoute(
        path: '/settings',
        builder: (_, _) => WorkspaceFrame(
          current: 3,
          onSelect: selectTab,
          child: const SettingsScreen(),
        ),
      ),
      GoRoute(
        path: '/view/:scope',
        builder: (_, state) {
          final scope = TaskScope.values
              .asNameMap()[state.pathParameters['scope']];
          if (scope == null || scope == TaskScope.list) {
            return const _MissingRoute();
          }
          return _StyledTasks(
            scope,
            onSelect: selectTab,
            compose:
                (scope == TaskScope.day || scope == TaskScope.inbox) &&
                state.uri.queryParameters['add'] == '1',
          );
        },
        routes: [
          GoRoute(
            path: 'appearance',
            builder: (_, state) => AppearanceScreen(
              listId: 'view/${state.pathParameters['scope']}',
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/list/:id',
        builder: (_, state) => _StyledTasks(
          TaskScope.list,
          compose: state.uri.queryParameters['add'] == '1',
          onSelect: selectTab,
          listId: state.pathParameters['id']!,
        ),
        routes: [
          GoRoute(
            path: 'appearance',
            builder: (_, state) =>
                AppearanceScreen(listId: state.pathParameters['id']),
          ),
        ],
      ),
      GoRoute(
        path: '/focus/:id',
        builder: (_, state) => FocusScreen(state.pathParameters['id']!),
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

({ThemeData theme, int opacity}) _taskPresentation(
  BuildContext context,
  WidgetRef ref,
  String id,
) {
  final app = Theme.of(context);
  final light = app.brightness == Brightness.light;
  // Wallpaper owns the full style. Rebuild the task screen only when the
  // visible palette or opacity changes, including on first local read.
  palette(AppearanceStyle value) {
    final selected = value.forLight(light);
    return (
      accent: selected.accent,
      rgb: selected.rgb,
      opacity: selected.opacity,
    );
  }

  final global = ref.watch(
    appearanceProvider(null).select(
      (result) => palette(result.asData?.value ?? const AppearanceStyle()),
    ),
  );
  final style = ref.watch(
    appearanceProvider(id).select((result) {
      final own = result.asData?.value;
      return own == null ? global : palette(own);
    }),
  );
  final amoled =
      ref.watch(profileProvider).asData?.value?.theme == DisplayTheme.amoled;
  return (
    opacity: style.opacity,
    theme: global.accent == style.accent && global.rgb == style.rgb
        ? app
        : SvoiDoDesign.theme(
            app.brightness,
            accent: style.accent,
            rgb: style.rgb,
            amoled: amoled,
          ),
  );
}

class _ActiveTaskTheme extends ConsumerWidget {
  const _ActiveTaskTheme({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(tabsProvider.select((p) => p?.last)) ?? allTab;
    return Theme(data: _taskPresentation(context, ref, id).theme, child: child);
  }
}

class _StyledTasks extends ConsumerWidget {
  const _StyledTasks(
    this.scope, {
    this.onSelect,
    this.listId,
    this.compose = false,
    this.dashboard = false,
    this.viewKey,
    this.memory,
  });
  final ValueChanged<int>? onSelect;
  final bool compose, dashboard;
  final GlobalKey<TaskViewState>? viewKey;
  final TaskViewMemory? memory;
  final TaskScope scope;
  final String? listId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = listId ?? 'view/${scope.name}';
    final style = _taskPresentation(context, ref, id);
    final tasks = TaskListScreen(
      cardOpacity: style.opacity,
      compose: compose,
      dashboard: dashboard,
      scope: scope,
      listId: listId,
      key: viewKey ?? ValueKey(id),
      memory: memory,
    );
    return Theme(
      data: style.theme,
      child: onSelect == null
          ? tasks
          : WorkspaceFrame(
              current: switch (scope) {
                TaskScope.day => 0,
                TaskScope.planned => 2,
                _ => 1,
              },
              onSelect: onSelect!,
              appearanceId: id,
              inlineInput: scope == TaskScope.search,
              child: tasks,
            ),
    );
  }
}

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
    // Both local reads can start in one frame. Keep the splash until both resolve.
    final appearance = ref.watch(appearanceProvider(null));
    if (!session.hasValue || (!appearance.hasValue && appearance.isLoading)) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: SvoiDoDesign.theme(Brightness.dark),
        localizationsDelegates: const [
          Strings.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: Strings.supportedLocales,
        home: Builder(
          builder: (c) => !session.hasError
              ? const WelcomeScreen(loading: true)
              : Scaffold(
                  body: SafeArea(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(c.words.storageError),
                          TextButton(
                            onPressed: () => ref.invalidate(profileProvider),
                            child: Text(c.words.retry),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      );
    }
    final profile = session.asData?.value;
    final style = appearance.asData?.value ?? const AppearanceStyle();
    final language = profile?.language ?? AppLanguage.system;
    final router = ref.watch(_routerProvider(profile != null));
    final mode = SvoiDoDesign.mode(profile?.theme);
    return MaterialApp.router(
      themeAnimationDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : SvoiDoDesign.motion,
      themeAnimationCurve: SvoiDoDesign.easing,
      builder: (context, child) => profile == null
          ? child!
          : ReadingLayout.apply(
              percent: style.percent,
              spacing: style.spacing,
              child: ReminderHost(router: router, child: child!),
            ),
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => context.words.appTitle,
      localizationsDelegates: const [
        Strings.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: Strings.supportedLocales,
      locale: language == AppLanguage.system ? null : Locale(language.name),
      theme: mode == ThemeMode.dark
          ? null
          : SvoiDoDesign.theme(
              Brightness.light,
              accent: style.forLight(true).accent,
              rgb: style.forLight(true).rgb,
            ),
      darkTheme: mode == ThemeMode.light
          ? null
          : SvoiDoDesign.theme(
              Brightness.dark,
              accent: style.accent,
              rgb: style.rgb,
              amoled: profile?.theme == DisplayTheme.amoled,
            ),
      themeMode: mode,
      routerConfig: router,
    );
  }
}
