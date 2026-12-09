import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../core/api/api_exception.dart';

/// Grey placeholder rows that pulse. Used instead of a spinner for lists
/// (a spinner is only for sub-second inline waits). Pulsing stops when the OS
/// asks to reduce motion.
class SkeletonList extends StatefulWidget {
  const SkeletonList({super.key, this.count = 5, this.height = 96});
  final int count;
  final double height;
  @override
  State<SkeletonList> createState() => _SkeletonState();
}

class _SkeletonState extends State<SkeletonList>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    lowerBound: 0.45,
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    if (still && _c.isAnimating) _c.stop();
    final base = Theme.of(context).colorScheme.onSurface
        .withValues(alpha: 0.08);
    return Semantics(
      label: context.l10n.loading,
      liveRegion: true,
      child: ExcludeSemantics(
        child: ListView.separated(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          itemCount: widget.count,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, _) => FadeTransition(
            opacity: still ? const AlwaysStoppedAnimation(1) : _c,
            child: Container(
              height: widget.height,
              decoration: BoxDecoration(
                color: base,
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.icon,
  });
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 40, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 12),
          ],
          Text(message, textAlign: TextAlign.center),
          if (actionLabel != null) ...[
            const SizedBox(height: 16),
            FilledButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    ),
  );
}

/// Message for any failure. Network problems get their own wording, and every
/// error offers a retry when the caller can provide one.
class ErrorState extends StatelessWidget {
  const ErrorState(this.error, {super.key, this.onRetry});
  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final offline =
        error is ApiException &&
        (error as ApiException).message.startsWith('No connection');
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Semantics(
          liveRegion: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                offline ? Icons.wifi_off : Icons.error_outline,
                size: 40,
                color: Theme.of(context).colorScheme.outline,
              ),
              const SizedBox(height: 12),
              Text(
                error is ApiException
                    ? (error as ApiException).message
                    : context.l10n.errorGeneric,
                textAlign: TextAlign.center,
              ),
              if (onRetry != null) ...[
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: onRetry,
                  child: Text(context.l10n.tryAgain),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
