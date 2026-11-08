// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'MobileVault';

  @override
  String get setupTitle => 'Wähle eine 6-stellige PIN';

  @override
  String get setupConfirmTitle => 'Gib deine PIN noch einmal ein';

  @override
  String get setupMismatch =>
      'Die PINs stimmen nicht überein. Versuch es noch einmal.';

  @override
  String get setupTooSimple =>
      'Diese PIN ist zu leicht zu erraten. Wähle eine andere.';

  @override
  String get setupNoRecoveryHint =>
      'Deine PIN kann nicht wiederhergestellt werden. Wenn du sie vergisst, sind die Notizen in diesem Tresor verloren.';

  @override
  String get setupWipedNotice =>
      'Der Tresor wurde nach zu vielen falschen PINs gelöscht.';

  @override
  String get setupCreating => 'Dein Tresor wird erstellt…';

  @override
  String get unlockTitle => 'Gib deine PIN ein';

  @override
  String get unlockWrongPin => 'Falsche PIN.';

  @override
  String unlockAttemptsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Noch $count Versuche, bevor der Tresor gelöscht wird.',
      one: 'Noch 1 Versuch, bevor der Tresor gelöscht wird.',
    );
    return '$_temp0';
  }

  @override
  String unlockLockedOut(String time) {
    return 'Zu viele falsche PINs. Versuch es in $time erneut.';
  }

  @override
  String get unlockChecking => 'Wird geprüft…';

  @override
  String get pinDeleteDigit => 'Ziffer löschen';

  @override
  String pinDigitsEntered(int count) {
    return '$count von 6 Ziffern eingegeben';
  }

  @override
  String get notesTitle => 'Tresor';

  @override
  String get notesEmpty =>
      'Noch keine Notizen. Tippe auf +, um eine hinzuzufügen.';

  @override
  String notesUnreadable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einträge konnten nicht gelesen werden.',
      one: '1 Eintrag konnte nicht gelesen werden.',
    );
    return '$_temp0';
  }

  @override
  String get newNote => 'Neue Notiz';

  @override
  String get untitledNote => 'Ohne Titel';

  @override
  String get noteTitleHint => 'Titel';

  @override
  String get noteBodyHint => 'Schreib etwas…';

  @override
  String get noteDelete => 'Notiz löschen';

  @override
  String get noteDeleteConfirm =>
      'Diese Notiz löschen? Das kann nicht rückgängig gemacht werden.';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get delete => 'Löschen';

  @override
  String get lockNow => 'Jetzt sperren';

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get settingsAutoLock => 'Sperren nach Inaktivität';

  @override
  String settingsAutoLockMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes Minuten',
      one: '1 Minute',
    );
    return '$_temp0';
  }

  @override
  String get settingsAutoLockHint =>
      'Der Tresor sperrt sich außerdem immer, wenn du die App verlässt.';

  @override
  String get settingsWipeOnFailures => 'Tresor nach 10 falschen PINs löschen';

  @override
  String get settingsWipeOnFailuresHint =>
      'Schützt deine Notizen, falls jemand versucht, deine PIN zu erraten.';

  @override
  String get settingsDeleteVault => 'Tresor löschen';

  @override
  String get settingsDeleteVaultConfirm =>
      'Dadurch werden alle Notizen auf diesem Gerät endgültig gelöscht.';

  @override
  String get screenshotWarning =>
      'Es wurde ein Bildschirmfoto gemacht. Es liegt jetzt in deinen Fotos und kann Inhalte aus dem Tresor zeigen.';

  @override
  String get privacyCoverLabel => 'Inhalt ausgeblendet';
}
