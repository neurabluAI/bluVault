import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'scenes.dart';

void main() {
  for (final scene in goldenScenes) {
    for (final dark in [false, true]) {
      for (final lang in ['en', 'de']) {
        final name = '${scene.name}_${dark ? 'dark' : 'light'}_$lang';
        testWidgets(name, (tester) async {
          tester.view.physicalSize = phoneSize;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(
            sceneApp(scene, dark: dark, locale: Locale(lang)),
          );
          await tester.pump(const Duration(milliseconds: 300));
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/$name.png'),
          );
          // Unmount so timers (lockout ticker, drive idle) stop.
          await tester.pumpWidget(const SizedBox());
        });
      }
    }
  }

  for (final scene in ipadScenes) {
    for (final (orientation, size) in [
      ('portrait', ipadPortrait),
      if (scene.name == 'home') ('landscape', ipadLandscape),
    ]) {
      final name = 'ipad_${scene.name}_$orientation';
      testWidgets(name, (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          sceneApp(scene, dark: false, locale: const Locale('en')),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/$name.png'),
        );
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}
