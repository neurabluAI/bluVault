# Datenschutzerklärung – BluVault App

**Stand: November 2026**

## 1. Verantwortlicher

neuraBlu AI S.L.
Calle Guzman el Bueno 10, 29018 Málaga, Spanien
E-Mail: privacy@neurablu.ai

## 2. Überblick

BluVault (im Folgenden „App“) bewahrt Notizen, Fotos und Dateien verschlüsselt auf dem Smartphone auf. Die App ist so gebaut, dass die Inhalte auf dem Gerät bleiben: Sie hat kein Konto, keine eigenen Server, keine Analyse, keine Werbung und kein Tracking.

**Wir erheben, empfangen oder speichern keine der Inhalte, die in der App abgelegt werden, und es werden keine personenbezogenen Daten an uns übermittelt.** Diese Erklärung beschreibt, was die App auf dem Gerät speichert, wofür die angefragten Berechtigungen genutzt werden und in welchen wenigen Fällen Daten die App verlassen – nämlich nur, wenn dies ausdrücklich veranlasst wird.

## 3. Was die App auf dem Gerät speichert

### 3.1 Der Tresor

Notizen, Fotos, Videos und Dateien, die zur App hinzugefügt werden, liegen ausschließlich auf dem Gerät, im privaten Speicherbereich der App. Jedes Element ist mit einem eigenen Schlüssel verschlüsselt (AES-256-GCM). Diese Schlüssel sind durch einen Hauptschlüssel geschützt, der wiederum durch einen aus der PIN abgeleiteten Schlüssel geschützt ist (Argon2id). Der Hauptschlüssel liegt im sicheren Speicher des Geräts (iOS-Schlüsselbund bzw. Android Keystore) und ist nur auf diesem Gerät nutzbar.

Die PIN selbst wird nirgends gespeichert – weder auf dem Gerät noch anderswo. Da niemand sonst eine Kopie der Schlüssel hat, **können wir die Daten bei vergessener PIN nicht wiederherstellen**.

### 3.2 Einstellungen und Sicherheitsstatus

Außerdem speichert die App, ebenfalls nur auf dem Gerät: die Einstellungen (zum Beispiel die Zeit bis zur automatischen Sperre und ob die Entsperrung per Face ID oder Fingerabdruck aktiv ist) sowie die Zahl der falschen PIN-Eingaben, damit die Wartezeit zwischen Versuchen auch einen Neustart der App übersteht.

### 3.3 Keine Backups

Der Tresor ist unter iOS bewusst von iCloud-Backups ausgenommen; unter Android sind Cloud-Backup und Geräteübertragung für die App abgeschaltet. Die Inhalte werden also nicht über Backups auf Server von Apple, Google oder anderen kopiert. Das bedeutet auch: Geht das Gerät verloren oder wird die App gelöscht, sind die Inhalte weg.

**Rechtsgrundlage:** Keine dieser Daten erreicht uns; wir verarbeiten sie daher nicht. Die Speicherung auf dem Gerät dient allein der Kernfunktion der App.

## 4. Berechtigungen und wofür sie genutzt werden

Die App fragt eine Berechtigung erst an, wenn die Funktion genutzt wird, die sie braucht. Jede Berechtigung kann in den Geräteeinstellungen verweigert oder widerrufen werden; dann funktioniert nur die zugehörige Funktion nicht.

- **Kamera:** für Fotos, die direkt in den verschlüsselten Tresor gehen. Sie werden nicht in der Fotomediathek gespeichert.
- **Fotomediathek:** zur Auswahl von Fotos und Videos, die in den Tresor kopiert werden. Die App liest nur die ausgewählten Elemente. Die Originale bleiben in der Mediathek; die App kann sie nicht löschen.
- **Dateien:** Dateien werden über die Dateiauswahl des Systems gewählt. Temporäre Kopien, die dabei in der App entstehen, werden direkt nach der Verschlüsselung gelöscht.
- **Face ID / Fingerabdruck:** optional, zum Entsperren des Tresors. Die biometrische Prüfung führt ausschließlich das Betriebssystem des Geräts durch. Die App erhält niemals Gesichts- oder Fingerabdruckdaten, sondern nur die Information, ob die Prüfung erfolgreich war.
- **Lokales Netzwerk:** nur für das in Abschnitt 5 beschriebene Netzlaufwerk.

## 5. Netzlaufwerk (optional)

Wird das Netzlaufwerk gestartet, kann ein Computer im **selben WLAN** den Tresor wie ein Laufwerk öffnen, ohne dass dort etwas installiert werden muss. Nur über diese Funktion verlassen Inhalte die App, und nur, solange sie eingeschaltet ist.

- Die Verbindung läuft **direkt zwischen Smartphone und Computer** im lokalen Netzwerk und ist per TLS verschlüsselt. Sie läuft nie über unsere Server oder das Internet.
- Der Server lauscht nur im WLAN, nie über mobile Daten oder VPN-Verbindungen.
- Der Zugriff erfordert Einmal-Zugangsdaten, die für die jeweilige Sitzung auf dem Smartphone angezeigt werden. Das Laufwerk ist schreibgeschützt, solange Änderungen nicht erlaubt werden.
- Während der Freigabe zeigt die App, welche Geräte verbunden sind (anhand ihrer Netzwerkadresse) und worauf sie zuletzt zugegriffen haben, damit ein Gerät gesperrt werden kann. Diese Liste existiert nur im Arbeitsspeicher und nur für die laufende Sitzung; sie wird beim Beenden der Freigabe verworfen und nie an uns übermittelt.
- Die Freigabe endet beim Verlassen des Freigabebildschirms oder der App, beim Sperren des Tresors oder nach 10 Minuten ohne Zugriff.

Auf den Computer kopierte Dateien befinden sich außerhalb der App; ihr Schutz hängt dann von diesem Computer ab.

## 6. Wiedergabe von Video und Audio

Zur Wiedergabe von Videos und Audio streamt die App die entschlüsselten Inhalte an den Mediaplayer des Geräts – über eine Verbindung, die nur innerhalb des Smartphones besteht (127.0.0.1). Sie ist aus dem Netzwerk nicht erreichbar, und nichts Entschlüsseltes wird in den Speicher geschrieben.

## 7. Käufe

Wird die App gekauft, wickeln Apple (App Store) oder Google (Google Play) den Kauf vollständig im Rahmen des Vertrags mit dem jeweiligen Anbieter ab. Wir erhalten weder Namen noch E-Mail-Adresse noch Zahlungsdaten, sondern nur die zusammengefassten Verkaufsberichte, die die Stores allen Entwicklern bereitstellen.

## 8. Absturzberichte von Apple und Google

Die App enthält keine eigene Software für Absturzberichte oder Analyse. Wurde in den Geräteeinstellungen der Weitergabe von Diagnosedaten an App-Entwickler zugestimmt, können Apple oder Google uns anonyme Absturzberichte und Nutzungsstatistiken zur App bereitstellen. Diese enthalten keine Tresorinhalte. Ob das geschieht, wird in den Geräteeinstellungen festgelegt; diese Verarbeitung unterliegt den Datenschutzerklärungen von Apple bzw. Google.

## 9. Weitergabe an Dritte

Wir verkaufen keine Daten und geben sie nicht für Werbezwecke weiter. Da die App uns keine personenbezogenen Daten übermittelt, gibt es nichts, was wir weitergeben könnten. Die App enthält keine Werbung, keine Analyse von Drittanbietern und keine Tracking-SDKs.

## 10. Speicherdauer

Inhalte und Einstellungen bleiben auf dem Gerät, bis sie in der App gelöscht werden, der Tresor gelöscht oder die App deinstalliert wird. Ist die Option aktiviert, den Tresor nach 10 falschen PIN-Eingaben zu löschen, wird er in diesem Fall gelöscht.

Auf einem iPhone können die Schlüssel im Schlüsselbund eine Deinstallation überdauern. Wird die App erneut installiert, erkennt sie solche verbliebenen Schlüssel und löscht sie.

## 11. Rechte der betroffenen Personen

Nach der DSGVO bestehen folgende Rechte: Auskunft (Art. 15), Berichtigung (Art. 16), Löschung (Art. 17), Einschränkung der Verarbeitung (Art. 18), Datenübertragbarkeit (Art. 20) und Widerspruch (Art. 21). Da wir aus der App keine personenbezogenen Daten erhalten, gibt es in der Regel nichts, was wir herausgeben oder löschen könnten; alle Inhalte lassen sich jederzeit selbst in der App löschen. Anfragen sind dennoch jederzeit möglich unter privacy@neurablu.ai.

Zudem besteht das Recht auf Beschwerde bei einer Datenschutz-Aufsichtsbehörde. Zuständig ist die spanische Datenschutzbehörde (Agencia Española de Protección de Datos, AEPD, www.aepd.es).

## 12. Kinder

Die App richtet sich nicht an Kinder. Sie erhebt von niemandem personenbezogene Daten, auch nicht von Kindern.

## 13. Datensicherheit

- Verschlüsselung aller Inhalte auf dem Gerät (AES-256-GCM, ein eigener Schlüssel je Element)
- Schlüssel geschützt durch die PIN (Argon2id) und den sicheren Speicher des Geräts
- Steigende Wartezeiten nach falschen PIN-Eingaben und optionale Löschung nach 10 Fehlversuchen
- Automatische Sperre, sobald die App den Vordergrund verlässt oder inaktiv ist
- Schutz vor Screenshots und Bildschirmaufnahmen, soweit das Betriebssystem es erlaubt
- Keine Kopien der Inhalte in Backups

## 14. Änderungen dieser Datenschutzerklärung

Wir passen diese Erklärung an, wenn sich die Funktionen der App oder die rechtlichen Anforderungen ändern. Die aktuelle Fassung ist immer unter dieser Adresse abrufbar.

## 15. Kontakt

Bei Fragen zum Datenschutz:

neuraBlu AI S.L.
Calle Guzman el Bueno 10, 29018 Málaga, Spanien
E-Mail: privacy@neurablu.ai
