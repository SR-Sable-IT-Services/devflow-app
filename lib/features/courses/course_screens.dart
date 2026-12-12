import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/paging.dart';
import '../../shared/adaptive_grid.dart';
import '../../shared/nav.dart';
import '../../shared/paged_list.dart';
import '../../shared/sharing.dart';
import '../../shared/states.dart';
import '../../shared/widgets.dart';
import '../auth/auth_controller.dart';
import '../config/remote_config.dart';
import '../learning/content_blocks.dart' show openExternal;
import '../learning/learning_models.dart';
import '../learning/learning_repository.dart';
import '../payments/checkout_service.dart';
import '../payments/payment_repository.dart';
import '../payments/pending_payment.dart';
import 'course_card.dart';
import 'course_filter.dart';
import 'course_filter_sheet.dart';
import 'course_models.dart';
import 'course_repository.dart';
import 'saved_courses.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).value;
    final cont = user == null ? null : ref.watch(continueLearningProvider);
    final featured = ref.watch(coursesProvider(const CourseQuery()));
    return Scaffold(
      appBar: AppBar(
        title: Text(
          user == null
              ? context.l10n.appName
              : context.l10n.homeGreeting(user.firstName),
        ),
        actions: [
          if (user != null)
            IconButton(
              tooltip: context.l10n.dashboard,
              icon: const Icon(Icons.insights_outlined),
              onPressed: () => context.push('/dashboard'),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(coursesProvider);
          ref.invalidate(continueLearningProvider);
          await ref.read(coursesProvider(const CourseQuery()).future);
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (cont?.value?.isNotEmpty ?? false) ...[
              Text(
                context.l10n.continueLearning,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              for (final c in cont!.value!.take(3)) _ContinueTile(c),
              const SizedBox(height: 16),
            ],
            Text(
              context.l10n.featuredCourses,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            featured.when(
              data: (l) => LayoutBuilder(
                builder: (context, box) => Column(
                  children: gridRows([
                    for (final c in l.take(8))
                      CourseCard(
                        c,
                        onTap: () => context.push('/course/${c.key}'),
                      ),
                  ], columnsFor(box.maxWidth)),
                ),
              ),
              loading: () =>
                  const SizedBox(height: 360, child: SkeletonList(count: 3)),
              error: (e, _) =>
                  ErrorState(e, onRetry: () => ref.invalidate(coursesProvider)),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContinueTile extends StatelessWidget {
  const _ContinueTile(this.c);
  final ContinueItem c;
  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      title: Text(c.courseTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (c.nextLessonTitle != null)
            Text(context.l10n.nextLesson(c.nextLessonTitle!)),
          const SizedBox(height: 6),
          LinearProgressIndicator(value: (c.progress / 100).clamp(0, 1)),
        ],
      ),
      trailing: Text('${c.progress.round()}%'),
      onTap: () => c.nextLessonId != null
          ? context.push('/lesson/${c.nextLessonId}?course=${c.courseId}')
          : context.push('/course/${c.courseId}/learn'),
    ),
  );
}

class _EnrollmentTile extends StatelessWidget {
  const _EnrollmentTile(this.e);
  final Enrollment e;
  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      title: Text(e.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: LinearProgressIndicator(value: (e.progress / 100).clamp(0, 1)),
      ),
      trailing: Text('${e.progress.round()}%'),
      onTap: () => context.push('/course/${e.courseId}/learn'),
    ),
  );
}

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});
  @override
  ConsumerState<ExploreScreen> createState() => _ExploreState();
}

class _ExploreState extends ConsumerState<ExploreScreen> {
  CourseQuery _q = const CourseQuery();
  CourseFilter _filter = const CourseFilter();
  final _ctrl = TextEditingController();

  void _set(CourseQuery q) => setState(() => _q = q);

  /// The loaded pages with the on-device filter applied. When the filter
  /// leaves nothing but more pages exist, fetch on so the user is not shown
  /// an empty list that the next page would have filled.
  PagedState<Course> _shown(PagedState<Course> page, VoidCallback loadMore) {
    if (!_filter.isActive) return page;
    final shown = page.copyWith(items: _filter.apply(page.items));
    if (shown.items.isEmpty && !page.last && !page.loadingMore) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) loadMore();
      });
    }
    return shown;
  }

  @override
  Widget build(BuildContext context) {
    final provider = coursesPagedProvider(_q);
    final courses = ref.watch(provider);
    final cats = ref.watch(categoriesProvider).value ?? const <String>[];
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.navExplore),
        actions: [
          IconButton(
            tooltip: context.l10n.savedCourses,
            icon: const Icon(Icons.bookmark_border),
            onPressed: () => context.push('/saved'),
          ),
          IconButton(
            tooltip: context.l10n.filterAndSort,
            icon: Badge(
              isLabelVisible: _filter.isActive,
              label: Text('${_filter.activeCount}'),
              child: const Icon(Icons.tune),
            ),
            onPressed: () async {
              final f = await showCourseFilterSheet(context, _filter);
              if (f != null && mounted) setState(() => _filter = f);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              controller: _ctrl,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                labelText: context.l10n.searchCourses,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _ctrl.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: context.l10n.clearSearch,
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _ctrl.clear();
                          _set(CourseQuery(category: _q.category));
                        },
                      ),
              ),
              onChanged: (_) => setState(() {}),
              onSubmitted: (v) => _set(
                CourseQuery(
                  search: v.trim(),
                  // the server ignores the category while a search is active
                  category: v.trim().isEmpty ? _q.category : null,
                ),
              ),
            ),
          ),
          if (cats.isNotEmpty)
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (final c in cats)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: FilterChip(
                        label: Text(c),
                        selected: _q.category == c,
                        onSelected: (on) {
                          _ctrl.clear();
                          _set(CourseQuery(category: on ? c : null));
                        },
                      ),
                    ),
                ],
              ),
            ),
          Expanded(
            child: courses.when(
              loading: () => const SkeletonList(),
              error: (e, _) =>
                  ErrorState(e, onRetry: () => ref.invalidate(provider)),
              data: (page) => PagedListView<Course>(
                adaptive: true,
                state: _shown(
                  page,
                  () => ref.read(provider.notifier).loadMore(),
                ),
                onRefresh: () async {
                  ref.invalidate(provider);
                  await ref.read(provider.future);
                },
                onLoadMore: () => ref.read(provider.notifier).loadMore(),
                itemBuilder: (context, c) => CourseCard(
                  c,
                  onTap: () => context.push('/course/${c.key}'),
                ),
                empty: EmptyState(
                  icon: Icons.search_off,
                  message: context.l10n.noCoursesMatch,
                  actionLabel: context.l10n.clearSearch,
                  onAction: () {
                    _ctrl.clear();
                    _filter = const CourseFilter();
                    _set(const CourseQuery());
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CourseDetailScreen extends ConsumerStatefulWidget {
  const CourseDetailScreen(this.keyOrId, {super.key});
  final String keyOrId;
  @override
  ConsumerState<CourseDetailScreen> createState() => _DetailState();
}

class _DetailState extends ConsumerState<CourseDetailScreen> {
  final _coupon = TextEditingController();
  bool _busy = false;

  Future<void> _act(Course c) async {
    final user = ref.read(authProvider).value;
    if (user == null) {
      goToLogin(context);
      return;
    }
    setState(() => _busy = true);
    try {
      final code = _coupon.text.trim();
      if (c.free) {
        await ref.read(courseRepositoryProvider).enrollFree(c.id);
      } else {
        final pay = ref.read(paymentRepositoryProvider);
        final covered = code.isNotEmpty && (await pay.quote(code, c.id)).free;
        if (covered) {
          await pay.redeemCoupon(code, c.id);
        } else {
          await CheckoutService(
            pay,
            ref.read(pendingPaymentStoreProvider),
          ).payForCourse(
            courseId: c.id,
            coupon: code,
            email: user.email,
            name: user.fullName,
          );
        }
      }
      ref.invalidate(enrollmentProvider(c.id));
      ref.invalidate(myEnrollmentsProvider);
      ref.invalidate(continueLearningProvider);
      if (mounted) showMessage(context, context.l10n.enrolledMessage);
    } catch (e) {
      if (mounted) showMessage(context, errorText(e, context));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final course = ref.watch(courseProvider(widget.keyOrId));
    final inAppPay =
        ref.watch(remoteConfigProvider).value?.flag('razorpayInApp') ?? true;
    return Scaffold(
      appBar: AppBar(
        actions: [
          if (course.value case final c?)
            IconButton(
              tooltip: ref.watch(savedCoursesProvider).any((s) => s.id == c.id)
                  ? context.l10n.removeSaved
                  : context.l10n.saveCourse,
              icon: Icon(
                ref.watch(savedCoursesProvider).any((s) => s.id == c.id)
                    ? Icons.bookmark
                    : Icons.bookmark_border,
              ),
              onPressed: () =>
                  ref.read(savedCoursesProvider.notifier).toggle(c),
            ),
          if (course.value case final c?)
            IconButton(
              tooltip: context.l10n.shareCourse,
              icon: const Icon(Icons.share_outlined),
              onPressed: () => ref.read(shareTextProvider)(
                '${c.title}\n${c.shareUrl}',
                subject: c.title,
              ),
            ),
        ],
      ),
      body: course.when(
        loading: () => const SkeletonList(count: 3, height: 140),
        error: (e, _) => ErrorState(
          e,
          onRetry: () => ref.invalidate(courseProvider(widget.keyOrId)),
        ),
        data: (c) {
          // GET /enrollments/courses/{id}: 404 means not enrolled. (Asking the
          // list instead would miss courses beyond the first page.)
          final enrolled =
              ref.watch(enrollmentProvider(c.id)).value?.hasAccess ?? false;
          final modules = ref.watch(modulesProvider(c.id)).value ?? const [];
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (c.thumbnailUrl != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.network(
                    c.thumbnailUrl!,
                    height: 180,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox(),
                  ),
                ),
              const SizedBox(height: 16),
              Text(c.title, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 6),
              Text(
                [
                  if (c.instructorName != null) c.instructorName!,
                  if (c.difficultyLevel != null) c.difficultyLevel!,
                  if (c.estimatedDurationMinutes != null)
                    context.l10n.minutesShort(c.estimatedDurationMinutes!),
                ].join(' · '),
              ),
              if (c.averageRating != null || c.enrolledCount > 0) ...[
                const SizedBox(height: 8),
                Text(
                  [
                    if (c.averageRating != null)
                      '★ ${c.averageRating!.toStringAsFixed(1)}'
                          '${c.reviewCount > 0 ? ' (${context.l10n.reviewsCount(c.reviewCount)})' : ''}',
                    if (c.enrolledCount > 0)
                      context.l10n.learnersCount(c.enrolledCount),
                  ].join(' · '),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: 12),
              if (c.shortDescription case final d?) Text(d),
              if (c.description case final d?
                  when d.trim().isNotEmpty && d != c.shortDescription) ...[
                const SizedBox(height: 16),
                Text(
                  context.l10n.aboutCourse,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(d),
              ],
              const SizedBox(height: 16),
              if (modules.isNotEmpty) ...[
                Text(
                  context.l10n.modules,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                for (var i = 0; i < modules.length; i++)
                  ListTile(
                    dense: true,
                    leading: Text('${i + 1}'),
                    title: Text(modules[i].title),
                  ),
                const SizedBox(height: 16),
              ],
              if (enrolled)
                FilledButton(
                  onPressed: () => context.push('/course/${c.id}/learn'),
                  child: Text(context.l10n.goToCourse),
                )
              else if (!c.free && !inAppPay)
                // Switched off remotely (store-policy risk): no payment UI in
                // the app, just a way to buy on the website.
                OutlinedButton.icon(
                  onPressed: () => openExternal(c.shareUrl),
                  icon: const Icon(Icons.open_in_browser),
                  label: Text(context.l10n.buyOnWebsite),
                )
              else ...[
                if (!c.free)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        Text(
                          '₹${c.effectivePrice}',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        if (c.hasOffer) ...[
                          const SizedBox(width: 10),
                          Text(
                            '₹${c.price}',
                            style: const TextStyle(
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                if (!c.free)
                  TextField(
                    controller: _coupon,
                    decoration: InputDecoration(
                      labelText: context.l10n.couponOptional,
                    ),
                  ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _busy ? null : () => _act(c),
                  child: Text(
                    _busy
                        ? context.l10n.pleaseWait
                        : c.free
                        ? context.l10n.enrolFree
                        : context.l10n.buyFor('${c.effectivePrice}'),
                  ),
                ),
              ],
              _RelatedCourses(c),
            ],
          );
        },
      ),
    );
  }
}

/// Other courses in the same category (the server has no "related" endpoint,
/// so this uses the category filter of the course list).
class _RelatedCourses extends ConsumerWidget {
  const _RelatedCourses(this.course);
  final Course course;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cat = course.category;
    if (cat == null || cat.isEmpty) return const SizedBox.shrink();
    final others = [
      for (final c
          in ref.watch(coursesProvider(CourseQuery(category: cat))).value ??
              const <Course>[])
        if (c.id != course.id) c,
    ].take(3).toList();
    if (others.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.moreInCategory(cat),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          for (final c in others)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: CourseCard(
                c,
                onTap: () => context.push('/course/${c.key}'),
              ),
            ),
        ],
      ),
    );
  }
}

class MyLearningScreen extends ConsumerStatefulWidget {
  const MyLearningScreen({super.key});
  @override
  ConsumerState<MyLearningScreen> createState() => _MyLearningState();
}

enum _LearnTab { all, inProgress, completed }

class _MyLearningState extends ConsumerState<MyLearningScreen> {
  _LearnTab _tab = _LearnTab.all;

  bool _done(Enrollment e) =>
      e.progress >= 100 || e.status.toUpperCase() == 'COMPLETED';

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).value;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.l10n.myLearning)),
        body: SignInPrompt(
          message: context.l10n.signInToSeeCourses,
          onSignIn: () => goToLogin(context),
        ),
      );
    }
    final list = ref.watch(myEnrollmentsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.myLearning)),
      body: list.when(
        loading: () => const SkeletonList(height: 72),
        error: (e, _) =>
            ErrorState(e, onRetry: () => ref.invalidate(myEnrollmentsProvider)),
        data: (page) {
          final shown = switch (_tab) {
            _LearnTab.all => page,
            _LearnTab.inProgress => page.copyWith(
              items: [
                for (final e in page.items)
                  if (!_done(e)) e,
              ],
            ),
            _LearnTab.completed => page.copyWith(
              items: [
                for (final e in page.items)
                  if (_done(e)) e,
              ],
            ),
          };
          // Nothing in this tab yet but more pages exist: keep loading.
          if (shown.items.isEmpty && !page.last && !page.loadingMore) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) ref.read(myEnrollmentsProvider.notifier).loadMore();
            });
          }
          final l = context.l10n;
          return PagedListView<Enrollment>(
            adaptive: true,
            state: shown,
            header: [
              // Hidden until there is something to filter.
              if (page.items.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      for (final e in {
                        _LearnTab.all: l.tabAll,
                        _LearnTab.inProgress: l.tabInProgress,
                        _LearnTab.completed: l.tabCompleted,
                      }.entries)
                        ChoiceChip(
                          label: Text(e.value),
                          selected: _tab == e.key,
                          onSelected: (_) => setState(() => _tab = e.key),
                        ),
                    ],
                  ),
                ),
            ],
            onRefresh: () async {
              ref.invalidate(myEnrollmentsProvider);
              await ref.read(myEnrollmentsProvider.future);
            },
            onLoadMore: () =>
                ref.read(myEnrollmentsProvider.notifier).loadMore(),
            itemBuilder: (_, e) => _EnrollmentTile(e),
            empty: page.items.isEmpty
                ? EmptyState(
                    icon: Icons.school_outlined,
                    message: l.notEnrolledYet,
                    actionLabel: l.browseCourses,
                    onAction: () => context.go('/explore'),
                  )
                : EmptyState(icon: Icons.school_outlined, message: l.noneInTab),
          );
        },
      ),
    );
  }
}
