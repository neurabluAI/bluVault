import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobilevault/app.dart';
import 'package:mobilevault/features/lock/ui/setup_pin_screen.dart';
import 'package:mobilevault/features/lock/ui/unlock_screen.dart';
import 'package:mobilevault/features/vault/ui/vault_home_screen.dart';
import 'package:mobilevault/utils/crypto_service.dart';

import 'helpers/fakes.dart';

/// Lets real async work (isolates, file I/O) run until [until] matches
/// (or a few rounds pass when no finder is given), then rebuilds.
Future<void> settleReal(WidgetTester tester, {Finder? until}) async {
  for (var i = 0; i < 200; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
    if (until == null ? i >= 5 : until.evaluate().isNotEmpty) return;
  }
}

Future<void> enterPin(WidgetTester tester, String pin, {Finder? until}) async {
  for (final digit in pin.split('')) {
    await tester.tap(find.widgetWithText(FilledButton, digit));
    await tester.pump();
  }
  await settleReal(tester, until: until);
}

void main() {
  tearDown(deleteTempDirs);

  testWidgets('setup, write a note, lock, wrong PIN, unlock', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final storage = (await tester.runAsync(tempStorage))!;
    await tester.pumpWidget(
      MobileVaultApp(
        store: InMemorySecureStore(),
        storage: storage,
        crypto: CryptoService(),
        kdfParams: fastKdf,
      ),
    );
    await settleReal(tester, until: find.byType(SetupPinScreen));
    expect(find.byType(SetupPinScreen), findsOneWidget);

    // A too simple PIN is rejected.
    await enterPin(tester, '111111');
    expect(
      find.text('This PIN is too easy to guess. Choose another one.'),
      findsOneWidget,
    );

    await enterPin(tester, '482915');
    expect(find.text('Enter your PIN again'), findsOneWidget);
    await enterPin(tester, '482915', until: find.byType(VaultHomeScreen));
    await settleReal(tester);
    expect(find.byType(VaultHomeScreen), findsOneWidget);
    expect(find.text('No notes yet. Tap + to add one.'), findsOneWidget);

    // Write a note; it autosaves.
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Bank');
    await tester.pump(const Duration(seconds: 1));
    await settleReal(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await settleReal(tester, until: find.text('Bank'));
    expect(find.text('Bank'), findsOneWidget);

    // Lock: the vault UI is gone.
    await tester.tap(find.byTooltip('Lock now'));
    await settleReal(tester, until: find.byType(UnlockScreen));
    expect(find.byType(UnlockScreen), findsOneWidget);
    expect(find.byType(VaultHomeScreen), findsNothing);
    expect(find.text('Bank'), findsNothing);

    await enterPin(tester, '000001', until: find.text('Wrong PIN.'));
    expect(find.text('Wrong PIN.'), findsOneWidget);
    expect(find.byType(UnlockScreen), findsOneWidget);

    await enterPin(tester, '482915', until: find.text('Bank'));
    expect(find.byType(VaultHomeScreen), findsOneWidget);
    expect(find.text('Bank'), findsOneWidget);
  });
}
