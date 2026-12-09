import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards the app-size work: a new heavy asset or a re-added full font fails
/// here instead of silently growing the download.
void main() {
  int size(String p) => File(p).lengthSync();

  test('bundled fonts stay subsetted (< 450 KB in total)', () {
    final total = [
      'assets/fonts/Inter.ttf',
      'assets/fonts/BricolageGrotesque.ttf',
      'assets/fonts/JetBrainsMono.ttf',
    ].map(size).reduce((a, b) => a + b);
    expect(total, lessThan(450 * 1024));
  });

  test('all assets together stay small (< 1 MB)', () {
    final total = Directory('assets')
        .listSync(recursive: true)
        .whereType<File>()
        .map((f) => f.lengthSync())
        .fold<int>(0, (a, b) => a + b);
    expect(total, lessThan(1024 * 1024));
  });

  test('unused packages are not bundled', () {
    final pub = File('pubspec.yaml').readAsStringSync();
    expect(pub.contains('cupertino_icons'), isFalse);
  });

  test('nothing slow runs before the first frame', () {
    // main() may only await SharedPreferences (needed for the first redirect).
    // Anything else (network, secure storage, config) must stay lazy.
    final src = File('lib/main.dart').readAsStringSync();
    final main = src.substring(0, src.indexOf('void registerFontLicenses'));
    final awaits = RegExp(r'await ([^;]+);').allMatches(main).map((m) => m[1]);
    expect(awaits.toList(), ['SharedPreferences.getInstance()']);
  });
}
