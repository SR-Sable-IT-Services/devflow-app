import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';

import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';

/// Result of `GET /certificates/verify/{number}` (public, always HTTP 200).
class CertificateCheck {
  const CertificateCheck({
    required this.valid,
    required this.number,
    this.studentName,
    this.courseName,
    this.issuedDate,
  });

  final bool valid;
  final String number;
  final String? studentName, courseName, issuedDate;

  factory CertificateCheck.fromJson(Map<String, dynamic> j, String asked) {
    String? s(String k) =>
        j[k] is String && (j[k] as String).isNotEmpty ? j[k] as String : null;
    return CertificateCheck(
      valid: j['valid'] == true,
      number: s('certificateNumber') ?? asked,
      studentName: s('studentName'),
      courseName: s('courseName'),
      issuedDate: s('issuedDate'),
    );
  }
}

/// Accepts `CERT-3F9A1B2C4D5E`, in any case, or a full verify link.
String? parseCertificateNumber(String input) {
  final m = RegExp(
    r'CERT-[0-9A-F]{12}',
    caseSensitive: false,
  ).firstMatch(input.trim());
  return m?.group(0)!.toUpperCase();
}

final certificateCheckProvider = FutureProvider.autoDispose
    .family<CertificateCheck, String>((ref, number) async {
      final data = await ref
          .watch(apiClientProvider)
          .get('/certificates/verify/${Uri.encodeComponent(number)}');
      return CertificateCheck.fromJson(
        data is Map<String, dynamic> ? data : const {},
        number,
      );
    });

class VerifyCertificateScreen extends ConsumerStatefulWidget {
  const VerifyCertificateScreen({super.key, this.number});
  final String? number;
  @override
  ConsumerState<VerifyCertificateScreen> createState() => _VerifyState();
}

class _VerifyState extends ConsumerState<VerifyCertificateScreen> {
  late final _input = TextEditingController(text: widget.number);
  late String? _number = widget.number == null
      ? null
      : parseCertificateNumber(widget.number!);
  String? _error;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _check() {
    final n = parseCertificateNumber(_input.text);
    setState(() {
      _number = n;
      _error = n == null ? context.l10n.enterCertNumber : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final n = _number;
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.verifyACertificate)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _input,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _check(),
            decoration: InputDecoration(
              labelText: context.l10n.certNumberOrLink,
              errorText: _error,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: _check, child: Text(context.l10n.verify)),
          const SizedBox(height: 20),
          if (n != null) _Result(n),
        ],
      ),
    );
  }
}

class _Result extends ConsumerWidget {
  const _Result(this.number);
  final String number;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(certificateCheckProvider(number));
    return r.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Column(
        children: [
          Text('$e'),
          TextButton(
            onPressed: () => ref.invalidate(certificateCheckProvider(number)),
            child: Text(context.l10n.tryAgain),
          ),
        ],
      ),
      data: (c) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Semantics(
            liveRegion: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      c.valid ? Icons.verified_outlined : Icons.error_outline,
                      color: c.valid
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.error,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      c.valid
                          ? context.l10n.validCertificate
                          : context.l10n.notFound,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(c.number),
                if (c.valid) ...[
                  if (c.studentName != null)
                    Text(context.l10n.awardedTo(c.studentName!)),
                  if (c.courseName != null)
                    Text(context.l10n.forCourse(c.courseName!)),
                  if (c.issuedDate != null)
                    Text(context.l10n.issuedOn(c.issuedDate!)),
                ] else
                  Text(context.l10n.certNotExists),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
