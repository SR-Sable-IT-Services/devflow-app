import 'package:devflow_academy/app.dart';
import 'package:devflow_academy/core/api/api_client.dart';
import 'package:devflow_academy/core/app_state.dart';
import 'package:devflow_academy/core/providers.dart';
import 'package:devflow_academy/core/storage/token_store.dart';
import 'package:devflow_academy/features/onboarding/welcome_screen.dart';
import 'package:devflow_academy/shared/layout.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client_test.dart' show FakeAdapter, json200;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> size(WidgetTester t, double w) async {
    t.view.physicalSize = Size(w, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
  }

  testWidgets('content is capped and centred on very wide screens', (t) async {
    await size(t, 1600);
    await t.pumpWidget(
      const MaterialApp(
        home: ReadableWidth(
          child: Scaffold(body: Text('x', key: Key('c'))),
        ),
      ),
    );
    final box = t.getSize(find.byType(Scaffold));
    expect(box.width, maxContentWidth);
    expect(
      t.getTopLeft(find.byType(Scaffold)).dx,
      (1600 - maxContentWidth) / 2,
    );
  });

  testWidgets('phones and ordinary tablets are not constrained', (t) async {
    await size(t, 800);
    await t.pumpWidget(
      const MaterialApp(
        home: ReadableWidth(child: Scaffold(body: Text('x'))),
      ),
    );
    expect(t.getSize(find.byType(Scaffold)).width, 800);
  });

  test('the side rail starts where a landscape tablet starts', () {
    expect(
      wideLayoutWidth,
      greaterThan(800),
    ); // default test phone stays bottom bar
    expect(wideLayoutWidth, lessThan(maxContentWidth));
  });

  group('navigation adapts to the screen', () {
    Future<void> pumpApp(WidgetTester t, double width) async {
      SharedPreferences.setMockInitialValues({onboardedKey: true});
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
      await size(t, width);
      await t.pumpWidget(
        UncontrolledProviderScope(container: c, child: const DevFlowApp()),
      );
      await t.pumpAndSettle();
    }

    testWidgets('phone: bottom bar', (t) async {
      await pumpApp(t, 400);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
    });

    testWidgets('tablet: side rail with the same five destinations', (t) async {
      await pumpApp(t, 1000);
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      for (final l in ['Home', 'Explore', 'Learning', 'Alerts', 'Profile']) {
        expect(find.text(l), findsOneWidget);
      }
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
    });
  });
}
