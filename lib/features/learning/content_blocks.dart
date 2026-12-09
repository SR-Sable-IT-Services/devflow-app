// The Markdown package reads Flutter's own Material theme, so one import of it
// is needed here despite the deprecation.
// ignore_for_file: deprecated_member_use
import '../../l10n/l10n.dart';

import 'package:flutter/material.dart' as fm show Theme, ThemeData;
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../../core/theme.dart';
import 'learning_models.dart';

/// Server content is sanitised, but treat it as untrusted: Markdown is
/// rendered natively (raw HTML is not rendered) and EMBEDDED blocks are not
/// executed at all.
class ContentBlockView extends StatelessWidget {
  const ContentBlockView(this.block, {super.key, this.onOpenWeb});
  final ContentBlock block;

  /// Opens this lesson on the website (for blocks the app does not render).
  final VoidCallback? onOpenWeb;

  @override
  Widget build(BuildContext context) {
    final b = block;
    switch (b.type) {
      case BlockType.text:
        final scheme = Theme.of(context).colorScheme;
        // flutter_markdown_plus reads Flutter's own Material theme, not this
        // app's (a different ThemeData type), so it came out light-themed:
        // 1.1:1 contrast in dark mode. Give it a matching theme.
        final md = fm.ThemeData(
          brightness: scheme.brightness,
          fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
        );
        final themed = md.copyWith(
          textTheme: md.textTheme.apply(
            bodyColor: scheme.onSurface,
            displayColor: scheme.onSurface,
          ),
        );
        return fm.Theme(
          data: themed,
          child: Builder(
            builder: (ctx) => MarkdownBody(
              data: b.body ?? '',
              selectable: true,
              styleSheet: MarkdownStyleSheet.fromTheme(fm.Theme.of(ctx))
                  .copyWith(
                    // Inline code at the body size (the default is much smaller).
                    code: TextStyle(
                      fontFamily: DfFonts.mono,
                      fontSize: 14,
                      color: scheme.onSurface,
                      backgroundColor: scheme.onSurface.withValues(alpha: 0.08),
                    ),
                  ),
              onTapLink: (_, href, _) => openExternal(href),
            ),
          ),
        );
      case BlockType.image:
        if (b.mediaUrl == null) return const SizedBox.shrink();
        return Semantics(
          label: b.body,
          image: true,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.network(
              b.mediaUrl!,
              fit: BoxFit.fitWidth,
              errorBuilder: (_, _, _) => Text(context.l10n.imageUnavailable),
            ),
          ),
        );
      case BlockType.code:
        return CodeBlockView(b.body ?? '', language: b.language);
      case BlockType.video:
        return VideoBlockView(b.mediaUrl);
      case BlockType.file:
        return OutlinedButton.icon(
          onPressed: () => openExternal(b.mediaUrl),
          icon: const Icon(Icons.picture_as_pdf_outlined),
          label: Text(
            b.body?.isNotEmpty == true ? b.body! : context.l10n.openAttachment,
          ),
        );
      case BlockType.embedded:
        // Instructor-authored HTML is never rendered in the app (no WebView,
        // no script execution); point to the web page instead.
        return Card(
          child: ListTile(
            leading: const Icon(Icons.open_in_browser),
            title: Text(context.l10n.interactiveContent),
            subtitle: Text(context.l10n.bestOnWeb),
            onTap: onOpenWeb,
          ),
        );
      case BlockType.unknown:
        return const SizedBox.shrink();
    }
  }
}

Future<void> openExternal(String? url) async {
  final uri = url == null ? null : Uri.tryParse(url);
  if (uri == null || !(uri.scheme == 'https' || uri.scheme == 'http')) return;
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

class CodeBlockView extends StatelessWidget {
  const CodeBlockView(this.code, {super.key, this.language});
  final String code;
  final String? language;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF0B1020) : const Color(0xFF111827),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 12, top: 4),
            child: Row(
              children: [
                Text(
                  language ?? 'code',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const Spacer(),
                IconButton(
                  tooltip: context.l10n.copyCode,
                  icon: const Icon(Icons.copy, size: 18, color: Colors.white70),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: code));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(context.l10n.copied)),
                    );
                  },
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: SelectableText(
              code,
              style: const TextStyle(
                fontFamily: DfFonts.mono,
                color: Colors.white,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class VideoBlockView extends StatefulWidget {
  const VideoBlockView(this.url, {super.key});
  final String? url;
  @override
  State<VideoBlockView> createState() => _VideoState();
}

class _VideoState extends State<VideoBlockView> {
  YoutubePlayerController? _c;

  @override
  void initState() {
    super.initState();
    final id = widget.url == null
        ? null
        : YoutubePlayerController.convertUrlToId(widget.url!);
    if (id != null) _c = YoutubePlayerController.fromVideoId(videoId: id);
  }

  @override
  void dispose() {
    _c?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_c != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: YoutubePlayer(controller: _c!, aspectRatio: 16 / 9),
      );
    }
    return OutlinedButton.icon(
      onPressed: () => openExternal(widget.url),
      icon: const Icon(Icons.play_circle_outline),
      label: Text(context.l10n.watchVideo),
    );
  }
}
