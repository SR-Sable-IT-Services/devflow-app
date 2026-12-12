import 'dart:convert';
import 'dart:io';

import 'package:devflow_academy/core/api/api_client.dart';
import 'package:devflow_academy/core/app_state.dart';
import 'package:devflow_academy/core/providers.dart';
import 'package:devflow_academy/core/storage/token_store.dart';
import 'package:devflow_academy/core/theme.dart';
import 'package:devflow_academy/features/certificates/certificate_viewer.dart';
import 'package:devflow_academy/features/certificates/certificates.dart';
import 'package:devflow_academy/features/courses/course_models.dart';
import 'package:devflow_academy/features/dashboard/dashboard_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client_test.dart' show FakeAdapter;

ResponseBody _ok(Object? data) => ResponseBody.fromString(
  jsonEncode({'success': true, 'message': 'Success', 'data': data}),
  200,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
  },
);

class _FakeRenderer implements CertificateRenderer {
  int pngCalls = 0;
  @override
  Widget view(File pdf) => const Center(child: Text('PDF PAGE'));
  @override
  Future<File> toPng(File pdf) async {
    pngCalls++;
    return pdf;
  }
}

class _FakeCertRepo implements CertificateRepository {
  _FakeCertRepo(this.file);
  final File file;
  @override
  Future<File> download(String number) async => file;
  @override
  Future<List<Certificate>> mine() async => [
    Certificate('CERT-1', 'Java Streams', DateTime(2026, 12, 9)),
  ];
}

Future<void> _pump(
  WidgetTester t,
  Widget screen, {
  List<Override> extra = const [],
  ResponseBody Function(RequestOptions)? backend,
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final tokens = MemoryTokenStore()..write(const Tokens('a', 'r'));
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPrefsProvider.overrideWithValue(prefs),
        tokenStoreProvider.overrideWithValue(tokens),
        apiClientProvider.overrideWith(
          (ref) => ApiClient(
            baseUrl: 'https://x/api/v1',
            tokens: tokens,
            adapter: FakeAdapter(
              backend ?? (_) => ResponseBody.fromString('{}', 404),
            ),
          ),
        ),
        ...extra,
      ],
      child: MaterialApp.router(
        theme: buildTheme(Brightness.light),
        routerConfig: GoRouter(
          routes: [GoRoute(path: '/', builder: (_, _) => screen)],
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> _end(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 1));
}

void main() {
  test('LinkedIn add-to-profile link carries the certificate details', () {
    final uri = linkedInAddCertUri(
      Certificate('CERT-ABC', 'Core Java & Streams', DateTime(2026, 12, 9)),
    );
    expect(uri.host, 'www.linkedin.com');
    expect(uri.path, '/profile/add');
    expect(uri.queryParameters['name'], 'Core Java & Streams');
    expect(uri.queryParameters['organizationName'], 'Dev Flow Academy');
    expect(uri.queryParameters['issueYear'], '2026');
    expect(uri.queryParameters['issueMonth'], '12');
    expect(uri.queryParameters['certId'], 'CERT-ABC');
    expect(uri.queryParameters['certUrl'], contains('CERT-ABC'));
    // and survives being written out and read back (the "&" is escaped)
    expect(
      Uri.parse(uri.toString()).queryParameters['name'],
      'Core Java & Streams',
    );
  });

  testWidgets('certificate viewer shows the page and offers three actions', (
    t,
  ) async {
    // Real file I/O must run outside the test's fake clock.
    final tmp = (await t.runAsync(
      () => Directory.systemTemp.createTemp('cert'),
    ))!;
    final file = File('${tmp.path}/c.pdf');
    final renderer = _FakeRenderer();
    await _pump(
      t,
      const CertificateViewerScreen('CERT-1'),
      extra: [
        certificateRepositoryProvider.overrideWithValue(_FakeCertRepo(file)),
        certificateRendererProvider.overrideWithValue(renderer),
      ],
    );
    expect(find.text('PDF PAGE'), findsOneWidget);
    expect(find.text('Java Streams'), findsOneWidget); // title from the list
    expect(find.text('Share PDF'), findsOneWidget);
    expect(find.text('Share as image'), findsOneWidget);
    expect(find.text('Add to LinkedIn'), findsOneWidget);

    // The image button renders the PDF to a picture before sharing.
    await t.tap(find.text('Share as image'));
    await t.pumpAndSettle();
    expect(renderer.pngCalls, 1);
    await _end(t);
    await t.runAsync(() => tmp.delete(recursive: true));
  });

  group('learning stats', () {
    Enrollment e(double p, [String s = 'ACTIVE']) => Enrollment.fromJson({
      'id': '$p$s',
      'courseId': 'c',
      'title': 't',
      'progressPercentage': p,
      'status': s,
    });
    test('counts completed by progress or status, and averages progress', () {
      final s = LearningStats.of([e(100), e(40), e(60, 'COMPLETED'), e(0)]);
      expect(s.enrolled, 4);
      expect(s.completed, 2);
      expect(s.inProgress, 2);
      expect(s.averageProgress, closeTo((100 + 40 + 60 + 0) / 4, 0.001));
    });
    test('empty list is all zeros', () {
      final s = LearningStats.of(const []);
      expect([s.enrolled, s.completed, s.averageProgress], [0, 0, 0]);
    });
  });

  testWidgets('dashboard adds up every page of enrolments', (t) async {
    ResponseBody backend(RequestOptions o) {
      if (o.path == '/users/me') {
        return _ok({
          'id': 'u',
          'email': 'a@b.com',
          'firstName': 'A',
          'lastName': 'B',
          'role': 'USER',
        });
      }
      if (o.path == '/learning/enrollments') {
        final page = o.queryParameters['page'];
        return _ok({
          'content': page == 0
              ? [
                  {
                    'id': 'e1',
                    'courseId': 'c1',
                    'title': 'One',
                    'progressPercentage': 100,
                    'status': 'COMPLETED',
                  },
                ]
              : [
                  {
                    'id': 'e2',
                    'courseId': 'c2',
                    'title': 'Two',
                    'progressPercentage': 50,
                    'status': 'ACTIVE',
                  },
                  {
                    'id': 'e3',
                    'courseId': 'c3',
                    'title': 'Three',
                    'progressPercentage': 0,
                    'status': 'ACTIVE',
                  },
                ],
          'last': page != 0,
        });
      }
      if (o.path == '/learning/certificates') {
        return _ok([
          {
            'certificateNumber': 'CERT-1',
            'courseTitle': 'One',
            'createdAt': '2026-12-01T10:00:00',
          },
        ]);
      }
      if (o.path == '/learning/continue-learning') return _ok([]);
      return ResponseBody.fromString('{}', 404);
    }

    await _pump(t, const DashboardScreen(), backend: backend);
    // 3 enrolled across two pages, 1 completed, 2 in progress, 1 certificate.
    expect(find.text('Enrolled'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('Overall progress'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget); // (100+50+0)/3
    expect(find.text('Recent certificates'), findsOneWidget);
    await _end(t);
  });
}
