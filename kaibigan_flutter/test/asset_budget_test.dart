import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaibigan_flutter/core/widgets/cozy_asset_image.dart';

/// Keeps the app small. The original art exports were up to 17 MB each and
/// made the bundle about 270 MB; see brain/60-backlog (epic E2).
void main() {
  const imageBudgetBytes = 500 * 1024;
  const imageExtensions = {'.png', '.webp', '.jpg', '.jpeg'};

  Iterable<File> bundledFiles() => Directory('assets')
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => !file.path.endsWith('.md'));

  String extensionOf(String path) {
    final dot = path.lastIndexOf('.');
    return dot < 0 ? '' : path.substring(dot).toLowerCase();
  }

  test('no bundled image is over 500 KB', () {
    final oversized = [
      for (final file in bundledFiles())
        if (imageExtensions.contains(extensionOf(file.path)) &&
            file.lengthSync() > imageBudgetBytes)
          '${file.path} (${file.lengthSync() ~/ 1024} KB)',
    ];
    expect(oversized, isEmpty,
        reason: 'Run `python3 tool/optimize_assets.py` to shrink new art.');
  });

  test('all bundled assets stay under 25 MB', () {
    final total =
        bundledFiles().fold<int>(0, (sum, file) => sum + file.lengthSync());
    expect(total, lessThan(25 * 1024 * 1024));
  });

  test('every literal asset path in lib/ exists', () {
    final pattern =
        RegExp(r"""['"](assets/[^'"$]+\.(?:png|webp|jpg|wav))['"]""");
    final missing = <String>[];
    for (final file in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))) {
      for (final match in pattern.allMatches(file.readAsStringSync())) {
        final path = match.group(1)!;
        if (!File(path).existsSync()) missing.add('$path (${file.path})');
      }
    }
    expect(missing, isEmpty);
  });

  group('CozyAssetImage decode width', () {
    test('uses the longer side in physical pixels', () {
      expect(
        CozyAssetImage.decodeWidthFor(
            width: 160, height: 121, devicePixelRatio: 3),
        480,
      );
      expect(
        CozyAssetImage.decodeWidthFor(
            width: 90, height: 140, devicePixelRatio: 2),
        280,
      );
    });

    test('ignores unbounded sides and caps the decode size', () {
      expect(
        CozyAssetImage.decodeWidthFor(
            width: double.infinity, height: 100, devicePixelRatio: 2),
        200,
      );
      expect(
        CozyAssetImage.decodeWidthFor(
            width: 900, height: 900, devicePixelRatio: 3),
        CozyAssetImage.maxDecodeWidth,
      );
      expect(
        CozyAssetImage.decodeWidthFor(devicePixelRatio: 3),
        isNull,
      );
    });
  });

  testWidgets('shows the placeholder colour, then the art, without errors',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Center(
        child: CozyAssetImage(
          'assets/mascots/kai-welcoming.webp',
          width: 120,
          height: 120,
          placeholderColor: Color(0xFFFFE7A3),
        ),
      ),
    ));
    expect(find.byType(Image), findsOneWidget);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
