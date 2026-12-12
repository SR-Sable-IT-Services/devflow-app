import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/app_state.dart';
import 'core/config.dart';
import 'core/theme.dart';
import 'l10n/l10n.dart';
import 'shared/layout.dart';
import 'shared/nav.dart';
import 'shared/validators.dart';
import 'features/certificates/certificate_viewer.dart';
import 'features/certificates/certificates.dart';
import 'features/courses/saved_screen.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/notifications/notification_models.dart';
import 'features/notifications/notification_repository.dart';
import 'features/notifications/notifications_screen.dart';
import 'features/auth/auth_screens.dart';
import 'features/courses/course_screens.dart';
import 'features/learning/player_screens.dart';
import 'features/profile/account_screens.dart';
import 'features/config/remote_config.dart';
import 'features/learning/course_complete_screen.dart';
import 'features/auth/auth_controller.dart';
import 'features/certificates/verify_screen.dart';
import 'features/courses/course_repository.dart';
import 'features/onboarding/welcome_screen.dart';
import 'features/learning/learning_repository.dart';
import 'features/payments/pending_payment.dart';
import 'features/profile/profile_screen.dart';
import 'features/profile/settings_screen.dart';

final routerProvider = Provider<GoRouter>(
  (ref) => GoRouter(
    // Universal / App Links arrive as web paths such as
    // /courses/{slug}/lessons/{id}; translate them to app routes.
    redirect: (context, state) {
      final path = state.uri.path;
      // First launch only; deep links and other routes are never intercepted.
      // Skipped when already signed in (they obviously know the app).
      if (path == '/' &&
          ref.read(authProvider).value == null &&
          !(ref.read(sharedPrefsProvider).getBool(onboardedKey) ?? false)) {
        return '/welcome';
      }
      if (path.startsWith('/courses/')) {
        return routeForActionUrl(path) ?? '/explore';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/course/:id/complete',
        builder: (_, s) => CourseCompleteScreen(s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/verify',
        builder: (_, _) => const VerifyCertificateScreen(),
        routes: [
          GoRoute(
            path: ':number',
            builder: (_, s) =>
                VerifyCertificateScreen(number: s.pathParameters['number']),
          ),
        ],
      ),
      GoRoute(path: '/welcome', builder: (_, _) => const WelcomeScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: '/', builder: (_, _) => const HomeScreen())],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/explore',
                builder: (_, _) => const ExploreScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/learning',
                builder: (_, _) => const MyLearningScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/notifications',
                builder: (_, _) => const NotificationsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (_, _) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/certificate/:number',
        builder: (_, s) => CertificateViewerScreen(s.pathParameters['number']!),
      ),
      GoRoute(path: '/dashboard', builder: (_, _) => const DashboardScreen()),
      GoRoute(path: '/saved', builder: (_, _) => const SavedCoursesScreen()),
      GoRoute(
        path: '/certificates',
        builder: (_, _) => const CertificatesScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (_, s) => LoginScreen(from: s.uri.queryParameters['from']),
      ),
      GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
      GoRoute(
        path: '/profile/edit',
        builder: (_, _) => const EditProfileScreen(),
      ),
      GoRoute(
        path: '/profile/password',
        builder: (_, _) => const ChangePasswordScreen(),
      ),
      GoRoute(
        path: '/reset-password',
        builder: (_, s) => ResetPasswordScreen(
          token: parseResetToken(s.uri.queryParameters['token'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/register',
        builder: (_, s) => RegisterScreen(from: s.uri.queryParameters['from']),
      ),
      GoRoute(path: '/forgot', builder: (_, _) => const ForgotPasswordScreen()),
      GoRoute(
        path: '/course/:id/learn',
        builder: (_, s) => OutlineScreen(s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/lesson/:id',
        builder: (_, s) => LessonScreen(
          s.pathParameters['id']!,
          courseId: s.uri.queryParameters['course'],
        ),
      ),
      GoRoute(
        path: '/course/:key',
        builder: (_, s) => CourseDetailScreen(s.pathParameters['key']!),
      ),
    ],
  ),
);

class DevFlowApp extends ConsumerWidget {
  const DevFlowApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    theme: buildTheme(Brightness.light),
    darkTheme: buildTheme(Brightness.dark),
    themeMode: ref.watch(themeModeProvider),
    locale: ref.watch(localeProvider),
    supportedLocales: LocaleNotifier.supported,
    localizationsDelegates: const [
      AppL10n.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    onGenerateTitle: (context) => context.l10n.appName,
    routerConfig: ref.watch(routerProvider),
    // A corner ribbon on non-production builds so nobody mistakes a dev
    // build for the real thing.
    builder: (context, child) {
      if (child == null) return const SizedBox.shrink();
      final gated = AppGate(child: ReadableWidth(child: child));
      return AppConfig.isProd
          ? gated
          : Banner(
              message: AppConfig.env.toUpperCase(),
              location: BannerLocation.topEnd,
              child: gated,
            );
    },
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
    WidgetsBinding.instance.addPostFrameCallback((_) => _recoverPayments());
    _timer = Timer.periodic(
      const Duration(minutes: 3),
      (_) => ref.invalidate(unreadCountProvider),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(unreadCountProvider);
      _recoverPayments();
    }
  }

  /// Finishes enrolment for a payment that was taken but not yet confirmed
  /// (app killed or offline during checkout). Safe to repeat: verify is
  /// idempotent on the server.
  Future<void> _recoverPayments() async {
    if (ref.read(authProvider).value == null) return;
    final done = await ref.read(paymentRecoveryProvider).run();
    if (done.isEmpty || !mounted) return;
    ref.invalidate(myEnrollmentsProvider);
    ref.invalidate(continueLearningProvider);
    for (final id in done) {
      ref.invalidate(enrollmentProvider(id));
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.l10n.paymentConfirmed)));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(sessionExpiredNoticeProvider, (_, expired) {
      if (!expired) return;
      ref.read(sessionExpiredNoticeProvider.notifier).state = false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.sessionExpired),
          action: SnackBarAction(
            label: context.l10n.signIn,
            onPressed: () => goToLogin(context),
          ),
        ),
      );
    });
    final unread = ref.watch(unreadCountProvider).value ?? 0;
    final shell = widget.shell;
    final bell = Badge(
      isLabelVisible: unread > 0,
      label: Text(unread > 99 ? '99+' : '$unread'),
      child: const Icon(Icons.notifications_none),
    );
    void select(int i) =>
        shell.goBranch(i, initialLocation: i == shell.currentIndex);
    final l = context.l10n;
    final items = <(Widget, String)>[
      (const Icon(Icons.home_outlined), l.navHome),
      (const Icon(Icons.search), l.navExplore),
      (const Icon(Icons.school_outlined), l.navLearning),
      (bell, l.navAlerts),
      (const Icon(Icons.person_outline), l.navProfile),
    ];
    // Tablets and landscape: a side rail instead of a bottom bar.
    if (MediaQuery.sizeOf(context).width >= wideLayoutWidth) {
      return Scaffold(
        body: Row(
          children: [
            SafeArea(
              child: NavigationRail(
                selectedIndex: shell.currentIndex,
                onDestinationSelected: select,
                labelType: NavigationRailLabelType.all,
                destinations: [
                  for (final (icon, label) in items)
                    NavigationRailDestination(icon: icon, label: Text(label)),
                ],
              ),
            ),
            const VerticalDivider(width: 1),
            Expanded(child: shell),
          ],
        ),
      );
    }
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: select,
        destinations: [
          for (final (icon, label) in items)
            NavigationDestination(icon: icon, label: label),
        ],
      ),
    );
  }
}
