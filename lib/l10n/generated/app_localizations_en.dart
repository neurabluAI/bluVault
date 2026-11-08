// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'MobileVault';

  @override
  String get setupTitle => 'Choose a 6-digit PIN';

  @override
  String get setupConfirmTitle => 'Enter your PIN again';

  @override
  String get setupMismatch => 'The PINs don\'t match. Try again.';

  @override
  String get setupTooSimple =>
      'This PIN is too easy to guess. Choose another one.';

  @override
  String get setupNoRecoveryHint =>
      'Your PIN can\'t be recovered. If you forget it, the notes in this vault are lost.';

  @override
  String get setupWipedNotice =>
      'The vault was deleted after too many wrong PINs.';

  @override
  String get setupCreating => 'Creating your vault…';

  @override
  String get unlockTitle => 'Enter your PIN';

  @override
  String get unlockWrongPin => 'Wrong PIN.';

  @override
  String unlockAttemptsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count attempts left before the vault is deleted.',
      one: '1 attempt left before the vault is deleted.',
    );
    return '$_temp0';
  }

  @override
  String unlockLockedOut(String time) {
    return 'Too many wrong PINs. Try again in $time.';
  }

  @override
  String get unlockChecking => 'Checking…';

  @override
  String get pinDeleteDigit => 'Delete digit';

  @override
  String pinDigitsEntered(int count) {
    return '$count of 6 digits entered';
  }

  @override
  String get notesTitle => 'Vault';

  @override
  String get notesEmpty => 'No notes yet. Tap + to add one.';

  @override
  String notesUnreadable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items couldn\'t be read.',
      one: '1 item couldn\'t be read.',
    );
    return '$_temp0';
  }

  @override
  String get newNote => 'New note';

  @override
  String get untitledNote => 'Untitled';

  @override
  String get noteTitleHint => 'Title';

  @override
  String get noteBodyHint => 'Write something…';

  @override
  String get noteDelete => 'Delete note';

  @override
  String get noteDeleteConfirm => 'Delete this note? This can\'t be undone.';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get lockNow => 'Lock now';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsAutoLock => 'Lock after inactivity';

  @override
  String settingsAutoLockMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String get settingsAutoLockHint =>
      'The vault also locks whenever you leave the app.';

  @override
  String get settingsWipeOnFailures => 'Delete vault after 10 wrong PINs';

  @override
  String get settingsWipeOnFailuresHint =>
      'Protects your notes if someone tries to guess your PIN.';

  @override
  String get settingsDeleteVault => 'Delete vault';

  @override
  String get settingsDeleteVaultConfirm =>
      'This permanently deletes all notes on this device.';

  @override
  String get screenshotWarning =>
      'A screenshot was taken. It\'s now in your Photos and may contain vault content.';

  @override
  String get privacyCoverLabel => 'Content hidden';

  @override
  String get tabNotes => 'Notes';

  @override
  String get tabPhotos => 'Photos';

  @override
  String get tabFiles => 'Files';

  @override
  String get addNote => 'New note';

  @override
  String get addTakePhoto => 'Take photo';

  @override
  String get addChoosePhotos => 'Choose photos';

  @override
  String get addImportFiles => 'Import files';

  @override
  String get photosEmpty =>
      'No photos yet. Tap + to take or add one. Photos you add stay out of your gallery.';

  @override
  String get filesEmpty => 'No files yet. Tap + to import one.';

  @override
  String importing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Encrypting $count files…',
      one: 'Encrypting 1 file…',
    );
    return '$_temp0';
  }

  @override
  String importFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files couldn\'t be imported.',
      one: '1 file couldn\'t be imported.',
    );
    return '$_temp0';
  }

  @override
  String get importOriginalHint =>
      'The original stays where it was. Delete it there if it shouldn\'t stay on the phone.';

  @override
  String get fileRename => 'Rename';

  @override
  String get fileRenameTitle => 'Rename file';

  @override
  String get fileNameHint => 'File name';

  @override
  String get save => 'Save';

  @override
  String get fileDelete => 'Delete file';

  @override
  String get fileDeleteConfirm => 'Delete this file? This can\'t be undone.';

  @override
  String get fileMoveToPhotos => 'Move to Photos';

  @override
  String get fileMoveToFiles => 'Move to Files';

  @override
  String get fileNoPreview =>
      'This file type can\'t be shown in the app. It stays encrypted in the vault.';

  @override
  String get fileTooLargeToPreview =>
      'This file is too large to show in the app.';

  @override
  String get fileOpenFailed =>
      'This file couldn\'t be decrypted. It may be damaged.';

  @override
  String fileDetails(String type, String size) {
    return '$type · $size';
  }

  @override
  String get pickerFailed => 'The picker couldn\'t be opened.';
}
