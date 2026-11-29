# Privacy Policy – BluVault App

**Last updated: November 2026**

## 1. Data Controller

neuraBlu AI S.L.
Calle Guzman el Bueno 10, 29018 Málaga, Spain
Email: privacy@neurablu.ai

## 2. Overview

BluVault (hereinafter "App") keeps notes, photos and files encrypted on your phone. It is built so that your content stays on your device: the App has no account, no servers of ours, no analytics, no advertising and no tracking.

**We do not collect, receive or store any of the content you put into the App, and no personal data about you is sent to us.** This policy explains what the App stores on your device, what the permissions it asks for are used for, and the few cases in which data leaves the App because you ask it to.

## 3. What the App stores on your device

### 3.1 Your vault

Notes, photos, videos and files you add to the App are stored only on your device, in the App's private storage area. Each item is encrypted with its own key (AES-256-GCM). Those keys are protected by a master key, which is in turn protected by a key derived from your PIN (Argon2id). The master key is kept in the device's secure storage (iOS Keychain or Android Keystore) and can only be used on this device.

Your PIN itself is never stored, neither on the device nor anywhere else. Because nobody else has a copy of your keys, **we cannot recover your data if you forget your PIN**.

### 3.2 Settings and security state

The App also stores, on the device only: your settings (for example the auto-lock time and whether Face ID or fingerprint unlock is turned on), and the number of wrong PIN attempts, so that the waiting time between attempts survives a restart of the App.

### 3.3 No backups

The vault is deliberately excluded from iCloud backups on iOS, and Android cloud backup and device-to-device transfer are turned off for the App. Your content is therefore not copied to Apple's, Google's or anyone else's servers through backups. It also means that if you lose your device or delete the App, the content is gone.

**Legal basis:** None of this data reaches us, so we do not process it. The storage on your device serves to provide the App's core function at your request.

## 4. Permissions and what they are used for

The App only asks for a permission when you use the feature that needs it. You can refuse or withdraw any permission in your device's settings; only the related feature stops working.

- **Camera:** to take photos that go straight into the encrypted vault. They are not saved to your photo library.
- **Photo library:** to choose photos and videos to copy into the vault. The App reads only the items you select. The originals stay in your photo library; the App cannot delete them.
- **Files:** files are chosen through the system's file picker. Temporary copies the picker creates inside the App are deleted right after they have been encrypted.
- **Face ID / fingerprint:** optional, to unlock the vault. The biometric check is carried out entirely by your device's operating system. The App never receives your face or fingerprint data; it only learns whether the check succeeded.
- **Local network:** only for the network drive described in Section 5.

## 5. Network drive (optional)

If you start the network drive, the App lets a computer on the **same Wi-Fi network** open your vault like a drive, without installing anything. This is the only feature through which content leaves the App, and only while you have it switched on.

- The connection runs **directly between your phone and your computer** over your local network, encrypted with TLS. It never passes through our servers or the internet.
- The server only listens on Wi-Fi, never on mobile data or VPN connections.
- Access requires one-time login credentials shown on your phone for that session. The drive is read-only unless you allow changes.
- While sharing is on, the App shows which devices are connected (by their network address) and what they recently accessed, so that you can block a device. This list is kept in memory for the current session only and discarded when sharing stops; it is never sent to us.
- Sharing stops when you leave the sharing screen, leave the App, lock the vault, or after 10 minutes without access.

Once files are copied to your computer, they are outside the App, and their protection depends on that computer.

## 6. Video and audio playback

To play videos and audio, the App streams the decrypted content to the device's own media player through a connection that exists only inside your phone (127.0.0.1). It cannot be reached from the network and nothing decrypted is written to storage.

## 7. Purchases

If you buy the App, the purchase is handled entirely by Apple (App Store) or Google (Google Play) under your agreement with them. We do not receive your name, email address or payment details; we only receive the aggregated sales reports the stores provide to all developers.

## 8. Crash reports from Apple and Google

The App contains no crash-reporting or analytics software of its own. If you have agreed in your device settings to share diagnostics with app developers, Apple or Google may provide us with anonymous crash reports and usage statistics about the App. These do not contain your vault content. Whether this happens is controlled in your device settings, and that processing is governed by Apple's or Google's privacy policies.

## 9. Data sharing with third parties

We do not sell data and do not share it for advertising. Since the App sends us no personal data, there is nothing we could share. The App contains no advertising, no third-party analytics and no tracking SDKs.

## 10. How long data is kept

Content and settings stay on your device until you delete them in the App, delete the vault, or uninstall the App. If you have turned on the option to delete the vault after 10 wrong PINs, it is deleted when that happens.

On an iPhone, the keys in the Keychain can outlive an uninstall. When the App is installed again, it detects such leftover keys and deletes them.

## 11. Your rights

You have the following rights under the GDPR: access (Art. 15), rectification (Art. 16), erasure (Art. 17), restriction of processing (Art. 18), data portability (Art. 20) and objection (Art. 21). Because we hold no personal data from the App, we will normally have nothing to provide or delete; you can delete all content yourself in the App at any time. You are still welcome to contact us at privacy@neurablu.ai.

You also have the right to lodge a complaint with a data protection supervisory authority. The competent authority is the Spanish Data Protection Agency (Agencia Española de Protección de Datos, AEPD, www.aepd.es).

## 12. Children

The App is not directed at children. It collects no personal data from anyone, including children.

## 13. Data security

- Encryption of all content on the device (AES-256-GCM, a separate key per item)
- Keys protected by your PIN (Argon2id) and the device's secure storage
- Increasing waiting times after wrong PINs, and optional deletion after 10 wrong attempts
- Automatic locking when the App leaves the foreground or is inactive
- Protection against screenshots and screen recording where the operating system allows it
- No copies of your content in backups

## 14. Changes to this privacy policy

We will update this policy if the App's features or the legal requirements change. The current version is always available at this address.

## 15. Contact

For questions about data privacy, please contact us at:

neuraBlu AI S.L.
Calle Guzman el Bueno 10, 29018 Málaga, Spain
Email: privacy@neurablu.ai
