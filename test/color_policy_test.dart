import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maternal_health_care/design.dart';

// Includes very pale shades. Neutral greys, blue, green and amber are allowed.
bool forbiddenColor(Color color) {
  final hsv = HSVColor.fromColor(color);
  return color.a > 0 &&
      hsv.saturation >= .08 &&
      hsv.value >= .15 &&
      (hsv.hue < 25 || hsv.hue >= 285);
}

Iterable<File> filesUnder(String path) => Directory(path).existsSync()
    ? Directory(path).listSync(recursive: true).whereType<File>()
    : const Iterable<File>.empty();

Future<(int, int)> pixelCounts(ui.Image image) async {
  final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  var forbidden = 0;
  var blue = 0;
  for (var i = 0; i < data.lengthInBytes; i += 4) {
    final color = Color.fromARGB(
      data.getUint8(i + 3),
      data.getUint8(i),
      data.getUint8(i + 1),
      data.getUint8(i + 2),
    );
    if (forbiddenColor(color)) forbidden++;
    final hsv = HSVColor.fromColor(color);
    if (color.a > 0 &&
        hsv.saturation > .3 &&
        hsv.hue >= 180 &&
        hsv.hue <= 260) {
      blue++;
    }
  }
  return (forbidden, blue);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Application and native sources contain no forbidden color tokens', () {
    final failures = <String>[];
    final hex = RegExp(
      r'0x([0-9a-fA-F]{8})\b|#([0-9a-fA-F]{8}|[0-9a-fA-F]{6}|[0-9a-fA-F]{3})\b',
    );
    final named = RegExp(
      r'\bColors\.(?:red|pink|purple|deepPurple)(?:Accent)?\b|'
      r'\b(?:AppColors\.red|WebsiteColors\.danger)\b|'
      r'\bCupertinoColors\.(?:systemRed|systemPink|systemPurple)\b',
    );
    for (final root in ['lib', 'android/app/src', 'ios/Runner', 'assets']) {
      for (final file in filesUnder(root)) {
        if (!RegExp(r'\.(dart|xml|json|plist|swift|kt|svg|css)$')
            .hasMatch(file.path)) {
          continue;
        }
        final source = file.readAsStringSync();
        if (named.hasMatch(source)) {
          failures.add('${file.path}: forbidden named color');
        }
        // All pull-to-refresh controls must use the explicit shared palette.
        if (RegExp(r'\bRefreshIndicator(?:\.adaptive)?\s*\(')
            .hasMatch(source)) {
          failures.add('${file.path}: use AppRefreshIndicator');
        }
        for (final match in hex.allMatches(source)) {
          var value = match.group(1) ?? match.group(2)!;
          if (value.length == 3) {
            value = value.split('').map((c) => '$c$c').join();
          }
          if (value.length == 6) value = 'FF$value';
          if (forbiddenColor(Color(int.parse(value, radix: 16)))) {
            failures.add('${file.path}: ${match.group(0)}');
          }
        }
      }
    }
    expect(failures, isEmpty, reason: failures.join('\n'));
  });

  test(
    'Resolved theme including error and progress roles follows color policy',
    () {
      final theme = buildTheme();
      for (final object in [
        theme,
        theme.colorScheme,
        theme.progressIndicatorTheme,
      ]) {
        for (final property in object.toDiagnosticsNode().getProperties()) {
          if (property.value case final Color color) {
            expect(
              forbiddenColor(color),
              isFalse,
              reason: '${property.name}: $color',
            );
          }
        }
      }
      expect(theme.progressIndicatorTheme.color, AppColors.blue);
      expect(
        theme.progressIndicatorTheme.refreshBackgroundColor,
        AppColors.surface,
      );
      expect(theme.inputDecorationTheme.errorStyle?.color, AppColors.blue);
      expect(theme.colorScheme.error, AppColors.blue);
    },
  );

  testWidgets(
    'Pull and active refresh render blue without pink or red pixels',
    (tester) async {
      final completion = Completer<void>();
      final boundaryKey = GlobalKey();
      var refreshCount = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: RepaintBoundary(
            key: boundaryKey,
            child: Scaffold(
              body: AppRefreshIndicator(
                onRefresh: () {
                  refreshCount++;
                  return completion.future;
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [SizedBox(height: 1200)],
                ),
              ),
            ),
          ),
        ),
      );
      Future<void> checkPixels() async {
        final boundary =
            boundaryKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final counts = await tester.runAsync(() async {
          final image = await boundary.toImage();
          try {
            return await pixelCounts(image);
          } finally {
            image.dispose();
          }
        });
        expect(counts!.$1, 0);
        expect(counts.$2, greaterThan(10));
      }

      final gesture = await tester.startGesture(const Offset(200, 100));
      await gesture.moveBy(const Offset(0, 320));
      await tester.pump(const Duration(milliseconds: 350));
      await gesture.moveBy(const Offset(0, 20));
      await tester.pump();
      await checkPixels();
      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(refreshCount, 1);
      await checkPixels();
      completion.complete();
      await tester.pumpAndSettle();
      expect(find.byType(RefreshProgressIndicator), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
