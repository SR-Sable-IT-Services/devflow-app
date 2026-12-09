import 'package:devflow_academy/core/api/api_client.dart';
import 'package:devflow_academy/core/providers.dart';
import 'package:devflow_academy/core/storage/token_store.dart';
import 'package:devflow_academy/features/certificates/verify_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'api_client_test.dart' show FakeAdapter, json200;

void main() {
  test('certificate numbers are found in plain text or a link, any case', () {
    expect(parseCertificateNumber('CERT-3F9A1B2C4D5E'), 'CERT-3F9A1B2C4D5E');
    expect(parseCertificateNumber(' cert-3f9a1b2c4d5e '), 'CERT-3F9A1B2C4D5E');
    expect(
      parseCertificateNumber(
        'https://devflowacademy.com/verify/CERT-3F9A1B2C4D5E',
      ),
      'CERT-3F9A1B2C4D5E',
    );
    expect(parseCertificateNumber('CERT-123'), isNull);
    expect(parseCertificateNumber(''), isNull);
  });

  Future<FakeAdapter> pump(
    WidgetTester t,
    Map<String, Object?> reply, {
    String? number,
  }) async {
    final a = FakeAdapter((_) => json200(reply));
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWith(
            (ref) => ApiClient(
              baseUrl: 'https://x/api/v1',
              tokens: MemoryTokenStore(),
              adapter: a,
            ),
          ),
        ],
        child: MaterialApp(home: VerifyCertificateScreen(number: number)),
      ),
    );
    await t.pumpAndSettle();
    return a;
  }

  testWidgets('a valid certificate shows who, what and when', (t) async {
    final a = await pump(t, {
      'valid': true,
      'certificateNumber': 'CERT-3F9A1B2C4D5E',
      'studentName': 'Asha Rao',
      'courseName': 'Core Java',
      'issuedDate': '2026-12-09',
    }, number: 'CERT-3F9A1B2C4D5E');
    expect(
      a.requests.single.path,
      endsWith('/certificates/verify/CERT-3F9A1B2C4D5E'),
    );
    expect(find.text('Valid certificate'), findsOneWidget);
    expect(find.text('Awarded to Asha Rao'), findsOneWidget);
    expect(find.text('For Core Java'), findsOneWidget);
    expect(find.text('Issued 2026-12-09'), findsOneWidget);
  });

  testWidgets('an unknown number (HTTP 200, valid=false) says not found', (
    t,
  ) async {
    await pump(t, {
      'valid': false,
      'certificateNumber': 'CERT-000000000000',
      'studentName': null,
      'courseName': null,
      'issuedDate': null,
    }, number: 'CERT-000000000000');
    expect(find.text('Not found'), findsOneWidget);
    expect(find.textContaining('Awarded to'), findsNothing);
  });

  testWidgets('a malformed entry is rejected before any request', (t) async {
    final a = await pump(t, {'valid': true});
    await t.enterText(find.byType(TextField), 'nonsense');
    await t.tap(find.text('Verify'));
    await t.pumpAndSettle();
    expect(find.textContaining('like CERT-'), findsOneWidget);
    expect(a.requests, isEmpty);
  });
}
