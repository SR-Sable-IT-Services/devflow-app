import 'package:devflow_academy/core/api/api_client.dart';
import 'package:devflow_academy/core/app_state.dart';
import 'package:devflow_academy/core/providers.dart';
import 'package:devflow_academy/core/storage/token_store.dart';
import 'package:devflow_academy/core/theme.dart';
import 'package:devflow_academy/features/auth/auth_screens.dart';
import 'package:devflow_academy/features/certificates/verify_screen.dart';
import 'package:devflow_academy/features/learning/course_complete_screen.dart';
import 'package:devflow_academy/features/onboarding/welcome_screen.dart';
import 'package:devflow_academy/features/profile/account_screens.dart';
import 'package:devflow_academy/features/profile/settings_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client_test.dart' show FakeAdapter, json200;

void main() {
  final screens = <String, Widget Function()>{
    'welcome': () => const WelcomeScreen(),
    'login': () => const LoginScreen(),
    'register': () => const RegisterScreen(),
    'forgot password': () => const ForgotPasswordScreen(),
    'edit profile': () => const EditProfileScreen(),
    'change password': () => const ChangePasswordScreen(),
    'reset password': () => const ResetPasswordScreen(),
    'settings': () => const SettingsScreen(),
    'verify certificate': () => const VerifyCertificateScreen(),
    'course complete': () => const CourseCompleteScreen('c1'),
  };

  for (final dark in [false, true]) {
    for (final e in screens.entries) {
      testWidgets(
        '${e.key} (${dark ? 'dark' : 'light'}) meets a11y guidelines',
        (t) async {
          SharedPreferences.setMockInitialValues({});
          final prefs = await SharedPreferences.getInstance();
          final tokens = MemoryTokenStore();
          final handle = t.ensureSemantics();
          await t.pumpWidget(
            ProviderScope(
              overrides: [
                sharedPrefsProvider.overrideWithValue(prefs),
                tokenStoreProvider.overrideWithValue(tokens),
                apiClientProvider.overrideWith(
                  (ref) => ApiClient(
                    baseUrl: 'https://x/api/v1',
                    tokens: tokens,
                    adapter: FakeAdapter((_) => json200(<String, Object>{})),
                  ),
                ),
              ],
              child: MaterialApp.router(
                theme: buildTheme(Brightness.light),
                darkTheme: buildTheme(Brightness.dark),
                themeMode: dark ? ThemeMode.dark : ThemeMode.light,
                routerConfig: GoRouter(
                  routes: [GoRoute(path: '/', builder: (_, _) => e.value())],
                ),
              ),
            ),
          );
          await t.pumpAndSettle();
          await expectLater(t, meetsGuideline(androidTapTargetGuideline));
          await expectLater(t, meetsGuideline(iOSTapTargetGuideline));
          await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(t, meetsGuideline(textContrastGuideline));
          handle.dispose();
        },
      );
    }
  }
}
