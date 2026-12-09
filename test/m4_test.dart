import 'package:devflow_academy/features/certificates/certificates.dart';
import 'package:devflow_academy/features/learning/content_blocks.dart';
import 'package:devflow_academy/features/learning/course_complete_screen.dart';
import 'package:devflow_academy/features/learning/learning_models.dart';
import 'package:devflow_academy/shared/sharing.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('lesson rows show type and length, rounded up to whole minutes', () {
    LessonItem l(Map<String, dynamic> j) =>
        LessonItem.fromJson({'id': '1', 'title': 't', ...j});
    expect(l({'type': 'ARTICLE', 'duration': 480}).durationLabel, '8 min');
    expect(l({'duration': 61}).durationLabel, '2 min');
    expect(l({'duration': 0}).durationLabel, isNull);
    expect(l({}).durationLabel, isNull);
    expect(l({'type': 'video'}).typeLabel, 'Video');
    expect(l({'type': 'QUIZ'}).typeLabel, 'Quiz');
    expect(l({'type': 'ARTICLE'}).typeLabel, 'Reading');
  });

  test('certificate keeps its course id', () {
    final c = Certificate.fromJson({
      'certificateNumber': 'CERT-1',
      'courseId': 'c9',
      'courseTitle': 'Java',
    });
    expect(c.courseId, 'c9');
  });

  testWidgets('embedded content is never rendered, only offered on the web', (
    t,
  ) async {
    var opened = false;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ContentBlockView(
            const ContentBlock(
              BlockType.embedded,
              body: '<script>alert(1)</script>',
            ),
            onOpenWeb: () => opened = true,
          ),
        ),
      ),
    );
    expect(find.textContaining('alert'), findsNothing);
    await t.tap(find.text('Interactive content'));
    expect(opened, isTrue);
  });

  group('course complete', () {
    Future<void> pump(
      WidgetTester t,
      List<Certificate> certs, {
      void Function(String)? onShare,
    }) async {
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            certificatesProvider.overrideWith((ref) async => certs),
            shareTextProvider.overrideWithValue(
              (text, {subject}) async => onShare?.call(text),
            ),
          ],
          child: MaterialApp.router(
            routerConfig: GoRouter(
              routes: [
                GoRoute(
                  path: '/',
                  builder: (_, _) => const CourseCompleteScreen('c1'),
                ),
              ],
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
    }

    testWidgets(
      'offers the certificate for this course and shares its verify link',
      (t) async {
        String? shared;
        await pump(t, [
          Certificate('CERT-0', 'Other', null, null, 'c0'),
          Certificate('CERT-1', 'Java', null, 'https://x/verify/CERT-1', 'c1'),
        ], onShare: (s) => shared = s);
        expect(
          find.textContaining('certificate for Java is ready'),
          findsOneWidget,
        );
        await t.tap(find.text('Share'));
        expect(shared, contains('https://x/verify/CERT-1'));
      },
    );

    testWidgets(
      'while the certificate is not there yet it says so and can re-check',
      (t) async {
        await pump(t, [Certificate('CERT-0', 'Other', null, null, 'c0')]);
        expect(
          find.text('Your certificate is still being prepared.'),
          findsOneWidget,
        );
        expect(find.text('Check again'), findsOneWidget);
        expect(find.text('View certificate'), findsNothing);
      },
    );
  });
}
