import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

/// Opens the system share sheet. A provider so tests can replace it.
typedef ShareText = Future<void> Function(String text, {String? subject});

final shareTextProvider = Provider<ShareText>(
  (ref) =>
      (text, {subject}) =>
          SharePlus.instance.share(ShareParams(text: text, subject: subject)),
);
