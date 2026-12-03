import 'package:bluvault/design/bv_theme.dart';
import 'package:bluvault/features/lock/ui/setup_pin_screen.dart';
import 'package:bluvault/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Common phone sizes (logical pixels), incl. the 1080×1920 @420 dpi
  // Play Store screenshot device.
  const sizes = [
    Size(320, 568),
    Size(360, 640),
    Size(375, 667),
    Size(411.4, 731.4),
    Size(440, 956),
  ];

  for (final lang in ['en', 'de']) {
    for (final size in sizes) {
      testWidgets(
        'PIN setup screen fits without overflow ($lang, ${size.width}×${size.height})',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(
            MaterialApp(
              theme: BvTheme.light(),
              locale: Locale(lang),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const SetupPinScreen(),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
