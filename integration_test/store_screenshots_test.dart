// Takes the App Store / Play Store screenshots on a real device or simulator.
//
//   flutter drive --driver=test_driver/integration_test.dart \
//     --target=integration_test/store_screenshots_test.dart \
//     --dart-define=LANG=en --dart-define=DEVICE=ipad13 -d <device>
//
// The vault is filled with demo content; nothing from the device is used.
// Screenshots land in build/store_screenshots/.

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:bluvault/app.dart';
import 'package:bluvault/features/lock/data/biometric_unlock.dart';
import 'package:bluvault/features/lock/logic/lock_cubit.dart';
import 'package:bluvault/features/network_drive/ui/network_drive_screen.dart';
import 'package:bluvault/features/vault/data/file_item.dart';
import 'package:bluvault/features/vault/data/note.dart';
import 'package:bluvault/features/vault/data/picker_service.dart';
import 'package:bluvault/features/vault/data/vault_item.dart';
import 'package:bluvault/features/vault/logic/vault_cubit.dart';
import 'package:bluvault/features/vault/ui/note_editor_screen.dart';
import 'package:bluvault/features/vault/ui/vault_home_screen.dart';
import 'package:bluvault/l10n/generated/app_localizations.dart';
import 'package:bluvault/utils/crypto_service.dart';
import 'package:bluvault/utils/vault_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/helpers/fakes.dart';

const String _lang = String.fromEnvironment('LANG', defaultValue: 'en');

/// File name prefix, e.g. ipad13, phone, tablet.
const String _device = String.fromEnvironment('DEVICE', defaultValue: 'ipad13');
const String _pin = '274913';

/// Demo content in both app languages.
class _Demo {
  const _Demo(this.en, this.de);
  final String en;
  final String de;
  String get text => _lang == 'de' ? de : en;
}

const _noteFolders = [_Demo('Travel', 'Reisen'), _Demo('Home', 'Zuhause')];
const _photoFolders = [_Demo('Holidays', 'Urlaub'), _Demo('Family', 'Familie')];
const _fileFolders = [_Demo('Contracts', 'Verträge'), _Demo('Taxes', 'Steuer')];

const _journal = (
  _Demo('Journal – 14 May', 'Tagebuch – 14. Mai'),
  _Demo(
    'Long walk along the river after work. I finally said yes to the new '
        'job – starting in September.\n\n'
        'Things I want to remember:\n'
        '• how calm the water was at sunset\n'
        '• Mia laughing at the ducks\n'
        '• call Grandma on Sunday\n\n'
        'Still a little nervous, but mostly happy.',
    'Langer Spaziergang am Fluss nach der Arbeit. Ich habe dem neuen Job '
        'endlich zugesagt – Start im September.\n\n'
        'Was ich nicht vergessen will:\n'
        '• wie ruhig das Wasser bei Sonnenuntergang war\n'
        '• Mia, die über die Enten lacht\n'
        '• Oma am Sonntag anrufen\n\n'
        'Noch ein bisschen nervös, aber vor allem glücklich.',
  ),
);

const _notes = [
  (
    _Demo('Gift ideas', 'Geschenkideen'),
    _Demo(
      'Mum: the blue scarf from the market\nLeo: climbing shoes, size 42',
      'Mama: der blaue Schal vom Markt\nLeo: Kletterschuhe, Größe 42',
    ),
  ),
  (
    _Demo('Doctor’s appointment', 'Arzttermin'),
    _Demo(
      'Tuesday 9:30 – bring the referral and the old X-rays.',
      'Dienstag 9:30 – Überweisung und alte Röntgenbilder mitnehmen.',
    ),
  ),
  (
    _Demo('Business idea', 'Geschäftsidee'),
    _Demo(
      'A small café with a reading corner. Talk to Jonas about the numbers.',
      'Ein kleines Café mit Leseecke. Mit Jonas über die Zahlen sprechen.',
    ),
  ),
  (
    _Demo('Books to read', 'Bücher, die ich lesen will'),
    _Demo(
      'The Overstory · Klara and the Sun · Piranesi',
      'Die Wurzeln des Lebens · Klara und die Sonne · Piranesi',
    ),
  ),
  (
    _Demo('Recipe: grandma’s apple cake', 'Rezept: Omas Apfelkuchen'),
    _Demo(
      '4 apples, 200 g flour, 150 g butter, 3 eggs, a pinch of cinnamon',
      '4 Äpfel, 200 g Mehl, 150 g Butter, 3 Eier, eine Prise Zimt',
    ),
  ),
  (
    _Demo('Running plan', 'Laufplan'),
    _Demo(
      'Mon 5 km easy · Wed intervals · Sat 12 km long run',
      'Mo 5 km locker · Mi Intervalle · Sa 12 km langer Lauf',
    ),
  ),
];

const _homeNote = (
  _Demo('Garden', 'Garten'),
  _Demo(
    'Plant the tulip bulbs before the first frost.',
    'Tulpenzwiebeln vor dem ersten Frost setzen.',
  ),
);

const _travelNote = (
  _Demo('Lisbon trip', 'Lissabon-Reise'),
  _Demo(
    'Hotel on Rua das Flores · tram 28 early in the morning',
    'Hotel in der Rua das Flores · Tram 28 früh am Morgen',
  ),
);

const _documents = [
  (_Demo('Rental contract.pdf', 'Mietvertrag.pdf'), 2412000, 'application/pdf'),
  (_Demo('Passport scan.jpg', 'Reisepass-Scan.jpg'), 1310000, 'image/jpeg'),
  (
    _Demo('Insurance policy.pdf', 'Versicherungspolice.pdf'),
    864000,
    'application/pdf',
  ),
  (
    _Demo('Warranty – laptop.pdf', 'Garantie – Laptop.pdf'),
    352000,
    'application/pdf',
  ),
  (
    _Demo('Recovery codes.txt', 'Wiederherstellungscodes.txt'),
    1200,
    'text/plain',
  ),
  (_Demo('Vaccination card.pdf', 'Impfpass.pdf'), 512000, 'application/pdf'),
  (
    _Demo('Car registration.pdf', 'Fahrzeugschein.pdf'),
    731000,
    'application/pdf',
  ),
];

/// Documents stored in the first and second files folder.
const _folderDocuments = [
  (_Demo('Employment contract.pdf', 'Arbeitsvertrag.pdf'), 1840000, 0),
  (_Demo('Tax return 2025.pdf', 'Steuererklärung 2025.pdf'), 2960000, 1),
];

/// Colour schemes for the generated demo photos: sky top, sky bottom, sun,
/// three mountain layers.
const _palettes = <List<int>>[
  [0xFF1B2A6B, 0xFFF29E6D, 0xFFFFE3A3, 0xFF6B4C7A, 0xFF4A3463, 0xFF2B1E40],
  [0xFF4FA3E0, 0xFFD6EEFF, 0xFFFFFFFF, 0xFF7FB38A, 0xFF4E8C63, 0xFF2F5E43],
  [0xFF0E1B3D, 0xFF3D5A99, 0xFFE8EEFF, 0xFF2D3E6E, 0xFF1F2C52, 0xFF121B36],
  [0xFFFF8A5B, 0xFFFFD39A, 0xFFFFF4D6, 0xFFC0605A, 0xFF8E4150, 0xFF5A2A3E],
  [0xFF5EC4C9, 0xFFE3F7F2, 0xFFFFFFFF, 0xFF3E9C8F, 0xFF2A7A72, 0xFF185752],
  [0xFF8E7CC3, 0xFFF6C9D9, 0xFFFFF0F5, 0xFF7B6BA8, 0xFF5B4D86, 0xFF3C3263],
  [0xFF2C3E50, 0xFFE67E22, 0xFFFFD37A, 0xFF5D4037, 0xFF3E2C26, 0xFF241915],
  [0xFF86C5F0, 0xFFF4FAFF, 0xFFFFFDE8, 0xFFB7C7D6, 0xFF8399AD, 0xFF52677D],
  [0xFF233D6E, 0xFF9FC1E8, 0xFFFFFFFF, 0xFF4F6D8F, 0xFF34506E, 0xFF1D3049],
];

/// Draws a simple landscape (sky, sun, three mountain ridges) as a JPEG-like
/// PNG demo photo.
Future<Uint8List> _demoPhoto(int index) async {
  final p = _palettes[index % _palettes.length].map(Color.new).toList();
  final random = math.Random(index * 7 + 3);
  const size = 1200.0;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(
    const Rect.fromLTWH(0, 0, size, size),
    Paint()
      ..shader = ui.Gradient.linear(Offset.zero, const Offset(0, size), [
        p[0],
        p[1],
      ]),
  );
  canvas.drawCircle(
    Offset(250 + random.nextDouble() * 700, 380 + random.nextDouble() * 200),
    70 + random.nextDouble() * 50,
    Paint()..color = p[2].withValues(alpha: .9),
  );
  for (var layer = 0; layer < 3; layer++) {
    final base = 640.0 + layer * 160;
    final path = Path()..moveTo(0, size);
    var x = 0.0;
    path.lineTo(0, base - random.nextDouble() * 120);
    while (x < size) {
      x += 120 + random.nextDouble() * 220;
      path.lineTo(x, base - 60 - random.nextDouble() * (220 - layer * 50));
    }
    path
      ..lineTo(size, size)
      ..close();
    canvas.drawPath(path, Paint()..color = p[3 + layer]);
  }
  final image = await recorder.endRecording().toImage(
    size.toInt(),
    size.toInt(),
  );
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('store screenshots ($_lang)', (tester) async {
    binding.platformDispatcher.localesTestValue = [Locale(_lang)];
    final l10n = lookupAppLocalizations(const Locale(_lang));
    final temp = await Directory.systemTemp.createTemp('bluvault_shots');
    final storage = VaultStorage(Directory('${temp.path}/vault'));
    await storage.wipe();
    final biometrics = FakeBiometricUnlock()
      ..kind = Platform.isAndroid
          ? BiometricKind.fingerprint
          : BiometricKind.face;

    await tester.pumpWidget(
      BluVaultApp(
        store: InMemorySecureStore(),
        storage: storage,
        crypto: CryptoService(),
        kdfParams: fastKdf,
        biometrics: biometrics,
      ),
    );
    await tester.pumpAndSettle();

    Future<void> enterPin() async {
      for (final digit in _pin.split('')) {
        await tester.tap(find.text(digit).last);
        await tester.pump(const Duration(milliseconds: 60));
      }
      // The pad submits ~200 ms after the last digit.
      await Future<void>.delayed(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();
    }

    Future<void> waitFor(Finder finder) async {
      for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        await tester.pump();
      }
    }

    Future<void> back() async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle(const Duration(milliseconds: 500));
    }

    Future<void> shot(String name) async {
      await tester.pumpAndSettle();
      await binding.takeScreenshot('${_device}_${_lang}_$name');
    }

    // Android renders to a surface the driver can't capture directly.
    if (Platform.isAndroid) await binding.convertFlutterSurfaceToImage();

    // Create the vault.
    await enterPin();
    await enterPin();
    await waitFor(find.byType(VaultHomeScreen));
    await tester.pumpAndSettle();
    expect(find.byType(VaultHomeScreen), findsOneWidget);
    final vault = tester
        .element(find.byType(VaultHomeScreen))
        .read<VaultCubit>();
    await tester
        .element(find.byType(VaultHomeScreen))
        .read<LockCubit>()
        .setBiometricsEnabled(enabled: true);

    // Notes.
    final noteFolders = [
      for (final f in _noteFolders)
        await vault.createFolder(name: f.text, section: VaultSection.notes),
    ];
    await vault.saveNote(
      title: _travelNote.$1.text,
      body: _travelNote.$2.text,
      folderId: noteFolders.first.id,
    );
    await vault.saveNote(
      title: _homeNote.$1.text,
      body: _homeNote.$2.text,
      folderId: noteFolders.last.id,
    );
    for (final (title, body) in _notes.reversed) {
      await vault.saveNote(title: title.text, body: body.text);
    }
    final journal = await vault.saveNote(
      title: _journal.$1.text,
      body: _journal.$2.text,
    );

    // Photos and documents.
    final files = Directory('${temp.path}/import')..createSync();
    final photoFolders = [
      for (final f in _photoFolders)
        await vault.createFolder(name: f.text, section: VaultSection.photos),
    ];
    final photos = <ImportSource>[];
    for (var i = 0; i < 24; i++) {
      final file = File('${files.path}/IMG_${2401 + i}.png');
      await file.writeAsBytes(await _demoPhoto(i));
      photos.add(
        ImportSource(
          path: file.path,
          name: file.uri.pathSegments.last,
          kind: FileKind.photo,
          mimeType: 'image/png',
        ),
      );
    }
    await vault.importFiles(photos.sublist(0, 18));
    await vault.importFiles(
      photos.sublist(18, 21),
      folderId: photoFolders.first.id,
    );
    await vault.importFiles(photos.sublist(21), folderId: photoFolders.last.id);

    final fileFolders = [
      for (final f in _fileFolders)
        await vault.createFolder(name: f.text, section: VaultSection.files),
    ];
    for (final (name, size, folder) in _folderDocuments) {
      final file = File('${files.path}/${name.text}');
      await file.writeAsBytes(Uint8List(size));
      await vault.importFiles([
        ImportSource(
          path: file.path,
          name: name.text,
          kind: FileKind.document,
          mimeType: 'application/pdf',
        ),
      ], folderId: fileFolders[folder].id);
    }
    final documents = <ImportSource>[];
    for (final (name, size, mime) in _documents) {
      final file = File('${files.path}/${name.text}');
      await file.writeAsBytes(Uint8List(size));
      documents.add(
        ImportSource(
          path: file.path,
          name: name.text,
          kind: FileKind.document,
          mimeType: mime,
        ),
      );
    }
    await vault.importFiles(documents);
    await tester.pumpAndSettle(const Duration(seconds: 1));

    // 1 Notes.
    await shot('1_notes');

    // 2 Photos.
    await tester.tap(find.text(l10n.tabPhotos));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await shot('2_photos');

    // 3 Files.
    await tester.tap(find.text(l10n.tabFiles));
    await shot('3_files');

    // 4 Note editor.
    await tester.tap(find.text(l10n.tabNotes));
    await tester.pumpAndSettle();
    await tester.tap(find.text(journal.title));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.byType(NoteEditorScreen), findsOneWidget);
    FocusManager.instance.primaryFocus?.unfocus();
    await shot('4_note');
    await back();
    await tester.pumpAndSettle();

    // 5 Network drive (only if the simulator reports a Wi-Fi address).
    await tester.tap(find.byTooltip(l10n.driveOpen));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.driveStart));
    await tester.pumpAndSettle();
    if (find.text(l10n.driveContinue).evaluate().isNotEmpty) {
      await tester.tap(find.text(l10n.driveContinue));
    }
    await tester.pumpAndSettle(const Duration(seconds: 2));
    if (find.text(l10n.driveSharingStatus).evaluate().isNotEmpty) {
      await shot('5_drive');
    } else {
      await shot('debug_drive');
    }
    for (var i = 0; i < 3; i++) {
      if (find.byType(NetworkDriveScreen).evaluate().isEmpty) break;
      await back();
    }

    // 6 Settings.
    await tester.tap(find.byTooltip(l10n.settingsTitle));
    await tester.pumpAndSettle();
    await shot('6_settings');
    await back();
    await tester.pumpAndSettle();

    // 7 Lock screen with Face ID (the prompt itself is skipped).
    biometrics.nextResult = const BiometricCancelled();
    await tester.element(find.byType(VaultHomeScreen)).read<LockCubit>().lock();
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await shot('7_lock');

    expect(vault.state.items.whereType<Note>(), isNotEmpty);
    await temp.delete(recursive: true);
  });
}
