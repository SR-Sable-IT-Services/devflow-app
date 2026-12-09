import 'package:material_ui/material_ui.dart';

/// At or above this width (tablet, landscape) navigation moves to a side rail.
const wideLayoutWidth = 840.0;

/// Widest the app's content grows. Beyond this, long lines and stretched
/// cards get hard to read, so the app is centred on a plain background.
const maxContentWidth = 1100.0;

class ReadableWidth extends StatelessWidget {
  const ReadableWidth({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) => c.maxWidth <= maxContentWidth
        ? child
        : ColoredBox(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: maxContentWidth),
                child: child,
              ),
            ),
          ),
  );
}
