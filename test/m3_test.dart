import 'package:devflow_academy/core/app_state.dart';
import 'package:devflow_academy/core/providers.dart';
import 'package:devflow_academy/core/storage/token_store.dart';
import 'package:devflow_academy/app.dart';
import 'package:devflow_academy/features/courses/course_models.dart';
import 'package:devflow_academy/features/courses/course_screens.dart';
import 'package:devflow_academy/features/onboarding/welcome_screen.dart';
import 'package:devflow_academy/shared/sharing.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client_test.dart' show FakeAdapter, json200;

import 'package:devflow_academy/core/api/api_client.dart';

Future<ProviderContainer> _container(
  Map<String, Object> prefsValues,
  FakeAdapter a,
) async {
  SharedPreferences.setMockInitialValues(prefsValues);
  final prefs = await SharedPreferences.getInstance();
  final tokens = MemoryTokenStore();
  final c = ProviderContainer(
    overrides: [
      sharedPrefsProvider.overrideWithValue(prefs),
      tokenStoreProvider.overrideWithValue(tokens),
      apiClientProvider.overrideWith(
        (ref) =>
            ApiClient(baseUrl: 'https://x/api/v1', tokens: tokens, adapter: a),
      ),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

Future<void> _end(WidgetTester t) async {
  await t.pumpAndSettle();
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 1));
}

void main() {
  test('share link uses the slug, falling back to the id', () {
    expect(
      Course.fromJson({'id': '1', 'title': 't', 'slug': 'flutter-basics'})
          .shareUrl,
      'https://devflowacademy.com/courses/flutter-basics',
    );
    expect(
      Course.fromJson({'id': '42', 'title': 't', 'slug': ''}).shareUrl,
      'https://devflowacademy.com/courses/42',
    );
  });

  group('welcome', () {
    testWidgets(
      'first launch lands on the welcome screen; Browse sets the flag',
      (t) async {
        final c = await _container(
          {},
          FakeAdapter((_) => json200(<String, Object>{})),
        );
        final router = c.read(routerProvider);
        await t.pumpWidget(
          UncontrolledProviderScope(
            container: c,
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await t.pump();
        expect(find.text('Welcome to Dev Flow Academy'), findsOneWidget);
        await t.tap(find.text('Browse courses'));
        await t.pump();
        expect(c.read(sharedPrefsProvider).getBool(onboardedKey), isTrue);
        expect(router.state.uri.path, '/explore');
        await _end(t);
      },
    );

    testWidgets('once seen, it is not shown again', (t) async {
      final c = await _container({
        onboardedKey: true,
      }, FakeAdapter((_) => json200(<String, Object>{})));
      final router = c.read(routerProvider);
      await t.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await t.pump();
      expect(find.text('Welcome to Dev Flow Academy'), findsNothing);
      expect(router.state.uri.path, '/');
      await _end(t);
    });

    testWidgets('a deep link is never intercepted by the welcome screen', (
      t,
    ) async {
      final c = await _container(
        {},
        FakeAdapter((_) => json200(<String, Object>{})),
      );
      final router = c.read(routerProvider);
      await t.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      router.go('/reset-password?token=abc');
      await t.pumpAndSettle();
      expect(find.text('Welcome to Dev Flow Academy'), findsNothing);
      await _end(t);
    });
  });

  testWidgets('course detail shares the title and public link', (t) async {
    String? shared;
    final a = FakeAdapter(
      (o) => json200({
        'id': '1',
        'title': 'Flutter Basics',
        'slug': 'flutter-basics',
        'price': 0,
      }),
    );
    final c = await _container({onboardedKey: true}, a);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const CourseDetailScreen('flutter-basics'),
        ),
      ],
    );
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: ProviderContainer(
          parent: c,
          overrides: [
            shareTextProvider.overrideWithValue(
              (text, {subject}) async => shared = text,
            ),
          ],
        ),
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Share course'));
    expect(
      shared,
      'Flutter Basics\nhttps://devflowacademy.com/courses/flutter-basics',
    );
  });

  group('paid course button follows the remote flag', () {
    Future<void> pump(WidgetTester t, {required bool inApp}) async {
      final a = FakeAdapter((o) {
        if (o.path.endsWith('/app/config')) {
          return json200({
            'flags': {'razorpayInApp': inApp},
          });
        }
        return json200({
          'id': '1',
          'title': 'Paid',
          'slug': 'paid',
          'price': 999,
        });
      });
      final c = await _container({onboardedKey: true}, a);
      await t.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: MaterialApp.router(
            routerConfig: GoRouter(
              routes: [
                GoRoute(
                  path: '/',
                  builder: (_, _) => const CourseDetailScreen('paid'),
                ),
              ],
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
    }

    testWidgets('flag off: no payment UI, only a link to the website', (
      t,
    ) async {
      await pump(t, inApp: false);
      expect(find.text('Buy on the website'), findsOneWidget);
      expect(find.textContaining('Buy for'), findsNothing);
      expect(find.text('Coupon code (optional)'), findsNothing);
      await _end(t);
    });

    testWidgets('flag on (or endpoint missing): normal in-app purchase', (
      t,
    ) async {
      await pump(t, inApp: true);
      expect(find.textContaining('Buy for'), findsOneWidget);
      expect(find.text('Buy on the website'), findsNothing);
      await _end(t);
    });
  });
}
