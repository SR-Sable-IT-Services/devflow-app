import 'package:devflow_academy/core/api/api_client.dart';
import 'package:devflow_academy/core/providers.dart';
import 'package:devflow_academy/core/storage/token_store.dart';
import 'package:devflow_academy/features/config/remote_config.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'api_client_test.dart' show FakeAdapter, json200, status;

const _full = {
  'android': {
    'minVersion': '1.2.0',
    'latestVersion': '1.4.0',
    'storeUrl': 'https://play.google.com/store/apps/details?id=x',
  },
  'ios': {'minVersion': '2.0.0'},
  'maintenance': {'enabled': false, 'message': null},
  'flags': {'razorpayInApp': false},
};

void main() {
  test('version comparison', () {
    expect(compareVersions('1.0.0', '1.0.1'), -1);
    expect(compareVersions('1.10.0', '1.9.9'), 1);
    expect(compareVersions('1.2', '1.2.0'), 0);
    expect(compareVersions('1.2.0+7', '1.2.0'), 0);
    expect(compareVersions('2.0.0', '1.99.99'), 1);
    expect(compareVersions('x', '0.0.0'), 0);
  });

  test('parsing picks the platform and tolerates anything', () {
    final a = RemoteConfig.fromJson(_full, ios: false);
    expect((a.minVersion, a.latestVersion), ('1.2.0', '1.4.0'));
    expect(a.flag('razorpayInApp'), isFalse);
    expect(a.flag('missing'), isTrue); // unknown flags default to on
    expect(RemoteConfig.fromJson(_full, ios: true).minVersion, '2.0.0');
    for (final junk in [
      null,
      'x',
      5,
      <String, Object>{},
      {'android': 3},
    ]) {
      final c = RemoteConfig.fromJson(junk, ios: false);
      expect(c.requiresUpdate('0.0.1'), isFalse);
      expect(c.maintenance, isFalse);
    }
  });

  test('platform flags override top-level flags', () {
    final c = RemoteConfig.fromJson({
      'flags': {'razorpayInApp': true, 'a': false},
      'ios': {
        'flags': {'razorpayInApp': false},
      },
    }, ios: true);
    expect(c.flag('razorpayInApp'), isFalse);
    expect(c.flag('a'), isFalse);
    expect(
      RemoteConfig.fromJson({
        'flags': {'razorpayInApp': true},
        'ios': {
          'flags': {'razorpayInApp': false},
        },
      }, ios: false).flag('razorpayInApp'),
      isTrue,
    );
  });

  test('requiresUpdate only below the minimum', () {
    final c = RemoteConfig.fromJson(_full, ios: false);
    expect(c.requiresUpdate('1.1.9'), isTrue);
    expect(c.requiresUpdate('1.2.0'), isFalse);
    expect(c.requiresUpdate('1.3.0'), isFalse);
  });

  group('gate', () {
    Future<void> pump(
      WidgetTester t,
      FakeAdapter a, {
      String version = '1.0.0',
    }) async {
      final tokens = MemoryTokenStore();
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWith(
              (ref) => ApiClient(
                baseUrl: 'https://x/api/v1',
                tokens: tokens,
                adapter: a,
              ),
            ),
            appVersionProvider.overrideWith((ref) async => version),
          ],
          child: const MaterialApp(
            home: AppGate(child: Scaffold(body: Text('APP'))),
          ),
        ),
      );
      await t.pumpAndSettle();
    }

    testWidgets('an old version is blocked and offered the store', (t) async {
      await pump(t, FakeAdapter((_) => json200(_full)));
      expect(find.text('Update required'), findsOneWidget);
      expect(find.text('Update'), findsOneWidget);
      expect(find.text('APP'), findsNothing);
    });

    testWidgets('a current version just runs', (t) async {
      await pump(t, FakeAdapter((_) => json200(_full)), version: '1.2.0');
      expect(find.text('APP'), findsOneWidget);
    });

    testWidgets('maintenance shows its message', (t) async {
      await pump(
        t,
        FakeAdapter(
          (_) => json200({
            'maintenance': {'enabled': true, 'message': 'Back at 6pm'},
          }),
        ),
      );
      expect(find.text('Back at 6pm'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('APP'), findsNothing);
    });

    testWidgets('endpoint missing (404) never blocks the app', (t) async {
      await pump(t, FakeAdapter((_) => status(404)));
      expect(find.text('APP'), findsOneWidget);
    });

    testWidgets('server error or garbage never blocks the app', (t) async {
      await pump(t, FakeAdapter((_) => status(500)));
      expect(find.text('APP'), findsOneWidget);
      await pump(t, FakeAdapter((_) => json200('garbage')));
      expect(find.text('APP'), findsOneWidget);
    });
  });
}
