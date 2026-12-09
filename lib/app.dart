import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/theme.dart';
import 'features/auth/auth_screens.dart';
import 'features/courses/course_screens.dart';
import 'features/learning/player_screens.dart';
import 'features/profile/profile_screen.dart';

final routerProvider = Provider<GoRouter>((ref) => GoRouter(
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => Scaffold(
            body: shell,
            bottomNavigationBar: NavigationBar(
              selectedIndex: shell.currentIndex,
              onDestinationSelected: (i) =>
                  shell.goBranch(i, initialLocation: i == shell.currentIndex),
              destinations: const [
                NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
                NavigationDestination(icon: Icon(Icons.search), label: 'Explore'),
                NavigationDestination(
                    icon: Icon(Icons.school_outlined), label: 'My learning'),
                NavigationDestination(
                    icon: Icon(Icons.person_outline), label: 'Profile'),
              ],
            ),
          ),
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
              GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen())
            ]),
          ],
        ),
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
