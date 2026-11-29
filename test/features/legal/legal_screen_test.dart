import 'package:bluvault/design/bv_theme.dart';
import 'package:bluvault/features/legal/data/legal_document.dart';
import 'package:bluvault/features/legal/ui/legal_document_screen.dart';
import 'package:bluvault/l10n/generated/app_localizations.dart';
import 'package:bluvault/l10n/locale_resolution.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget app(Locale deviceLocale, LegalDocument doc) => MaterialApp(
  theme: BvTheme.light(),
  locale: deviceLocale,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  localeListResolutionCallback: (preferred, supported) =>
      resolveAppLocale(preferred, supported),
  home: LegalDocumentScreen(document: doc),
);

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
}

void main() {
  testWidgets('German device shows the German Impressum', (tester) async {
    await tester.pumpWidget(
      app(const Locale('de', 'DE'), LegalDocument.imprint),
    );
    await settle(tester);
    expect(find.text('Impressum'), findsWidgets); // nav title and heading
    expect(
      find.textContaining('Inhaber der Website', findRichText: true),
      findsOneWidget,
    );
    // At the end of the text.
    await tester.scrollUntilVisible(find.text('Online ansehen'), 600);
    expect(find.text('Online ansehen'), findsOneWidget);
  });

  testWidgets('Spanish device falls back to English', (tester) async {
    await tester.pumpWidget(
      app(const Locale('es', 'ES'), LegalDocument.privacy),
    );
    await settle(tester);
    expect(
      find.textContaining('Privacy Policy – BluVault App', findRichText: true),
      findsOneWidget,
    );
    // At the end of the text.
    await tester.scrollUntilVisible(find.text('View online'), 600);
    expect(find.text('View online'), findsOneWidget);
  });
}
