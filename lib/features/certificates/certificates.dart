import 'dart:io';

import '../../l10n/l10n.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/api/api_client.dart';
import '../../core/config.dart';
import '../../core/providers.dart';
import '../../shared/states.dart';
import '../../shared/widgets.dart';
import '../../shared/nav.dart';
import '../auth/auth_controller.dart';

class Certificate {
  const Certificate(
    this.number,
    this.courseTitle,
    this.issuedAt, [
    this.serverVerifyUrl,
    this.courseId,
  ]);
  final String number, courseTitle;
  final String? courseId;
  final DateTime? issuedAt;
  final String? serverVerifyUrl;

  /// Public verification page. `pdfUrl` from the API is an internal server
  /// path and is never used.
  String get verifyUrl =>
      serverVerifyUrl ?? '${AppConfig.siteUrl}/verify/$number';

  factory Certificate.fromJson(Map<String, dynamic> j) {
    String pick(List<String> keys, String fallback) {
      for (final k in keys) {
        final v = j[k];
        if (v is String && v.isNotEmpty) return v;
      }
      return fallback;
    }

    return Certificate(
      pick(['certificateNumber', 'number'], ''),
      pick(['courseTitle', 'courseName', 'title'], 'Certificate'),
      DateTime.tryParse(pick(['issuedAt', 'issueDate', 'createdAt'], '')),
      j['verifyUrl'] as String?,
      j['courseId'] as String?,
    );
  }
}

class CertificateRepository {
  CertificateRepository(this._api);
  final ApiClient _api;

  Future<List<Certificate>> mine() async =>
      asObjectList(await _api.get('/learning/certificates'))
          .map(Certificate.fromJson)
          .where((c) => c.number.isNotEmpty)
          .toList();

  /// Downloads the PDF into the temp folder and returns the file.
  Future<File> download(String number) async {
    final bytes = await _api.getBytes(
      '/certificates/$number',
      expectContentType: 'application/pdf',
    );
    final dir = await getTemporaryDirectory();
    final safe = number.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    return File('${dir.path}/certificate-$safe.pdf').writeAsBytes(bytes);
  }
}

final certificateRepositoryProvider = Provider<CertificateRepository>(
  (ref) => CertificateRepository(ref.watch(apiClientProvider)),
);

final certificatesProvider = FutureProvider<List<Certificate>>(
  (ref) => ref.watch(certificateRepositoryProvider).mine(),
);

class CertificatesScreen extends ConsumerStatefulWidget {
  const CertificatesScreen({super.key});
  @override
  ConsumerState<CertificatesScreen> createState() => _CertsState();
}

class _CertsState extends ConsumerState<CertificatesScreen> {
  String? _busy;

  Future<void> _share(Certificate c) async {
    setState(() => _busy = c.number);
    final verifyText = context.l10n.verifyLine(c.verifyUrl);
    try {
      final f = await ref
          .read(certificateRepositoryProvider)
          .download(c.number);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(f.path, mimeType: 'application/pdf')],
          subject: c.courseTitle,
          text: verifyText,
        ),
      );
    } catch (e) {
      if (mounted) showMessage(context, errorText(e, context));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(authProvider).value == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.l10n.certificates)),
        body: SignInPrompt(
          message: context.l10n.signInToSeeCertificates,
          onSignIn: () => goToLogin(context),
        ),
      );
    }
    final list = ref.watch(certificatesProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.certificates),
        actions: [
          IconButton(
            tooltip: context.l10n.verifyACertificate,
            icon: const Icon(Icons.fact_check_outlined),
            onPressed: () => context.push('/verify'),
          ),
        ],
      ),
      body: list.when(
        loading: () => const SkeletonList(height: 72),
        error: (e, _) =>
            ErrorState(e, onRetry: () => ref.invalidate(certificatesProvider)),
        data: (l) => l.isEmpty
            ? EmptyState(
                icon: Icons.workspace_premium_outlined,
                message: context.l10n.noCertificatesYet,
                actionLabel: context.l10n.browseCourses,
                onAction: () => context.go('/explore'),
              )
            : RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(certificatesProvider);
                  await ref.read(certificatesProvider.future);
                },
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    for (final c in l)
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.workspace_premium_outlined),
                          onTap: () => context.push('/certificate/${c.number}'),
                          title: Text(c.courseTitle),
                          subtitle: Text(
                            c.issuedAt == null
                                ? c.number
                                : '${c.number} · ${c.issuedAt!.toIso8601String().substring(0, 10)}',
                          ),
                          trailing: _busy == c.number
                              ? const SizedBox.square(
                                  dimension: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : IconButton(
                                  tooltip: context.l10n.downloadOrSharePdf,
                                  icon: const Icon(Icons.ios_share),
                                  onPressed: () => _share(c),
                                ),
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}
