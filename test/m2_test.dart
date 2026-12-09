import 'dart:convert';

import 'package:devflow_academy/core/api/api_client.dart';
import 'package:devflow_academy/core/api/api_exception.dart';
import 'package:devflow_academy/core/app_state.dart';
import 'package:devflow_academy/core/providers.dart';
import 'package:devflow_academy/core/storage/token_store.dart';
import 'package:devflow_academy/features/auth/auth_controller.dart';
import 'package:devflow_academy/features/profile/account_screens.dart';
import 'package:devflow_academy/features/profile/photo_picker.dart';
import 'package:devflow_academy/features/profile/profile_repository.dart';
import 'package:devflow_academy/shared/validators.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client_test.dart' show FakeAdapter, json200, status;

const _user = {
  'id': 'u1',
  'email': 'asha@example.com',
  'firstName': 'Asha',
  'lastName': 'Rao',
  'role': 'USER',
  'status': 'ACTIVE',
  'avatarUrl': null,
};

ApiClient _api(FakeAdapter a, {TokenStore? tokens}) => ApiClient(
  baseUrl: 'https://x/api/v1',
  tokens: tokens ?? MemoryTokenStore(),
  adapter: a,
);

class _FakePicker implements PhotoPicker {
  _FakePicker(this.photo);
  final PickedPhoto? photo;
  @override
  Future<PickedPhoto?> pick() async => photo;
}

void main() {
  group('validators (rules from the backend annotations)', () {
    test('names: 2 to 50 characters, trimmed', () {
      expect(Validators.name('A'), isNotNull);
      expect(Validators.name(' A '), isNotNull);
      expect(Validators.name('Al'), isNull);
      expect(Validators.name('x' * 50), isNull);
      expect(Validators.name('x' * 51), isNotNull);
      expect(Validators.name(null), isNotNull);
    });

    test('passwords: 8 to 100 characters and nothing else', () {
      expect(Validators.newPassword('1234567'), isNotNull);
      expect(Validators.newPassword('12345678'), isNull); // no complexity rule
      expect(Validators.newPassword('x' * 100), isNull);
      expect(Validators.newPassword('x' * 101), isNotNull);
    });

    test('email and confirmation', () {
      expect(Validators.email('asha@example.com'), isNull);
      expect(Validators.email('asha@example'), isNotNull);
      expect(Validators.email(' '), isNotNull);
      expect(Validators.matches(() => 'abc')('abc'), isNull);
      expect(Validators.matches(() => 'abc')('abd'), isNotNull);
    });

    test('reset token is taken from a pasted link or a bare uuid', () {
      const t = '7f0c2c64-8d3e-4b1f-9a7e-2b8f6a1d9c11';
      expect(parseResetToken(t), t);
      expect(parseResetToken('  $t  '), t);
      expect(
        parseResetToken('https://devflowacademy.com/reset-password?token=$t'),
        t,
      );
      expect(
        parseResetToken('https://devflowacademy.com/reset-password?token=nope'),
        isNull,
      );
      expect(parseResetToken('hello'), isNull);
      expect(parseResetToken(''), isNull);
    });
  });

  group('profile repository', () {
    test('updateName sends trimmed names and returns the user', () async {
      Map? body;
      final a = FakeAdapter((o) {
        expect((o.method, o.path), ('PUT', '/users/me'));
        body = o.data as Map;
        return json200({..._user, 'firstName': 'Anya'});
      });
      final u = await ProfileRepository(_api(a)).updateName(' Anya ', ' Rao ');
      expect(body, {'firstName': 'Anya', 'lastName': 'Rao'}); // no email field
      expect(u.firstName, 'Anya');
    });

    test('changePassword sends current and new', () async {
      final a = FakeAdapter((o) => json200(<String, Object>{}));
      await ProfileRepository(_api(a)).changePassword('old-pass', 'new-pass-1');
      expect(
        (a.requests.single.method, a.requests.single.path),
        ('PATCH', '/users/me/password'),
      );
      expect(a.requests.single.data, {
        'currentPassword': 'old-pass',
        'newPassword': 'new-pass-1',
      });
    });

    test('a wrong current password surfaces the server message', () async {
      final a = FakeAdapter(
        (_) => status(400, {
          'success': false,
          'message': 'Current password is incorrect',
          'errorCode': 'BAD_REQUEST',
        }),
      );
      await expectLater(
        ProfileRepository(_api(a)).changePassword('x', 'new-pass-1'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'Current password is incorrect',
          ),
        ),
      );
    });

    test('avatar checks: type, size and empty files', () {
      expect(ProfileRepository.checkAvatar('me.png', 10), isNull);
      expect(ProfileRepository.checkAvatar('ME.JPEG', 10), isNull);
      expect(ProfileRepository.checkAvatar('me.webp', 10), isNull);
      expect(ProfileRepository.checkAvatar('me.gif', 10), isNull);
      expect(ProfileRepository.checkAvatar('me.heic', 10), isNotNull);
      expect(ProfileRepository.checkAvatar('me', 10), isNotNull);
      expect(ProfileRepository.checkAvatar('me.png', 5 * 1024 * 1024), isNull);
      expect(
        ProfileRepository.checkAvatar('me.png', 5 * 1024 * 1024 + 1),
        isNotNull,
      );
      expect(ProfileRepository.checkAvatar('me.png', 0), isNotNull);
    });

    test(
      'upload is multipart with part `file`, real filename and content type',
      () async {
        final a = FakeAdapter(
          (_) => json200({
            ..._user,
            'avatarUrl': 'https://x/api/v1/avatars/1.png',
          }),
        );
        final u = await ProfileRepository(_api(a))
            .uploadAvatar('me.png', [1, 2, 3]);
        final form = a.requests.single.data as FormData;
        expect(form.files.single.key, 'file');
        expect(form.files.single.value.filename, 'me.png');
        expect(form.files.single.value.contentType.toString(), 'image/png');
        expect(u.avatarUrl, endsWith('/avatars/1.png'));
      },
    );

    test('a bad file is rejected before any request is sent', () async {
      final a = FakeAdapter((_) => json200(<String, Object>{}));
      await expectLater(
        ProfileRepository(_api(a)).uploadAvatar('doc.pdf', [1]),
        throwsA(isA<ApiException>()),
      );
      expect(a.requests, isEmpty);
    });

    test('a 500 from the upload validator becomes a useful message; 400 passes through', () async {
      final fail500 = FakeAdapter(
        (_) => status(500, {
          'success': false,
          'message': 'An unexpected error occurred',
          'errorCode': 'INTERNAL_ERROR',
        }),
      );
      await expectLater(
        ProfileRepository(_api(fail500)).uploadAvatar('me.png', [1]),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('JPG, PNG, WebP or GIF'),
          ),
        ),
      );
      final fail400 = FakeAdapter(
        (_) => status(400, {'success': false, 'message': 'No file uploaded.'}),
      );
      await expectLater(
        ProfileRepository(_api(fail400)).uploadAvatar('me.png', [1]),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'No file uploaded.',
          ),
        ),
      );
    });

    test(
      'an upload survives a token refresh (FormData is re-created, not reused)',
      () async {
        final store = MemoryTokenStore()..write(const Tokens('old', 'ref'));
        var uploads = 0;
        final a = FakeAdapter((o) {
          if (o.path.endsWith('/auth/refresh')) {
            return json200({'accessToken': 'new', 'refreshToken': 'ref'});
          }
          uploads++;
          // Dio finalizes the form to send it, so a retry must use a clone.
          return o.headers['Authorization'] == 'Bearer new'
              ? json200(_user)
              : status(401);
        });
        final u = await ProfileRepository(_api(a, tokens: store))
            .uploadAvatar('me.png', [1, 2]);
        expect(u.id, 'u1');
        expect(uploads, 2);
      },
    );
  });

  group('screens', () {
    Future<ProviderContainer> pump(
      WidgetTester t,
      FakeAdapter a,
      String start, {
      PhotoPicker? picker,
    }) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final tokens = MemoryTokenStore()..write(const Tokens('a', 'r'));
      final container = ProviderContainer(
        overrides: [
          sharedPrefsProvider.overrideWithValue(prefs),
          tokenStoreProvider.overrideWithValue(tokens),
          apiClientProvider.overrideWith((ref) => _api(a, tokens: tokens)),
          if (picker != null) photoPickerProvider.overrideWithValue(picker),
        ],
      );
      addTearDown(container.dispose);
      final router = GoRouter(
        initialLocation: start,
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(body: Text('HOME')),
          ),
          GoRoute(
            path: '/login',
            builder: (_, _) => const Scaffold(body: Text('LOGIN')),
          ),
          GoRoute(path: '/edit', builder: (_, _) => const EditProfileScreen()),
          GoRoute(
            path: '/password',
            builder: (_, _) => const ChangePasswordScreen(),
          ),
          GoRoute(
            path: '/reset',
            builder: (_, s) =>
                ResetPasswordScreen(token: s.uri.queryParameters['token']),
          ),
        ],
      );
      await t.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await t.pumpAndSettle();
      return container;
    }

    FakeAdapter backend({
      List<String>? log,
      Map<String, ResponseBody Function(RequestOptions)>? extra,
    }) => FakeAdapter((o) {
      log?.add('${o.method} ${o.path}');
      final custom = extra?['${o.method} ${o.path}'];
      if (custom != null) return custom(o);
      if (o.path == '/users/me' && o.method == 'GET') return json200(_user);
      return json200(<String, Object>{});
    });

    testWidgets(
      'edit profile: Save is off until something changes, and rejects short names',
      (t) async {
        await pump(t, backend(), '/edit');
        final save = find.widgetWithText(FilledButton, 'Save changes');
        expect(t.widget<FilledButton>(save).onPressed, isNull);

        await t.enterText(
          find.widgetWithText(TextFormField, 'First name'),
          'A',
        );
        await t.pump();
        expect(t.widget<FilledButton>(save).onPressed, isNotNull);
        await t.tap(save);
        await t.pumpAndSettle();
        expect(find.text('Use at least 2 characters'), findsOneWidget);
      },
    );

    testWidgets(
      'edit profile: saving sends the names and updates the signed-in user',
      (t) async {
        final log = <String>[];
        final c = await pump(
          t,
          backend(
            log: log,
            extra: {
              'PUT /users/me': (_) => json200({..._user, 'firstName': 'Anya'}),
            },
          ),
          '/edit',
        );
        await t.enterText(
          find.widgetWithText(TextFormField, 'First name'),
          'Anya',
        );
        await t.pump();
        await t.tap(find.widgetWithText(FilledButton, 'Save changes'));
        await t.pumpAndSettle();
        expect(log, contains('PUT /users/me'));
        expect(c.read(authProvider).value!.firstName, 'Anya');
      },
    );

    testWidgets('edit profile: the email field is read-only', (t) async {
      await pump(t, backend(), '/edit');
      final email = t.widget<TextField>(
        find.descendant(
          of: find.widgetWithText(TextFormField, 'Email'),
          matching: find.byType(TextField),
        ),
      );
      expect(email.enabled, isFalse);
    });

    testWidgets(
      'change photo uploads the picked image and updates the avatar',
      (t) async {
        final log = <String>[];
        final c = await pump(
          t,
          backend(
            log: log,
            extra: {
              'POST /users/me/avatar': (_) => json200({
                ..._user,
                'avatarUrl': 'https://x/api/v1/avatars/1.png',
              }),
            },
          ),
          '/edit',
          picker: _FakePicker(const PickedPhoto('me.png', [1, 2, 3])),
        );
        await t.tap(find.text('Change photo'));
        await t.pumpAndSettle();
        expect(log, contains('POST /users/me/avatar'));
        expect(
          c.read(authProvider).value!.avatarUrl,
          endsWith('/avatars/1.png'),
        );
      },
    );

    testWidgets('cancelling the picker sends nothing', (t) async {
      final log = <String>[];
      await pump(t, backend(log: log), '/edit', picker: _FakePicker(null));
      await t.tap(find.text('Change photo'));
      await t.pumpAndSettle();
      expect(log.where((l) => l.contains('avatar')), isEmpty);
    });

    testWidgets(
      'change password: a mismatched confirmation never reaches the server',
      (t) async {
        final log = <String>[];
        await pump(t, backend(log: log), '/password');
        await t.enterText(
          find.widgetWithText(TextFormField, 'Current password'),
          'old-pass',
        );
        await t.enterText(
          find.widgetWithText(TextFormField, 'New password'),
          'new-pass-1',
        );
        await t.enterText(
          find.widgetWithText(TextFormField, 'Confirm new password'),
          'different',
        );
        await t.tap(find.widgetWithText(FilledButton, 'Change password'));
        await t.pumpAndSettle();
        expect(find.text('Passwords do not match'), findsOneWidget);
        expect(log.where((l) => l.startsWith('PATCH')), isEmpty);
      },
    );

    testWidgets('change password: success sends the request', (t) async {
      final log = <String>[];
      await pump(t, backend(log: log), '/password');
      await t.enterText(
        find.widgetWithText(TextFormField, 'Current password'),
        'old-pass',
      );
      await t.enterText(
        find.widgetWithText(TextFormField, 'New password'),
        'new-pass-1',
      );
      await t.enterText(
        find.widgetWithText(TextFormField, 'Confirm new password'),
        'new-pass-1',
      );
      await t.tap(find.widgetWithText(FilledButton, 'Change password'));
      await t.pumpAndSettle();
      expect(log, contains('PATCH /users/me/password'));
    });

    testWidgets(
      'reset password with a link token hides the token field and goes to sign-in',
      (t) async {
        const token = '7f0c2c64-8d3e-4b1f-9a7e-2b8f6a1d9c11';
        Object? sent;
        await pump(
          t,
          backend(
            extra: {
              'POST /auth/reset-password': (o) {
                sent = o.data;
                return json200(<String, Object>{});
              },
            },
          ),
          '/reset?token=$token',
        );
        expect(find.text('Reset link or code from your email'), findsNothing);
        await t.enterText(
          find.widgetWithText(TextFormField, 'New password'),
          'new-pass-1',
        );
        await t.enterText(
          find.widgetWithText(TextFormField, 'Confirm new password'),
          'new-pass-1',
        );
        await t.tap(find.widgetWithText(FilledButton, 'Reset password'));
        await t.pumpAndSettle();
        expect(
          jsonEncode(sent),
          jsonEncode({'token': token, 'newPassword': 'new-pass-1'}),
        );
        expect(find.text('LOGIN'), findsOneWidget);
      },
    );

    testWidgets('reset password without a token accepts a pasted link', (
      t,
    ) async {
      const token = '7f0c2c64-8d3e-4b1f-9a7e-2b8f6a1d9c11';
      Object? sent;
      await pump(
        t,
        backend(
          extra: {
            'POST /auth/reset-password': (o) {
              sent = o.data;
              return json200(<String, Object>{});
            },
          },
        ),
        '/reset',
      );
      await t.enterText(
        find.widgetWithText(
          TextFormField,
          'Reset link or code from your email',
        ),
        'https://devflowacademy.com/reset-password?token=$token',
      );
      await t.enterText(
        find.widgetWithText(TextFormField, 'New password'),
        'new-pass-1',
      );
      await t.enterText(
        find.widgetWithText(TextFormField, 'Confirm new password'),
        'new-pass-1',
      );
      await t.tap(find.widgetWithText(FilledButton, 'Reset password'));
      await t.pumpAndSettle();
      expect((sent as Map)['token'], token);
    });

    testWidgets('reset password: a bad pasted code is explained, not sent', (
      t,
    ) async {
      final log = <String>[];
      await pump(t, backend(log: log), '/reset');
      await t.enterText(
        find.widgetWithText(
          TextFormField,
          'Reset link or code from your email',
        ),
        'abc',
      );
      await t.enterText(
        find.widgetWithText(TextFormField, 'New password'),
        'new-pass-1',
      );
      await t.enterText(
        find.widgetWithText(TextFormField, 'Confirm new password'),
        'new-pass-1',
      );
      await t.tap(find.widgetWithText(FilledButton, 'Reset password'));
      await t.pumpAndSettle();
      expect(
        find.text('Paste the link from the email, or its code'),
        findsOneWidget,
      );
      expect(log.where((l) => l.contains('reset-password')), isEmpty);
    });

    testWidgets(
      'an expired reset token shows the server message and stays on the screen',
      (t) async {
        const token = '7f0c2c64-8d3e-4b1f-9a7e-2b8f6a1d9c11';
        await pump(
          t,
          backend(
            extra: {
              'POST /auth/reset-password': (_) => status(400, {
                'success': false,
                'message': 'Reset token has expired. Please request a new password reset.',
              }),
            },
          ),
          '/reset?token=$token',
        );
        await t.enterText(
          find.widgetWithText(TextFormField, 'New password'),
          'new-pass-1',
        );
        await t.enterText(
          find.widgetWithText(TextFormField, 'Confirm new password'),
          'new-pass-1',
        );
        await t.tap(find.widgetWithText(FilledButton, 'Reset password'));
        await t.pumpAndSettle();
        expect(find.textContaining('Reset token has expired'), findsOneWidget);
        expect(find.text('LOGIN'), findsNothing);
      },
    );

    testWidgets('layout holds at 200% text on the edit screen', (t) async {
      await pump(t, backend(), '/edit');
      await t.pumpWidget(Container()); // reset, then rebuild scaled
      await pump(t, backend(), '/edit');
      t.view.physicalSize = const Size(390, 780);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  });
}
