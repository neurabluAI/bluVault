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
  /// **'MobileVault'**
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
  /// **'This PIN is too easy to guess. Choose another one.'**
  String get setupTooSimple;

  /// No description provided for @setupNoRecoveryHint.
  ///
  /// In en, this message translates to:
  /// **'Your PIN can\'t be recovered. If you forget it, the notes in this vault are lost.'**
  String get setupNoRecoveryHint;

  /// No description provided for @setupWipedNotice.
  ///
  /// In en, this message translates to:
  /// **'The vault was deleted after too many wrong PINs.'**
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
  /// **'Protects your notes if someone tries to guess your PIN.'**
  String get settingsWipeOnFailuresHint;

  /// No description provided for @settingsDeleteVault.
  ///
  /// In en, this message translates to:
  /// **'Delete vault'**
  String get settingsDeleteVault;

  /// No description provided for @settingsDeleteVaultConfirm.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes all notes on this device.'**
  String get settingsDeleteVaultConfirm;

  /// No description provided for @screenshotWarning.
  ///
  /// In en, this message translates to:
  /// **'A screenshot was taken. It\'s now in your Photos and may contain vault content.'**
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
  /// **'Choose photos'**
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
  /// **'The original stays where it was. Delete it there if it shouldn\'t stay on the phone.'**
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
  /// **'This file is too large to show in the app.'**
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
