import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'dart:io';

import 'package:bluvault/app.dart';
import 'package:bluvault/features/lock/data/biometric_unlock.dart';
import 'package:bluvault/features/vault/data/file_item.dart';
import 'package:bluvault/features/vault/data/picker_service.dart';
import 'package:bluvault/features/vault/ui/file_viewer_screen.dart';
import 'package:bluvault/features/lock/ui/setup_pin_screen.dart';
import 'package:bluvault/features/lock/ui/unlock_screen.dart';
import 'package:bluvault/features/vault/ui/vault_home_screen.dart';
import 'package:bluvault/utils/crypto_service.dart';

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
  // Let a previous wrong-PIN shake finish (it clears the dots).
  await tester.pump(const Duration(milliseconds: 500));
  for (final digit in pin.split('')) {
    await tester.tap(find.text(digit));
    await tester.pump();
  }
  // The 6th digit submits after ~200 ms.
  await tester.pump(const Duration(milliseconds: 250));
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
      BluVaultApp(
        store: InMemorySecureStore(),
        storage: storage,
        crypto: CryptoService(),
        kdfParams: fastKdf,
        biometrics: FakeBiometricUnlock()..kind = BiometricKind.none,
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
    await enterPin(
      tester,
      '482915',
      until: find.text('No notes yet. Tap + to add one.'),
    );
    await settleReal(tester);
    expect(find.byType(VaultHomeScreen), findsOneWidget);
    expect(find.text('No notes yet. Tap + to add one.'), findsOneWidget);

    // Write a note; it autosaves.
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New note'));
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

  testWidgets('import a file, view it decrypted, temp copy is gone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final storage = (await tester.runAsync(tempStorage))!;
    final picked = (await tester.runAsync(() async {
      final dir = await Directory.systemTemp.createTemp('picked');
      addTearDownDir(dir);
      return File('${dir.path}/passwords.txt')
        ..writeAsStringSync('wifi: hunter2');
    }))!;
    final picker = FakePicker([
      ImportSource(
        path: picked.path,
        name: 'passwords.txt',
        kind: FileKind.document,
        deleteAfterImport: true,
      ),
    ]);
    await tester.pumpWidget(
      BluVaultApp(
        store: InMemorySecureStore(),
        storage: storage,
        crypto: CryptoService(),
        kdfParams: fastKdf,
        biometrics: FakeBiometricUnlock()..kind = BiometricKind.none,
        picker: picker,
      ),
    );
    await settleReal(tester, until: find.byType(SetupPinScreen));
    await enterPin(tester, '482915');
    await enterPin(
      tester,
      '482915',
      until: find.text('No notes yet. Tap + to add one.'),
    );

    // The + button adds to the visible tab, so go to Files first.
    await tester.tap(find.text('Files'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import files'));
    // pump, not pumpAndSettle: the progress bar animates until the real
    // (non-fake-time) import finishes.
    await tester.pump();
    await settleReal(tester, until: find.textContaining('original stays'));
    await settleReal(tester, until: find.text('passwords.txt'));
    expect(find.text('passwords.txt'), findsOneWidget);
    expect(picker.cleanedUp, isTrue);
    expect((await tester.runAsync(picked.exists))!, isFalse);

    await tester.tap(find.text('passwords.txt'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await settleReal(tester, until: find.text('wifi: hunter2'));
    expect(find.byType(FileViewerScreen), findsOneWidget);
    expect(find.text('wifi: hunter2'), findsOneWidget);
  });
}

class FakePicker implements PickerService {
  FakePicker(this.files);

  final List<ImportSource> files;
  bool cleanedUp = false;

  @override
  Future<List<ImportSource>> pickFiles() async => files;

  @override
  Future<List<ImportSource>> pickPhotos() async => const [];

  @override
  Future<List<ImportSource>> takePhoto() async => const [];

  @override
  Future<void> cleanUp() async => cleanedUp = true;
}
