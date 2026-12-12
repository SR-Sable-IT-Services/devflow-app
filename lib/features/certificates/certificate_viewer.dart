import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfx/pdfx.dart';
import 'package:share_plus/share_plus.dart';

import '../../l10n/l10n.dart';
import '../../shared/states.dart';
import '../../shared/widgets.dart';
import '../learning/content_blocks.dart' show openExternal;
import 'certificates.dart';

/// Shows a downloaded certificate PDF and turns it into a picture. A provider
/// so tests can replace the native PDF code.
abstract class CertificateRenderer {
  /// A pinch-zoomable view of the first page.
  Widget view(File pdf);

  /// The first page as a high-resolution PNG next to the PDF.
  Future<File> toPng(File pdf);
}

class PdfxCertificateRenderer implements CertificateRenderer {
  const PdfxCertificateRenderer();

  @override
  Widget view(File pdf) => _PdfPage(pdf);

  @override
  Future<File> toPng(File pdf) async {
    final doc = await PdfDocument.openFile(pdf.path);
    try {
      final page = await doc.getPage(1);
      try {
        // 3x the PDF's point size keeps text sharp on a phone and when posted.
        final img = await page.render(
          width: page.width * 3,
          height: page.height * 3,
          format: PdfPageImageFormat.png,
          backgroundColor: '#FFFFFF',
        );
        if (img == null) throw StateError('render failed');
        final out = File(pdf.path.replaceFirst(RegExp(r'\.pdf$'), '.png'));
        return await out.writeAsBytes(img.bytes);
      } finally {
        await page.close();
      }
    } finally {
      await doc.close();
    }
  }
}

final certificateRendererProvider = Provider<CertificateRenderer>(
  (ref) => const PdfxCertificateRenderer(),
);

class _PdfPage extends StatefulWidget {
  const _PdfPage(this.file);
  final File file;
  @override
  State<_PdfPage> createState() => _PdfPageState();
}

class _PdfPageState extends State<_PdfPage> {
  late final PdfControllerPinch _c = PdfControllerPinch(
    document: PdfDocument.openFile(widget.file.path),
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PdfViewPinch(controller: _c);
}

/// LinkedIn's "add to profile" form, pre-filled. (Public URL, no API key.)
Uri linkedInAddCertUri(Certificate c) {
  final d = c.issuedAt;
  return Uri.https('www.linkedin.com', '/profile/add', {
    'startTask': 'CERTIFICATION_NAME',
    'name': c.courseTitle,
    'organizationName': 'Dev Flow Academy',
    if (d != null) ...{'issueYear': '${d.year}', 'issueMonth': '${d.month}'},
    'certUrl': c.verifyUrl,
    'certId': c.number,
  });
}

class CertificateViewerScreen extends ConsumerStatefulWidget {
  const CertificateViewerScreen(this.number, {super.key});
  final String number;
  @override
  ConsumerState<CertificateViewerScreen> createState() => _ViewerState();
}

class _ViewerState extends ConsumerState<CertificateViewerScreen> {
  late Future<File> _pdf = _load();
  bool _busy = false;

  Future<File> _load() =>
      ref.read(certificateRepositoryProvider).download(widget.number);

  Certificate _cert() {
    final l = ref.read(certificatesProvider).value ?? const [];
    return l.where((c) => c.number == widget.number).firstOrNull ??
        Certificate(widget.number, context.l10n.certificates, null);
  }

  Future<void> _run(Future<void> Function() job) async {
    setState(() => _busy = true);
    try {
      await job();
    } catch (e) {
      if (mounted) showMessage(context, errorText(e, context));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sharePdf(File pdf) => _run(() async {
    final c = _cert();
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(pdf.path, mimeType: 'application/pdf')],
        subject: c.courseTitle,
        text: context.l10n.verifyLine(c.verifyUrl),
      ),
    );
  });

  Future<void> _shareImage(File pdf) => _run(() async {
    final c = _cert();
    final text = context.l10n.verifyLine(c.verifyUrl);
    final png = await ref.read(certificateRendererProvider).toPng(pdf);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(png.path, mimeType: 'image/png')],
        subject: c.courseTitle,
        text: text,
      ),
    );
  });

  Future<void> _linkedIn() => _run(() async {
    await openExternal(linkedInAddCertUri(_cert()).toString());
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    // Subscribe so the title fills in once the list has loaded (it may not
    // have, e.g. when arriving from the course-complete screen).
    ref.watch(certificatesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(_cert().courseTitle)),
      body: FutureBuilder<File>(
        future: _pdf,
        builder: (context, snap) {
          if (snap.hasError) {
            return ErrorState(
              snap.error!,
              onRetry: () => setState(() => _pdf = _load()),
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final pdf = snap.data!;
          return Column(
            children: [
              Expanded(child: ref.watch(certificateRendererProvider).view(pdf)),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      FilledButton.icon(
                        onPressed: _busy ? null : () => _sharePdf(pdf),
                        icon: const Icon(Icons.picture_as_pdf_outlined),
                        label: Text(l.sharePdf),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: _busy ? null : () => _shareImage(pdf),
                        icon: const Icon(Icons.image_outlined),
                        label: Text(l.shareImage),
                      ),
                      OutlinedButton.icon(
                        onPressed: _busy ? null : _linkedIn,
                        icon: const Icon(Icons.work_outline),
                        label: Text(l.addToLinkedIn),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
