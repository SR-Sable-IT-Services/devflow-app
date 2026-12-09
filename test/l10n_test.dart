import 'dart:convert';
import 'dart:io';

import 'package:devflow_academy/app.dart';
import 'package:devflow_academy/core/api/api_client.dart';
import 'package:devflow_academy/core/api/api_exception.dart';
import 'package:devflow_academy/shared/states.dart';
import 'package:devflow_academy/shared/widgets.dart';
import 'package:devflow_academy/core/app_state.dart';
import 'package:devflow_academy/core/providers.dart';
import 'package:devflow_academy/core/storage/token_store.dart';
import 'package:devflow_academy/features/auth/auth_screens.dart';
import 'package:devflow_academy/features/onboarding/welcome_screen.dart';
import 'package:devflow_academy/l10n/l10n.dart';
import 'package:devflow_academy/shared/validators.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client_test.dart' show FakeAdapter, json200;

Map<String, dynamic> _arb(String lang) =>
    jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync())
        as Map<String, dynamic>;

Set<String> _keys(Map<String, dynamic> m) =>
    m.keys.where((k) => !k.startsWith('@')).toSet();

Set<String> _placeholders(String s) =>
    RegExp(r'\{(\w+)\}').allMatches(s).map((m) => m[1]!).toSet();

Future<ProviderContainer> _container(Map<String, Object> prefsValues) async {
  SharedPreferences.setMockInitialValues(prefsValues);
  final prefs = await SharedPreferences.getInstance();
  final tokens = MemoryTokenStore();
  final c = ProviderContainer(
    overrides: [
      sharedPrefsProvider.overrideWithValue(prefs),
      tokenStoreProvider.overrideWithValue(tokens),
      apiClientProvider.overrideWith(
        (ref) => ApiClient(
          baseUrl: 'https://x/api/v1',
          tokens: tokens,
          adapter: FakeAdapter((_) => json200(<Object>[])),
        ),
      ),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

Future<void> _end(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 1));
}

void main() {
  group('string files', () {
    final en = _arb('en'), hi = _arb('hi');

    test('Hindi has every English key and nothing extra', () {
      expect(_keys(hi), _keys(en));
    });

    test('no empty strings', () {
      for (final m in [en, hi]) {
        for (final k in _keys(m)) {
          expect((m[k] as String).trim(), isNotEmpty, reason: k);
        }
      }
    });

    test('placeholders ({count}) are the same in both languages', () {
      for (final k in _keys(en)) {
        expect(
          _placeholders(hi[k] as String),
          _placeholders(en[k] as String),
          reason: k,
        );
      }
    });

    test('Hindi is actually translated (not copied) for UI text', () {
      const sameOnPurpose = {'appName', 'languageEnglish', 'languageHindi'};
      final copied = [
        for (final k in _keys(en))
          if (!sameOnPurpose.contains(k) && en[k] == hi[k]) k,
      ];
      expect(copied, isEmpty);
    });
  });

  group('validators speak the learner\'s language', () {
    test('English by default, Hindi when given', () {
      final hi = lookupAppL10n(const Locale('hi'));
      expect(Validators.email('x'), 'Enter a valid email');
      expect(Validators.email('x', hi), 'मान्य ईमेल दर्ज करें');
      expect(Validators.name('A'), 'Use at least 2 characters');
      expect(Validators.name('A', hi), 'कम से कम 2 अक्षर रखें');
      expect(
        Validators.newPassword('x' * 101, hi),
        '100 या उससे कम अक्षर रखें',
      );
      expect(
        Validators.matches(() => 'a', null, hi)('b'),
        'पासवर्ड मेल नहीं खाते',
      );
    });
  });

  group('language choice', () {
    test(
      'is saved, restored, and cleared back to the phone language',
      () async {
        final c = await _container({});
        expect(c.read(localeProvider), isNull);
        await c.read(localeProvider.notifier).set(const Locale('hi'));
        expect(c.read(sharedPrefsProvider).getString('locale'), 'hi');
        await c.read(localeProvider.notifier).set(null);
        expect(c.read(sharedPrefsProvider).getString('locale'), isNull);
      },
    );

    test('a saved language the app does not have is ignored', () async {
      expect((await _container({'locale': 'fr'})).read(localeProvider), isNull);
      expect(
        (await _container({'locale': 'hi'})).read(localeProvider),
        const Locale('hi'),
      );
    });
  });

  group('in the app', () {
    Future<ProviderContainer> pumpApp(
      WidgetTester t,
      Map<String, Object> prefs,
    ) async {
      final c = await _container({onboardedKey: true, ...prefs});
      await t.pumpWidget(
        UncontrolledProviderScope(container: c, child: const DevFlowApp()),
      );
      await t.pumpAndSettle();
      return c;
    }

    testWidgets('English is the default', (t) async {
      await pumpApp(t, {});
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('होम'), findsNothing);
      await _end(t);
    });

    testWidgets('a saved Hindi choice translates the navigation', (t) async {
      await pumpApp(t, {'locale': 'hi'});
      expect(find.text('होम'), findsOneWidget);
      expect(find.text('खोजें'), findsOneWidget);
      expect(find.text('Home'), findsNothing);
      await _end(t);
    });

    testWidgets('changing the language in Settings applies immediately', (
      t,
    ) async {
      final c = await pumpApp(t, {});
      c.read(routerProvider).go('/settings');
      await t.pumpAndSettle();
      await t.tap(find.text('Language'));
      await t.pumpAndSettle();
      await t.tap(find.text('हिन्दी'));
      await t.pumpAndSettle();
      expect(c.read(sharedPrefsProvider).getString('locale'), 'hi');
      expect(find.text('सेटिंग'), findsOneWidget); // app bar title
      expect(find.text('भाषा'), findsOneWidget);
      await _end(t);
    });

    testWidgets('dismissing the language dialog changes nothing', (t) async {
      final c = await pumpApp(t, {'locale': 'hi'});
      c.read(routerProvider).go('/settings');
      await t.pumpAndSettle();
      await t.tap(find.text('भाषा'));
      await t.pumpAndSettle();
      await t.tapAt(const Offset(2, 2)); // outside the dialog
      await t.pumpAndSettle();
      expect(c.read(localeProvider), const Locale('hi'));
      await _end(t);
    });
  });

  group('Hindi layouts hold at large text', () {
    for (final entry in {
      'welcome': () => const WelcomeScreen(),
      'sign in': () => const LoginScreen(),
      'create account': () => const RegisterScreen(),
      'reset password': () => const ForgotPasswordScreen(),
    }.entries) {
      testWidgets('${entry.key} at 200% text', (t) async {
        final c = await _container({});
        t.view.physicalSize = const Size(360, 740);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(
          UncontrolledProviderScope(
            container: c,
            child: MaterialApp.router(
              locale: const Locale('hi'),
              supportedLocales: const [Locale('en'), Locale('hi')],
              localizationsDelegates: const [
                AppL10n.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: const TextScaler.linear(2)),
                child: child!,
              ),
              routerConfig: GoRouter(
                routes: [GoRoute(path: '/', builder: (_, _) => entry.value())],
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        await _end(t);
      });
    }
  });

  group('error messages', () {
    final hi = lookupAppL10n(const Locale('hi'));

    test(
      'messages the app wrote are translated; server text is not touched',
      () {
        expect(
          errorText(ApiException('x', kind: ApiErrorKind.offline)),
          'No connection. Check your internet and try again.',
        );
        expect(
          errorText(ApiException('x', kind: ApiErrorKind.badCredentials)),
          'Email or password is incorrect.',
        );
        expect(
          errorText(Exception('boom')),
          'Something went wrong. Please try again.',
        );
        // The server's own message is shown exactly as received.
        expect(
          errorText(ApiException('Reset token has expired.', statusCode: 400)),
          'Reset token has expired.',
        );
        expect(hi.errorOffline, isNot(contains('No connection')));
      },
    );

    testWidgets('an offline error screen is Hindi, with the right icon', (
      t,
    ) async {
      await t.pumpWidget(
        MaterialApp(
          locale: const Locale('hi'),
          supportedLocales: const [Locale('en'), Locale('hi')],
          localizationsDelegates: const [
            AppL10n.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(
            body: ErrorState(
              ApiException('No connection', kind: ApiErrorKind.offline),
              onRetry: () {},
            ),
          ),
        ),
      );
      expect(find.text(hi.errorOffline), findsOneWidget);
      expect(find.text(hi.tryAgain), findsOneWidget);
      expect(find.byIcon(Icons.wifi_off), findsOneWidget);
    });
  });

  test('no hard-coded English is left in screens', () {
    // Screens and widgets must take their words from context.l10n. The
    // services (repositories, api client) keep English `message`s for logs and
    // tests; those carry an ApiErrorKind and are translated by errorText().
    final files = [
      for (final f in Directory('lib').listSync(recursive: true))
        if (f is File &&
            f.path.endsWith('.dart') &&
            !f.path.contains('lib/l10n/') &&
            RegExp(
              r'(_screens?|certificates|course_card|content_blocks|remote_config|states|widgets|player_screens|app)\.dart$',
            ).hasMatch(f.path))
          f,
    ];
    expect(files, isNotEmpty);
    final literal = RegExp(
      r"(Text\((const )?'[A-Za-z]|(label|labelText|helperText|tooltip|message|actionLabel|hintText|title): *'[A-Za-z]|^\s+'[A-Z][a-z][^']{3,}'[,)])",
      multiLine: true,
    );
    final offenders = [
      for (final f in files)
        for (final m in literal.allMatches(f.readAsStringSync()))
          // Messages inside ApiException(...) carry a kind and are translated
          // by errorText().
          if (!f
              .readAsStringSync()
              .substring((m.start - 40).clamp(0, m.start), m.start)
              .contains('ApiException('))
            '${f.path}: ${m[0]!.trim()}',
    ];
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });
}
