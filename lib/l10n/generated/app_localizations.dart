import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'BluVault'**
  String get appTitle;

  /// No description provided for @setupTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a 6-digit PIN'**
  String get setupTitle;

  /// No description provided for @setupConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your PIN again'**
  String get setupConfirmTitle;

  /// No description provided for @setupMismatch.
  ///
  /// In en, this message translates to:
  /// **'The PINs don\'t match. Try again.'**
  String get setupMismatch;

  /// No description provided for @setupTooSimple.
  ///
  /// In en, this message translates to:
  /// **'That PIN is too easy to guess. Choose another.'**
  String get setupTooSimple;

  /// No description provided for @setupNoRecoveryHint.
  ///
  /// In en, this message translates to:
  /// **'Your PIN can’t be recovered. If you forget it, everything in this vault is lost.'**
  String get setupNoRecoveryHint;

  /// No description provided for @setupWipedNotice.
  ///
  /// In en, this message translates to:
  /// **'The previous vault was deleted after too many wrong PINs.'**
  String get setupWipedNotice;

  /// No description provided for @setupCreating.
  ///
  /// In en, this message translates to:
  /// **'Creating your vault…'**
  String get setupCreating;

  /// No description provided for @unlockTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your PIN'**
  String get unlockTitle;

  /// No description provided for @unlockWrongPin.
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN.'**
  String get unlockWrongPin;

  /// No description provided for @unlockAttemptsLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 attempt left before the vault is deleted.} other{{count} attempts left before the vault is deleted.}}'**
  String unlockAttemptsLeft(int count);

  /// No description provided for @unlockLockedOut.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong PINs. Try again in {time}.'**
  String unlockLockedOut(String time);

  /// No description provided for @unlockChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get unlockChecking;

  /// No description provided for @pinDeleteDigit.
  ///
  /// In en, this message translates to:
  /// **'Delete digit'**
  String get pinDeleteDigit;

  /// No description provided for @pinDigitsEntered.
  ///
  /// In en, this message translates to:
  /// **'{count} of 6 digits entered'**
  String pinDigitsEntered(int count);

  /// No description provided for @notesTitle.
  ///
  /// In en, this message translates to:
  /// **'Vault'**
  String get notesTitle;

  /// No description provided for @notesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notes yet. Tap + to add one.'**
  String get notesEmpty;

  /// No description provided for @notesUnreadable.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item couldn\'t be read.} other{{count} items couldn\'t be read.}}'**
  String notesUnreadable(int count);

  /// No description provided for @newNote.
  ///
  /// In en, this message translates to:
  /// **'New note'**
  String get newNote;

  /// No description provided for @untitledNote.
  ///
  /// In en, this message translates to:
  /// **'Untitled'**
  String get untitledNote;

  /// No description provided for @noteTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get noteTitleHint;

  /// No description provided for @noteBodyHint.
  ///
  /// In en, this message translates to:
  /// **'Write something…'**
  String get noteBodyHint;

  /// No description provided for @noteDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete note'**
  String get noteDelete;

  /// No description provided for @noteDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this note? This can\'t be undone.'**
  String get noteDeleteConfirm;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @lockNow.
  ///
  /// In en, this message translates to:
  /// **'Lock now'**
  String get lockNow;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsAutoLock.
  ///
  /// In en, this message translates to:
  /// **'Lock after inactivity'**
  String get settingsAutoLock;

  /// No description provided for @settingsAutoLockMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{1 minute} other{{minutes} minutes}}'**
  String settingsAutoLockMinutes(int minutes);

  /// No description provided for @settingsAutoLockHint.
  ///
  /// In en, this message translates to:
  /// **'The vault also locks whenever you leave the app.'**
  String get settingsAutoLockHint;

  /// No description provided for @settingsWipeOnFailures.
  ///
  /// In en, this message translates to:
  /// **'Delete vault after 10 wrong PINs'**
  String get settingsWipeOnFailures;

  /// No description provided for @settingsWipeOnFailuresHint.
  ///
  /// In en, this message translates to:
  /// **'Protects your vault if someone tries to guess your PIN.'**
  String get settingsWipeOnFailuresHint;

  /// No description provided for @settingsDeleteVault.
  ///
  /// In en, this message translates to:
  /// **'Delete vault'**
  String get settingsDeleteVault;

  /// No description provided for @settingsDeleteVaultConfirm.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes everything in the vault on this device.'**
  String get settingsDeleteVaultConfirm;

  /// No description provided for @screenshotWarning.
  ///
  /// In en, this message translates to:
  /// **'A screenshot was taken – it’s now in your Photos and may show vault content.'**
  String get screenshotWarning;

  /// No description provided for @privacyCoverLabel.
  ///
  /// In en, this message translates to:
  /// **'Content hidden'**
  String get privacyCoverLabel;

  /// No description provided for @tabNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get tabNotes;

  /// No description provided for @tabPhotos.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get tabPhotos;

  /// No description provided for @tabFiles.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get tabFiles;

  /// No description provided for @addNote.
  ///
  /// In en, this message translates to:
  /// **'New note'**
  String get addNote;

  /// No description provided for @addTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get addTakePhoto;

  /// No description provided for @addChoosePhotos.
  ///
  /// In en, this message translates to:
  /// **'Choose photos & videos'**
  String get addChoosePhotos;

  /// No description provided for @addImportFiles.
  ///
  /// In en, this message translates to:
  /// **'Import files'**
  String get addImportFiles;

  /// No description provided for @photosEmpty.
  ///
  /// In en, this message translates to:
  /// **'No photos yet. Tap + to take or add one. Photos you add stay out of your gallery.'**
  String get photosEmpty;

  /// No description provided for @filesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No files yet. Tap + to import one.'**
  String get filesEmpty;

  /// No description provided for @importing.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Encrypting 1 file…} other{Encrypting {count} files…}}'**
  String importing(int count);

  /// No description provided for @importFailed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file couldn\'t be imported.} other{{count} files couldn\'t be imported.}}'**
  String importFailed(int count);

  /// No description provided for @importOriginalHint.
  ///
  /// In en, this message translates to:
  /// **'The original stays where it was. Delete it there if you don’t want it on your phone.'**
  String get importOriginalHint;

  /// No description provided for @fileRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get fileRename;

  /// No description provided for @fileRenameTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename file'**
  String get fileRenameTitle;

  /// No description provided for @fileNameHint.
  ///
  /// In en, this message translates to:
  /// **'File name'**
  String get fileNameHint;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @fileDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete file'**
  String get fileDelete;

  /// No description provided for @fileDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this file? This can\'t be undone.'**
  String get fileDeleteConfirm;

  /// No description provided for @fileMoveToPhotos.
  ///
  /// In en, this message translates to:
  /// **'Move to Photos'**
  String get fileMoveToPhotos;

  /// No description provided for @fileMoveToFiles.
  ///
  /// In en, this message translates to:
  /// **'Move to Files'**
  String get fileMoveToFiles;

  /// No description provided for @fileNoPreview.
  ///
  /// In en, this message translates to:
  /// **'This file type can\'t be shown in the app. It stays encrypted in the vault.'**
  String get fileNoPreview;

  /// No description provided for @fileTooLargeToPreview.
  ///
  /// In en, this message translates to:
  /// **'This file is too large to preview in the app.'**
  String get fileTooLargeToPreview;

  /// No description provided for @fileOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'This file couldn\'t be decrypted. It may be damaged.'**
  String get fileOpenFailed;

  /// No description provided for @fileDetails.
  ///
  /// In en, this message translates to:
  /// **'{type} · {size}'**
  String fileDetails(String type, String size);

  /// No description provided for @pickerFailed.
  ///
  /// In en, this message translates to:
  /// **'The picker couldn\'t be opened.'**
  String get pickerFailed;

  /// No description provided for @driveTitle.
  ///
  /// In en, this message translates to:
  /// **'Network drive'**
  String get driveTitle;

  /// No description provided for @driveOpen.
  ///
  /// In en, this message translates to:
  /// **'Network drive'**
  String get driveOpen;

  /// No description provided for @driveIntroTitle.
  ///
  /// In en, this message translates to:
  /// **'Open your vault from a computer'**
  String get driveIntroTitle;

  /// No description provided for @driveIntroBody.
  ///
  /// In en, this message translates to:
  /// **'While your phone and your Mac or PC are on the same Wi-Fi, the computer can open the vault like a network drive. Nothing is installed on the computer.'**
  String get driveIntroBody;

  /// No description provided for @driveWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'What leaves the phone'**
  String get driveWarningTitle;

  /// No description provided for @driveWarningBody.
  ///
  /// In en, this message translates to:
  /// **'Files you open or copy on the computer are normal files there. The computer may keep previews, recent-file lists and copies. Only share with computers you trust.'**
  String get driveWarningBody;

  /// No description provided for @driveContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get driveContinue;

  /// No description provided for @driveStart.
  ///
  /// In en, this message translates to:
  /// **'Start sharing'**
  String get driveStart;

  /// No description provided for @driveStarting.
  ///
  /// In en, this message translates to:
  /// **'Preparing the drive… The first time takes a few seconds.'**
  String get driveStarting;

  /// No description provided for @driveStop.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing'**
  String get driveStop;

  /// No description provided for @driveConnectHint.
  ///
  /// In en, this message translates to:
  /// **'On your Mac, open Finder, press ⌘K and enter:'**
  String get driveConnectHint;

  /// No description provided for @driveOtherSystems.
  ///
  /// In en, this message translates to:
  /// **'Windows: “Map network drive” with the same address. Linux: use davs:// instead of https://.'**
  String get driveOtherSystems;

  /// No description provided for @driveUsername.
  ///
  /// In en, this message translates to:
  /// **'User name'**
  String get driveUsername;

  /// No description provided for @drivePassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get drivePassword;

  /// No description provided for @driveFingerprint.
  ///
  /// In en, this message translates to:
  /// **'Certificate fingerprint (SHA-256)'**
  String get driveFingerprint;

  /// No description provided for @driveCertificateHint.
  ///
  /// In en, this message translates to:
  /// **'Finder will warn that the certificate isn’t trusted. Choose “Show Certificate”, check that the SHA-256 fingerprint matches, then “Continue”.'**
  String get driveCertificateHint;

  /// No description provided for @driveAllowChanges.
  ///
  /// In en, this message translates to:
  /// **'Allow changes from the computer'**
  String get driveAllowChanges;

  /// No description provided for @driveAllowChangesHint.
  ///
  /// In en, this message translates to:
  /// **'When off, the computer can only open and copy files.'**
  String get driveAllowChangesHint;

  /// No description provided for @driveSharedFolders.
  ///
  /// In en, this message translates to:
  /// **'Shared folders'**
  String get driveSharedFolders;

  /// No description provided for @driveDevices.
  ///
  /// In en, this message translates to:
  /// **'Connected devices'**
  String get driveDevices;

  /// No description provided for @driveNoDevices.
  ///
  /// In en, this message translates to:
  /// **'No device connected yet.'**
  String get driveNoDevices;

  /// No description provided for @driveBlock.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get driveBlock;

  /// No description provided for @driveActivity.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get driveActivity;

  /// No description provided for @driveKeepOpen.
  ///
  /// In en, this message translates to:
  /// **'Keep this screen open. Sharing stops when you leave the app, lock the phone, or nobody connects for 10 minutes.'**
  String get driveKeepOpen;

  /// No description provided for @driveStoppedNoWifi.
  ///
  /// In en, this message translates to:
  /// **'Connect the phone to Wi-Fi first.'**
  String get driveStoppedNoWifi;

  /// No description provided for @driveStoppedPort.
  ///
  /// In en, this message translates to:
  /// **'The drive couldn\'t be started on this network.'**
  String get driveStoppedPort;

  /// No description provided for @driveStoppedIdle.
  ///
  /// In en, this message translates to:
  /// **'Sharing stopped after 10 minutes without access.'**
  String get driveStoppedIdle;

  /// No description provided for @driveStoppedFailed.
  ///
  /// In en, this message translates to:
  /// **'Sharing couldn\'t be started.'**
  String get driveStoppedFailed;

  /// No description provided for @driveLastSeen.
  ///
  /// In en, this message translates to:
  /// **'Last access {time}'**
  String driveLastSeen(String time);

  /// No description provided for @driveBlockedDevices.
  ///
  /// In en, this message translates to:
  /// **'Blocked devices'**
  String get driveBlockedDevices;

  /// No description provided for @driveBlockedGuessing.
  ///
  /// In en, this message translates to:
  /// **'Blocked after too many wrong passwords'**
  String get driveBlockedGuessing;

  /// No description provided for @driveBlockedByYou.
  ///
  /// In en, this message translates to:
  /// **'Blocked by you'**
  String get driveBlockedByYou;

  /// No description provided for @driveUnblock.
  ///
  /// In en, this message translates to:
  /// **'Allow again'**
  String get driveUnblock;

  /// No description provided for @newFolder.
  ///
  /// In en, this message translates to:
  /// **'New folder'**
  String get newFolder;

  /// No description provided for @folderNameHint.
  ///
  /// In en, this message translates to:
  /// **'Folder name'**
  String get folderNameHint;

  /// No description provided for @folderCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get folderCreate;

  /// No description provided for @folderRename.
  ///
  /// In en, this message translates to:
  /// **'Rename folder'**
  String get folderRename;

  /// No description provided for @folderDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete folder'**
  String get folderDelete;

  /// No description provided for @folderDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this folder and everything inside it? This can’t be undone.'**
  String get folderDeleteConfirm;

  /// No description provided for @folderItemCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Empty} =1{1 item} other{{count} items}}'**
  String folderItemCount(int count);

  /// No description provided for @folderEmpty.
  ///
  /// In en, this message translates to:
  /// **'This folder is empty. Tap + to add something.'**
  String get folderEmpty;

  /// No description provided for @moveToFolder.
  ///
  /// In en, this message translates to:
  /// **'Move to folder'**
  String get moveToFolder;

  /// No description provided for @moveTopLevel.
  ///
  /// In en, this message translates to:
  /// **'Top level'**
  String get moveTopLevel;

  /// No description provided for @duplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get duplicate;

  /// No description provided for @copySuffix.
  ///
  /// In en, this message translates to:
  /// **'copy'**
  String get copySuffix;

  /// No description provided for @mediaPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get mediaPlay;

  /// No description provided for @mediaPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get mediaPause;

  /// No description provided for @biometricUseFace.
  ///
  /// In en, this message translates to:
  /// **'Use Face ID'**
  String get biometricUseFace;

  /// No description provided for @biometricUseFingerprint.
  ///
  /// In en, this message translates to:
  /// **'Use fingerprint'**
  String get biometricUseFingerprint;

  /// No description provided for @biometricUseOther.
  ///
  /// In en, this message translates to:
  /// **'Use biometrics'**
  String get biometricUseOther;

  /// No description provided for @biometricPromptTitle.
  ///
  /// In en, this message translates to:
  /// **'Unlock BluVault'**
  String get biometricPromptTitle;

  /// No description provided for @biometricPromptCancel.
  ///
  /// In en, this message translates to:
  /// **'Use PIN'**
  String get biometricPromptCancel;

  /// No description provided for @biometricInvalidated.
  ///
  /// In en, this message translates to:
  /// **'Face ID or fingerprints changed on this device. Unlock with your PIN and turn it on again in Settings.'**
  String get biometricInvalidated;

  /// No description provided for @settingsBiometricFace.
  ///
  /// In en, this message translates to:
  /// **'Unlock with Face ID'**
  String get settingsBiometricFace;

  /// No description provided for @settingsBiometricFingerprint.
  ///
  /// In en, this message translates to:
  /// **'Unlock with fingerprint'**
  String get settingsBiometricFingerprint;

  /// No description provided for @settingsBiometricOther.
  ///
  /// In en, this message translates to:
  /// **'Unlock with biometrics'**
  String get settingsBiometricOther;

  /// No description provided for @settingsBiometricHint.
  ///
  /// In en, this message translates to:
  /// **'Your PIN always works too.'**
  String get settingsBiometricHint;

  /// No description provided for @settingsBiometricFailed.
  ///
  /// In en, this message translates to:
  /// **'Biometric unlock couldn\'t be turned on.'**
  String get settingsBiometricFailed;

  /// No description provided for @notesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No notes yet'**
  String get notesEmptyTitle;

  /// No description provided for @notesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Tap + to write your first note. It’s encrypted as you type.'**
  String get notesEmptyBody;

  /// No description provided for @photosEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No photos yet'**
  String get photosEmptyTitle;

  /// No description provided for @photosEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Tap + to take or add one. Photos you add stay out of your gallery.'**
  String get photosEmptyBody;

  /// No description provided for @filesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No files yet'**
  String get filesEmptyTitle;

  /// No description provided for @filesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Tap + to import documents. They stay encrypted on this phone.'**
  String get filesEmptyBody;

  /// No description provided for @addSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addSheetTitle;

  /// No description provided for @photoDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete photo'**
  String get photoDelete;

  /// No description provided for @videoDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete video'**
  String get videoDelete;

  /// No description provided for @photoDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this photo? This can’t be undone.'**
  String get photoDeleteConfirm;

  /// No description provided for @videoDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this video? This can’t be undone.'**
  String get videoDeleteConfirm;

  /// No description provided for @statusSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get statusSaved;

  /// No description provided for @toastMoved.
  ///
  /// In en, this message translates to:
  /// **'Moved'**
  String get toastMoved;

  /// No description provided for @toastDuplicated.
  ///
  /// In en, this message translates to:
  /// **'Duplicated'**
  String get toastDuplicated;

  /// No description provided for @toastDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get toastDeleted;

  /// No description provided for @pdfPageOf.
  ///
  /// In en, this message translates to:
  /// **'Page {current} / {total}'**
  String pdfPageOf(int current, int total);

  /// No description provided for @settingsSectionLocking.
  ///
  /// In en, this message translates to:
  /// **'Locking'**
  String get settingsSectionLocking;

  /// No description provided for @settingsSectionSecurity.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get settingsSectionSecurity;

  /// No description provided for @settingsSectionAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsSectionAbout;

  /// No description provided for @settingsPro.
  ///
  /// In en, this message translates to:
  /// **'BluVault Pro'**
  String get settingsPro;

  /// No description provided for @settingsLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get settingsLater;

  /// No description provided for @settingsOpenSource.
  ///
  /// In en, this message translates to:
  /// **'Open source (GPLv3)'**
  String get settingsOpenSource;

  /// No description provided for @settingsPrivacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get settingsPrivacyPolicy;

  /// No description provided for @settingsMadeBy.
  ///
  /// In en, this message translates to:
  /// **'Made by neurablu · NEURABLU AI S.L.'**
  String get settingsMadeBy;

  /// No description provided for @driveStartingTitle.
  ///
  /// In en, this message translates to:
  /// **'Preparing the drive…'**
  String get driveStartingTitle;

  /// No description provided for @driveStartingHint.
  ///
  /// In en, this message translates to:
  /// **'The first time takes a few seconds.'**
  String get driveStartingHint;

  /// No description provided for @driveIntroPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Files you open on the computer become normal files there.'**
  String get driveIntroPrivacy;

  /// No description provided for @driveAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get driveAddress;

  /// No description provided for @driveOneTimePassword.
  ///
  /// In en, this message translates to:
  /// **'One-time password'**
  String get driveOneTimePassword;

  /// No description provided for @driveReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Read-only'**
  String get driveReadOnly;

  /// No description provided for @driveReadWrite.
  ///
  /// In en, this message translates to:
  /// **'Read & write'**
  String get driveReadWrite;

  /// No description provided for @driveSharingStatus.
  ///
  /// In en, this message translates to:
  /// **'Sharing'**
  String get driveSharingStatus;

  /// No description provided for @driveActOpened.
  ///
  /// In en, this message translates to:
  /// **'opened'**
  String get driveActOpened;

  /// No description provided for @driveActSaved.
  ///
  /// In en, this message translates to:
  /// **'saved'**
  String get driveActSaved;

  /// No description provided for @driveActDeleted.
  ///
  /// In en, this message translates to:
  /// **'deleted'**
  String get driveActDeleted;

  /// No description provided for @driveActMoved.
  ///
  /// In en, this message translates to:
  /// **'moved'**
  String get driveActMoved;

  /// No description provided for @driveActRejected.
  ///
  /// In en, this message translates to:
  /// **'wrong password'**
  String get driveActRejected;

  /// No description provided for @settingsLegalInfo.
  ///
  /// In en, this message translates to:
  /// **'Legal information'**
  String get settingsLegalInfo;

  /// No description provided for @legalViewOnline.
  ///
  /// In en, this message translates to:
  /// **'View online'**
  String get legalViewOnline;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
