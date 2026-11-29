// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'BluVault';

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
  String get addChoosePhotos => 'Choose photos & videos';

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

  @override
  String get driveTitle => 'Network drive';

  @override
  String get driveOpen => 'Network drive';

  @override
  String get driveIntroTitle => 'Open your vault from a computer';

  @override
  String get driveIntroBody =>
      'While the phone and your Mac or PC are on the same Wi-Fi, the computer can open the vault like a network drive. Nothing is installed on the computer.';

  @override
  String get driveWarningTitle => 'What leaves the phone';

  @override
  String get driveWarningBody =>
      'Files you open or copy on the computer become normal files there. The computer can keep previews, recent-file lists and copies. Only share with computers you trust.';

  @override
  String get driveContinue => 'Continue';

  @override
  String get driveStart => 'Start sharing';

  @override
  String get driveStarting =>
      'Preparing the drive… The first time takes a few seconds.';

  @override
  String get driveStop => 'Stop sharing';

  @override
  String get driveConnectHint =>
      'On your Mac, open Finder, press ⌘K and enter:';

  @override
  String get driveOtherSystems =>
      'Windows: “Map network drive” with the same address. Linux: use davs:// instead of https://.';

  @override
  String get driveUsername => 'User name';

  @override
  String get drivePassword => 'Password';

  @override
  String get driveFingerprint => 'Certificate fingerprint (SHA-256)';

  @override
  String get driveCertificateHint =>
      'Finder warns that the certificate isn\'t trusted. Choose “Show Certificate”, check that the SHA-256 fingerprint matches the one above, then choose “Continue”.';

  @override
  String get driveAllowChanges => 'Allow changes from the computer';

  @override
  String get driveAllowChangesHint =>
      'When off, the computer can only open and copy files. Reconnect in Finder after changing this.';

  @override
  String get driveSharedFolders => 'Shared folders';

  @override
  String get driveDevices => 'Connected devices';

  @override
  String get driveNoDevices => 'No device has connected yet.';

  @override
  String get driveBlock => 'Block';

  @override
  String get driveActivity => 'Activity';

  @override
  String get driveKeepOpen =>
      'Keep this screen open. Sharing stops when you leave the app, lock the phone, or after 10 minutes without access.';

  @override
  String get driveStoppedNoWifi =>
      'Connect the phone to a Wi-Fi network first.';

  @override
  String get driveStoppedPort =>
      'The drive couldn\'t be started on this network.';

  @override
  String get driveStoppedIdle =>
      'Sharing stopped after 10 minutes without access.';

  @override
  String get driveStoppedFailed => 'Sharing couldn\'t be started.';

  @override
  String driveLastSeen(String time) {
    return 'Last access $time';
  }

  @override
  String get driveBlockedDevices => 'Blocked devices';

  @override
  String get driveBlockedGuessing =>
      'Blocked after trying too many wrong passwords';

  @override
  String get driveBlockedByYou => 'Blocked by you';

  @override
  String get driveUnblock => 'Allow again';

  @override
  String get newFolder => 'New folder';

  @override
  String get folderNameHint => 'Folder name';

  @override
  String get folderCreate => 'Create';

  @override
  String get folderRename => 'Rename folder';

  @override
  String get folderDelete => 'Delete folder';

  @override
  String get folderDeleteConfirm =>
      'Delete this folder and everything in it? This can\'t be undone.';

  @override
  String folderItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
      zero: 'Empty',
    );
    return '$_temp0';
  }

  @override
  String get folderEmpty => 'This folder is empty. Tap + to add something.';

  @override
  String get moveToFolder => 'Move to folder';

  @override
  String get moveTopLevel => 'Top level';

  @override
  String get duplicate => 'Duplicate';

  @override
  String get copySuffix => 'copy';

  @override
  String get mediaPlay => 'Play';

  @override
  String get mediaPause => 'Pause';

  @override
  String get biometricUseFace => 'Use Face ID';

  @override
  String get biometricUseFingerprint => 'Use fingerprint';

  @override
  String get biometricUseOther => 'Use biometrics';

  @override
  String get biometricPromptTitle => 'Unlock BluVault';

  @override
  String get biometricPromptCancel => 'Use PIN';

  @override
  String get biometricInvalidated =>
      'Face ID or fingerprints changed on this device. Unlock with your PIN and turn biometric unlock on again in Settings.';

  @override
  String get settingsBiometricFace => 'Unlock with Face ID';

  @override
  String get settingsBiometricFingerprint => 'Unlock with fingerprint';

  @override
  String get settingsBiometricOther => 'Unlock with biometrics';

  @override
  String get settingsBiometricHint =>
      'Your PIN always works too. Adding a new face or fingerprint to the device turns this off.';

  @override
  String get settingsBiometricFailed =>
      'Biometric unlock couldn\'t be turned on.';

  @override
  String get notesEmptyTitle => 'No notes yet';

  @override
  String get notesEmptyBody =>
      'Tap + to write your first note. It’s encrypted as you type.';

  @override
  String get photosEmptyTitle => 'No photos yet';

  @override
  String get photosEmptyBody =>
      'Tap + to take or add one. Photos you add stay out of your gallery.';

  @override
  String get filesEmptyTitle => 'No files yet';

  @override
  String get filesEmptyBody =>
      'Tap + to import documents. They stay encrypted on this phone.';

  @override
  String get addSheetTitle => 'Add';

  @override
  String get photoDelete => 'Delete photo';

  @override
  String get videoDelete => 'Delete video';

  @override
  String get photoDeleteConfirm => 'Delete this photo? This can’t be undone.';

  @override
  String get videoDeleteConfirm => 'Delete this video? This can’t be undone.';

  @override
  String get statusSaved => 'Saved';

  @override
  String get toastMoved => 'Moved';

  @override
  String get toastDuplicated => 'Duplicated';

  @override
  String get toastDeleted => 'Deleted';

  @override
  String pdfPageOf(int current, int total) {
    return 'Page $current / $total';
  }

  @override
  String get settingsSectionLocking => 'Locking';

  @override
  String get settingsSectionSecurity => 'Security';

  @override
  String get settingsSectionAbout => 'About';

  @override
  String get settingsPro => 'BluVault Pro';

  @override
  String get settingsLater => 'Later';

  @override
  String get settingsOpenSource => 'Open source (GPLv3)';

  @override
  String get settingsPrivacyPolicy => 'Privacy policy';

  @override
  String get settingsMadeBy => 'Made by neurablu · NEURABLU AI S.L.';

  @override
  String get driveStartingTitle => 'Preparing the drive…';

  @override
  String get driveStartingHint => 'The first time takes a few seconds.';

  @override
  String get driveIntroPrivacy =>
      'Files you open on the computer become normal files there.';

  @override
  String get driveAddress => 'Address';

  @override
  String get driveOneTimePassword => 'One-time password';

  @override
  String get driveReadOnly => 'Read-only';

  @override
  String get driveReadWrite => 'Read & write';

  @override
  String get driveSharingStatus => 'Sharing';

  @override
  String get driveActOpened => 'opened';

  @override
  String get driveActSaved => 'saved';

  @override
  String get driveActDeleted => 'deleted';

  @override
  String get driveActMoved => 'moved';

  @override
  String get driveActRejected => 'wrong password';
}
