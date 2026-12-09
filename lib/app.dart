import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/theme.dart';
import 'features/certificates/certificates.dart';
import 'features/notifications/notification_models.dart';
import 'features/notifications/notification_repository.dart';
import 'features/notifications/notifications_screen.dart';
import 'features/auth/auth_screens.dart';
import 'features/courses/course_screens.dart';
import 'features/learning/player_screens.dart';
import 'features/profile/profile_screen.dart';

final routerProvider = Provider<GoRouter>((ref) => GoRouter(
      // Universal / App Links arrive as web paths such as
      // /courses/{slug}/lessons/{id}; translate them to app routes.
      redirect: (context, state) {
        final path = state.uri.path;
        if (path.startsWith('/courses/')) return routeForActionUrl(path) ?? '/explore';
        return null;
      },
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => AppShell(shell),
          branches: [
            StatefulShellBranch(routes: [
              GoRoute(path: '/', builder: (_, _) => const HomeScreen())
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: '/explore', builder: (_, _) => const ExploreScreen())
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: '/learning', builder: (_, _) => const MyLearningScreen())
            ]),
            StatefulShellBranch(routes: [
              GoRoute(
                  path: '/notifications',
                  builder: (_, _) => const NotificationsScreen())
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen())
            ]),
          ],
        ),
        GoRoute(path: '/certificates', builder: (_, _) => const CertificatesScreen()),
        GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
        GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
        GoRoute(path: '/forgot', builder: (_, _) => const ForgotPasswordScreen()),
        GoRoute(
            path: '/course/:id/learn',
            builder: (_, s) => OutlineScreen(s.pathParameters['id']!)),
        GoRoute(
            path: '/lesson/:id',
            builder: (_, s) => LessonScreen(s.pathParameters['id']!,
                courseId: s.uri.queryParameters['course'])),
        GoRoute(
            path: '/course/:key',
            builder: (_, s) => CourseDetailScreen(s.pathParameters['key']!)),
      ],
    ));

class DevFlowApp extends ConsumerWidget {
  const DevFlowApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
        title: 'Dev Flow Academy',
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: ThemeMode.system,
        routerConfig: ref.watch(routerProvider),
      );
}

/// Bottom navigation with the unread badge. The notification socket only
/// accepts the web cookie, so the badge refreshes on app resume and every
/// few minutes instead of live.
class AppShell extends ConsumerStatefulWidget {
  const AppShell(this.shell, {super.key});
  final StatefulNavigationShell shell;
  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell>
    with WidgetsBindingObserver {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(
        const Duration(minutes: 3), (_) => ref.invalidate(unreadCountProvider));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) ref.invalidate(unreadCountProvider);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final unread = ref.watch(unreadCountProvider).value ?? 0;
    final shell = widget.shell;
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (i) =>
            shell.goBranch(i, initialLocation: i == shell.currentIndex),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          const NavigationDestination(icon: Icon(Icons.search), label: 'Explore'),
          const NavigationDestination(
              icon: Icon(Icons.school_outlined), label: 'Learning'),
          NavigationDestination(
              icon: Badge(
                  isLabelVisible: unread > 0,
                  label: Text(unread > 99 ? '99+' : '$unread'),
                  child: const Icon(Icons.notifications_none)),
              label: 'Alerts'),
          const NavigationDestination(
              icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
    );
  }
}
