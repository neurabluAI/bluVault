import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobilevault/features/lock/data/vault_session.dart';
import 'package:mobilevault/features/vault/data/thumbnail_generator.dart';
import 'package:mobilevault/features/vault/data/vault_repository.dart';
import 'package:mobilevault/features/vault/logic/vault_cubit.dart';
import 'package:mobilevault/features/vault/ui/photo_viewer_screen.dart';
import 'package:mobilevault/l10n/generated/app_localizations.dart';
import 'package:mobilevault/utils/crypto_service.dart';

import '../../helpers/fakes.dart';

class NoThumbnails implements ThumbnailGenerator {
  @override
  Future<Uint8List?> create(Uint8List imageBytes) async => null;
}

/// A valid 1×1 PNG, so the image branch (with zoom) is used.
final Uint8List pixel = Uint8List.fromList([
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0xF8,
  0xCF,
  0xC0,
  0xF0,
  0x1F,
  0x00,
  0x05,
  0x00,
  0x01,
  0xFF,
  0x89,
  0x99,
  0x3D,
  0x1D,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);

void main() {
  late VaultCubit vault;

  Future<void> setUpVault(WidgetTester tester) async {
    await tester.runAsync(() async {
      final crypto = CryptoService();
      var t = DateTime.utc(2026);
      vault = VaultCubit(
        VaultRepository(
          session: VaultSession(crypto.newKey()),
          storage: await tempStorage(),
          crypto: crypto,
          clock: () => t = t.add(const Duration(seconds: 1)),
        ),
        thumbnails: NoThumbnails(),
      );
      await vault.load();
      // Newest first in the grid: c, b, a.
      for (final name in ['a.png', 'b.png', 'c.png']) {
        await vault.importStream(name: name, content: Stream.value(pixel));
      }
    });
  }

  Future<void> open(WidgetTester tester, String name) async {
    final id = vault.state.photos.firstWhere((p) => p.name == name).id;
    await tester.pumpWidget(
      BlocProvider.value(
        value: vault,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PhotoViewerScreen(initialId: id),
        ),
      ),
    );
    await settle(tester);
  }

  tearDown(deleteTempDirs);

  testWidgets('swipes to the next and previous photo', (tester) async {
    await setUpVault(tester);
    await open(tester, 'b.png');
    expect(find.text('b.png'), findsOneWidget);
    expect(find.text('2 / 3'), findsOneWidget);

    await tester.fling(find.byType(PageView), const Offset(-500, 0), 1500);
    await settle(tester);
    expect(find.text('a.png'), findsOneWidget);
    expect(find.text('3 / 3'), findsOneWidget);

    await tester.fling(find.byType(PageView), const Offset(500, 0), 1500);
    await settle(tester);
    await tester.fling(find.byType(PageView), const Offset(500, 0), 1500);
    await settle(tester);
    expect(find.text('c.png'), findsOneWidget);
    expect(find.text('1 / 3'), findsOneWidget);
  });

  testWidgets('deleting the shown photo moves to a neighbour', (tester) async {
    await setUpVault(tester);
    await open(tester, 'b.png');
    final b = vault.state.photos.firstWhere((p) => p.name == 'b.png');
    await tester.runAsync(() => vault.delete(b.id));
    await settle(tester);
    expect(find.text('2 / 2'), findsOneWidget);
    expect(find.text('a.png'), findsOneWidget);
  });

  testWidgets('a new upload does not change the shown photo', (tester) async {
    await setUpVault(tester);
    await open(tester, 'b.png');
    await tester.runAsync(
      () => vault.importStream(name: 'new.png', content: Stream.value(pixel)),
    );
    await settle(tester);
    expect(find.text('b.png'), findsOneWidget);
    expect(find.text('3 / 4'), findsOneWidget);
  });

  testWidgets('while zoomed in, swiping is paused', (tester) async {
    await setUpVault(tester);
    await open(tester, 'b.png');
    final image = find.byType(InteractiveViewer).hitTestable();
    await tester.tap(image);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(image);
    await settle(tester);

    await tester.fling(find.byType(PageView), const Offset(-500, 0), 1500);
    await settle(tester);
    expect(find.text('b.png'), findsOneWidget);
  });
}

/// Lets real decryption finish and animations run (no pumpAndSettle:
/// loading spinners never settle).
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 15; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}
