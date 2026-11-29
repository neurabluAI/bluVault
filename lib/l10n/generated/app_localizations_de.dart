// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'BluVault';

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

  @override
  String get tabNotes => 'Notizen';

  @override
  String get tabPhotos => 'Fotos';

  @override
  String get tabFiles => 'Dateien';

  @override
  String get addNote => 'Neue Notiz';

  @override
  String get addTakePhoto => 'Foto aufnehmen';

  @override
  String get addChoosePhotos => 'Fotos & Videos auswählen';

  @override
  String get addImportFiles => 'Dateien importieren';

  @override
  String get photosEmpty =>
      'Noch keine Fotos. Tippe auf +, um eines aufzunehmen oder hinzuzufügen. Fotos hier landen nicht in deiner Galerie.';

  @override
  String get filesEmpty =>
      'Noch keine Dateien. Tippe auf +, um eine zu importieren.';

  @override
  String importing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien werden verschlüsselt…',
      one: '1 Datei wird verschlüsselt…',
    );
    return '$_temp0';
  }

  @override
  String importFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien konnten nicht importiert werden.',
      one: '1 Datei konnte nicht importiert werden.',
    );
    return '$_temp0';
  }

  @override
  String get importOriginalHint =>
      'Das Original bleibt, wo es war. Lösche es dort, wenn es nicht auf dem Handy bleiben soll.';

  @override
  String get fileRename => 'Umbenennen';

  @override
  String get fileRenameTitle => 'Datei umbenennen';

  @override
  String get fileNameHint => 'Dateiname';

  @override
  String get save => 'Speichern';

  @override
  String get fileDelete => 'Datei löschen';

  @override
  String get fileDeleteConfirm =>
      'Diese Datei löschen? Das kann nicht rückgängig gemacht werden.';

  @override
  String get fileMoveToPhotos => 'Zu Fotos verschieben';

  @override
  String get fileMoveToFiles => 'Zu Dateien verschieben';

  @override
  String get fileNoPreview =>
      'Dieser Dateityp kann in der App nicht angezeigt werden. Er bleibt verschlüsselt im Tresor.';

  @override
  String get fileTooLargeToPreview =>
      'Diese Datei ist zu groß, um sie in der App anzuzeigen.';

  @override
  String get fileOpenFailed =>
      'Diese Datei konnte nicht entschlüsselt werden. Sie ist möglicherweise beschädigt.';

  @override
  String fileDetails(String type, String size) {
    return '$type · $size';
  }

  @override
  String get pickerFailed => 'Die Auswahl konnte nicht geöffnet werden.';

  @override
  String get driveTitle => 'Netzlaufwerk';

  @override
  String get driveOpen => 'Netzlaufwerk';

  @override
  String get driveIntroTitle => 'Tresor vom Computer aus öffnen';

  @override
  String get driveIntroBody =>
      'Solange das Handy und dein Mac oder PC im selben WLAN sind, kann der Computer den Tresor wie ein Netzlaufwerk öffnen. Auf dem Computer wird nichts installiert.';

  @override
  String get driveWarningTitle => 'Was das Handy verlässt';

  @override
  String get driveWarningBody =>
      'Dateien, die du auf dem Computer öffnest oder kopierst, sind dort normale Dateien. Der Computer kann Vorschauen, Listen zuletzt benutzter Dateien und Kopien behalten. Gib den Tresor nur für Computer frei, denen du vertraust.';

  @override
  String get driveContinue => 'Weiter';

  @override
  String get driveStart => 'Freigabe starten';

  @override
  String get driveStarting =>
      'Das Laufwerk wird vorbereitet… Beim ersten Mal dauert das ein paar Sekunden.';

  @override
  String get driveStop => 'Freigabe beenden';

  @override
  String get driveConnectHint =>
      'Öffne auf deinem Mac den Finder, drücke ⌘K und gib ein:';

  @override
  String get driveOtherSystems =>
      'Windows: „Netzlaufwerk verbinden“ mit derselben Adresse. Linux: davs:// statt https:// verwenden.';

  @override
  String get driveUsername => 'Benutzername';

  @override
  String get drivePassword => 'Passwort';

  @override
  String get driveFingerprint => 'Zertifikat-Fingerabdruck (SHA-256)';

  @override
  String get driveCertificateHint =>
      'Der Finder warnt, dass dem Zertifikat nicht vertraut wird. Wähle „Zertifikat einblenden“, prüfe, ob der SHA-256-Fingerabdruck mit dem oben übereinstimmt, und wähle dann „Fortfahren“.';

  @override
  String get driveAllowChanges => 'Änderungen vom Computer erlauben';

  @override
  String get driveAllowChangesHint =>
      'Wenn aus, kann der Computer Dateien nur öffnen und kopieren. Verbinde dich danach im Finder neu.';

  @override
  String get driveSharedFolders => 'Freigegebene Ordner';

  @override
  String get driveDevices => 'Verbundene Geräte';

  @override
  String get driveNoDevices => 'Noch kein Gerät verbunden.';

  @override
  String get driveBlock => 'Sperren';

  @override
  String get driveActivity => 'Aktivität';

  @override
  String get driveKeepOpen =>
      'Lass diesen Bildschirm geöffnet. Die Freigabe endet, wenn du die App verlässt, das Handy sperrst oder 10 Minuten lang niemand zugreift.';

  @override
  String get driveStoppedNoWifi => 'Verbinde das Handy zuerst mit einem WLAN.';

  @override
  String get driveStoppedPort =>
      'Das Laufwerk konnte in diesem Netzwerk nicht gestartet werden.';

  @override
  String get driveStoppedIdle =>
      'Die Freigabe wurde nach 10 Minuten ohne Zugriff beendet.';

  @override
  String get driveStoppedFailed =>
      'Die Freigabe konnte nicht gestartet werden.';

  @override
  String driveLastSeen(String time) {
    return 'Letzter Zugriff $time';
  }

  @override
  String get driveBlockedDevices => 'Gesperrte Geräte';

  @override
  String get driveBlockedGuessing =>
      'Gesperrt nach zu vielen falschen Passwörtern';

  @override
  String get driveBlockedByYou => 'Von dir gesperrt';

  @override
  String get driveUnblock => 'Wieder erlauben';

  @override
  String get newFolder => 'Neuer Ordner';

  @override
  String get folderNameHint => 'Ordnername';

  @override
  String get folderCreate => 'Erstellen';

  @override
  String get folderRename => 'Ordner umbenennen';

  @override
  String get folderDelete => 'Ordner löschen';

  @override
  String get folderDeleteConfirm =>
      'Diesen Ordner mit allem Inhalt löschen? Das kann nicht rückgängig gemacht werden.';

  @override
  String folderItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Elemente',
      one: '1 Element',
      zero: 'Leer',
    );
    return '$_temp0';
  }

  @override
  String get folderEmpty =>
      'Dieser Ordner ist leer. Tippe auf +, um etwas hinzuzufügen.';

  @override
  String get moveToFolder => 'In Ordner verschieben';

  @override
  String get moveTopLevel => 'Oberste Ebene';

  @override
  String get duplicate => 'Duplizieren';

  @override
  String get copySuffix => 'Kopie';

  @override
  String get mediaPlay => 'Abspielen';

  @override
  String get mediaPause => 'Pause';

  @override
  String get biometricUseFace => 'Face ID verwenden';

  @override
  String get biometricUseFingerprint => 'Fingerabdruck verwenden';

  @override
  String get biometricUseOther => 'Biometrie verwenden';

  @override
  String get biometricPromptTitle => 'BluVault entsperren';

  @override
  String get biometricPromptCancel => 'PIN verwenden';

  @override
  String get biometricInvalidated =>
      'Face ID oder Fingerabdrücke wurden auf diesem Gerät geändert. Entsperre mit deiner PIN und schalte das biometrische Entsperren in den Einstellungen wieder ein.';

  @override
  String get settingsBiometricFace => 'Mit Face ID entsperren';

  @override
  String get settingsBiometricFingerprint => 'Mit Fingerabdruck entsperren';

  @override
  String get settingsBiometricOther => 'Biometrisch entsperren';

  @override
  String get settingsBiometricHint =>
      'Deine PIN funktioniert immer auch. Wird ein neues Gesicht oder ein neuer Fingerabdruck auf dem Gerät hinzugefügt, schaltet sich das aus.';

  @override
  String get settingsBiometricFailed =>
      'Das biometrische Entsperren konnte nicht eingeschaltet werden.';

  @override
  String get notesEmptyTitle => 'Noch keine Notizen';

  @override
  String get notesEmptyBody =>
      'Tippe auf +, um deine erste Notiz zu schreiben. Sie wird beim Tippen verschlüsselt.';

  @override
  String get photosEmptyTitle => 'Noch keine Fotos';

  @override
  String get photosEmptyBody =>
      'Tippe auf +, um eines aufzunehmen oder hinzuzufügen. Fotos hier landen nicht in deiner Galerie.';

  @override
  String get filesEmptyTitle => 'Noch keine Dateien';

  @override
  String get filesEmptyBody =>
      'Tippe auf +, um Dokumente zu importieren. Sie bleiben verschlüsselt auf diesem Handy.';

  @override
  String get addSheetTitle => 'Hinzufügen';

  @override
  String get photoDelete => 'Foto löschen';

  @override
  String get videoDelete => 'Video löschen';

  @override
  String get photoDeleteConfirm =>
      'Dieses Foto löschen? Das kann nicht rückgängig gemacht werden.';

  @override
  String get videoDeleteConfirm =>
      'Dieses Video löschen? Das kann nicht rückgängig gemacht werden.';

  @override
  String get statusSaved => 'Gespeichert';

  @override
  String get toastMoved => 'Verschoben';

  @override
  String get toastDuplicated => 'Dupliziert';

  @override
  String get toastDeleted => 'Gelöscht';

  @override
  String pdfPageOf(int current, int total) {
    return 'Seite $current / $total';
  }

  @override
  String get settingsSectionLocking => 'Sperren';

  @override
  String get settingsSectionSecurity => 'Sicherheit';

  @override
  String get settingsSectionAbout => 'Über';

  @override
  String get settingsPro => 'BluVault Pro';

  @override
  String get settingsLater => 'Später';

  @override
  String get settingsOpenSource => 'Open Source (GPLv3)';

  @override
  String get settingsPrivacyPolicy => 'Datenschutzerklärung';

  @override
  String get settingsMadeBy => 'Von neurablu · NEURABLU AI S.L.';

  @override
  String get driveStartingTitle => 'Das Laufwerk wird vorbereitet…';

  @override
  String get driveStartingHint =>
      'Beim ersten Mal dauert das ein paar Sekunden.';

  @override
  String get driveIntroPrivacy =>
      'Dateien, die du auf dem Computer öffnest, sind dort normale Dateien.';

  @override
  String get driveAddress => 'Adresse';

  @override
  String get driveOneTimePassword => 'Einmal-Passwort';

  @override
  String get driveReadOnly => 'Nur lesen';

  @override
  String get driveReadWrite => 'Lesen & schreiben';

  @override
  String get driveSharingStatus => 'Freigabe aktiv';

  @override
  String get driveActOpened => 'geöffnet';

  @override
  String get driveActSaved => 'gespeichert';

  @override
  String get driveActDeleted => 'gelöscht';

  @override
  String get driveActMoved => 'verschoben';

  @override
  String get driveActRejected => 'falsches Passwort';
}
