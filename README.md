# BluVault

A Flutter app (iOS + Android) whose data is only visible inside the app.
See [CONCEPT.md](CONCEPT.md) for the full concept.

## Status: M1 – Local vault ✅

- **Vault setup:** choose a 6-digit PIN on a custom keypad, so the system keyboard
  never sees it. Repeated digits and straight runs like `123456` are rejected.
- **Encryption:**
  - The PIN is turned into a key with Argon2id (19 MiB, 2 passes).
  - That key wraps a random 256-bit master key, which is stored in the Keychain or
    Keystore (`ThisDeviceOnly`).
  - Each note has its own AES-256-GCM key, wrapped by the master key. The blob is
    bound to its file name, so it can't be swapped into another file.
- **Brute-force protection:**
  - 3 free attempts, then a 30 s delay that doubles up to 1 h.
  - Attempts are counted *before* checking the PIN and survive app restarts.
  - Optional setting: delete the vault after 10 wrong PINs.
- **Auto-lock:**
  - Locks immediately when the app leaves the foreground, and after 1, 5 or 15 min of
    inactivity (typing counts as activity).
  - Locking unmounts the whole vault UI and zeroes the master key.
- **Notes:** create, edit (autosave) and delete.
- **Keeping data inside the app:**
  - Storage is in the private Application Support directory, with no Files-app
    access on iOS.
  - Backups: excluded from iCloud on iOS; Android backup and device transfer are
    disabled.
  - Android: `FLAG_SECURE` blocks screenshots and screen recording, and hides the
    preview in recent apps.
  - iOS: a blur cover shows in the app switcher and during screen capture.
    Screenshots can't be blocked on iOS, so the app shows a warning instead.
  - Text fields have keyboard learning, autocorrect and suggestions off, and no
    copy, cut, share or look-up.
- **Languages:** English and German.

### Deviations from the concept (for M1)
- **Encrypted index:** there is no SQLCipher index yet. Notes are individual
  encrypted blobs that are decrypted on load. That's fine at note-scale; an index
  comes with files and photos in M2.
- **Biometric unlock** (`local_auth`) is not included yet.
- **Recovery phrase:** not included yet. The setup screen warns that a forgotten PIN
  means the data is lost.
- **Copying out of notes** is always off. The opt-in setting with clipboard
  auto-clear isn't built.
- **Root and jailbreak detection** is not included yet.

## Status: M2 – Files & photos ✅

- **Adding items:** take a photo, choose photos from the library, or import files. The
  camera never saves to the photo library.
- **Storage:** each file is stored as encrypted 256 KB chunks with its own key. Every
  chunk is bound to its file and position, so chunks can't be swapped, and any byte
  range can be read without decrypting the whole file (needed for the M5 network
  drive).
- **Temporary copies:** the pickers make plaintext copies inside the app sandbox, and
  these are deleted right after encryption. Originals elsewhere are never deleted;
  the app reminds you that they're still there.
- **Thumbnails:** photos get thumbnails, generated in memory and stored encrypted.
- **Viewers:** images (zoomable), PDFs and text files open in the app. Content is
  decrypted into memory only. Text selection is off in the PDF and text viewers, and
  Flutter's image cache is cleared on lock.
- **Managing files:** rename, move between Photos and Files, and delete.
- **Auto-lock while picking:** the system pickers don't trigger auto-lock. The vault
  still locks if you stay away more than 5 minutes.

### M2 deviations
- **Deleting originals:** there's no option to delete the original from the photo
  library after import, because that needs full photo-library permission. The app
  shows a hint instead.
- **Video and audio** are stored and listed but can't be played in the app yet.
- **iOS permission texts** are English only.

## Status: M5 – Network drive ✅

Open the vault from a computer on the same Wi-Fi, with nothing installed there:
Finder → **⌘K** → `https://<phone-ip>:8443`.

- **Server:** the phone runs a WebDAV server over TLS.
  - It uses a self-signed RSA certificate, created once per device and stored in the
    Keychain or Keystore.
  - The fingerprint is shown on the phone, so you can compare it in Finder's
    certificate dialog.
- **Login:** One-time credentials for each session (`vault` / `xxxx-xxxx-xxxx`). A device that tries 10 *different* wrong passwords is blocked; sharing continues for everyone else, and the phone can allow it again. Repeating the same wrong password (e.g. Finder retrying an old saved login) only counts once.
- **Folders:** `/Notes` (each note is a `.md` file), `/Photos` and `/Files`. Each
  folder can be hidden from the drive.
- **Read-only** is the default, and Finder mounts the drive read-only. Turning on
  "Allow changes" lets the computer:
  - add files, which are encrypted on arrival;
  - edit notes;
  - rename, move between Photos and Files, and delete.
- **Decrypted data** is streamed from memory, including byte ranges for large files.
  Nothing decrypted is ever written to the phone's disk.
- **Finder's helper files** (`.DS_Store`, `._*`) are kept in memory only. A
  `.metadata_never_index` marker stops Spotlight from indexing the drive.
- **The server only listens on Wi-Fi**, never on mobile data or VPN interfaces.
- **When sharing stops:** when you leave the screen, leave the app or lock the vault,
  and after 10 minutes without access.
- **While sharing:**
  - the screen stays on;
  - you can see connected devices (and block them) and recent activity;
  - requests from the computer count as activity, so the vault doesn't auto-lock.

### M5 deviations from the concept
- **Android background sharing:** there's no foreground service, so on Android the
  sharing screen must stay open, just like on iOS. That keeps the rule "leaving the
  app locks the vault" without exceptions.
- **Bonjour:** the drive isn't announced over Bonjour, so you connect with ⌘K.
- **Activity log:** kept for the current session only, not saved.
- **Switching read-only / read-write** takes effect after reconnecting in Finder.
- **Certificate warning:** the certificate is issued for `bluvault.local` rather
  than the phone's changing IP, so Finder warns on connect until you trust it.

## Folders, copying and video

- **Folders** in Notes, Photos and Files, nested to any depth.
  - In the app: the **+** button now adds to the visible tab or folder, and offers
    "New folder".
  - Folders can be renamed, moved (never into themselves), duplicated and deleted.
    Deleting a folder deletes everything in it.
  - Items whose folder is missing (for example damaged) appear at the top level
    instead of disappearing.
- **Move to folder and Duplicate** for notes, files and photos. A copy is decrypted
  and encrypted again with a new key, so it's independent of the original.
- **Network drive:**
  - `MKCOL` creates folders, so dragging a whole folder from Finder works.
  - `COPY` copies files and folders, including notes within Notes and files between
    Photos and Files.
  - Paths can be nested, e.g. `/Files/Taxes/2025/scan.pdf`.
- **Videos and audio** play in the app.
  - The platform players can only play files or URLs, so the app streams the
    decrypted content over HTTP on **127.0.0.1**. It's never written to disk and
    can't be reached from the network.
  - Each item gets a random one-time token URL that's revoked when the player
    closes or the vault locks.
  - Byte ranges are decrypted chunk by chunk, so seeking is instant.
  - "Choose photos & videos" imports videos from the library into Photos. Swiping
    pauses a playing video.
  - Platform settings: an Android network security config allows unencrypted
    traffic to 127.0.0.1 only, and iOS sets `NSAllowsLocalNetworking`.
  - Videos have no thumbnails yet; they show a play badge instead.

## Face ID / fingerprint unlock

- **How it's stored:** turned on in Settings (only while unlocked). The vault key is
  stored a second time in an item that the operating system only releases after a
  successful biometric check.
  - **iOS:** Keychain with `biometryCurrentSet`. Adding or removing a face or finger
    makes the item unreadable, so nobody can enroll their own finger and unlock.
  - **Android:** Keystore key with `strongBiometricOnly`, checked on every read and
    invalidated by new enrollments.
  - The device passcode can't open the vault: the vault PIN is the fallback.
- **Key check:** before a key from biometric storage is used, it's checked against a
  value encrypted with the real key, so a wrong or corrupted key never opens the
  vault.
- **Lock screen:**
  - prompts automatically once when it appears and after returning to the app,
    never again right after you cancel;
  - shows a "Use Face ID" / "Use fingerprint" button;
  - cancelling doesn't count as a wrong PIN, and a biometric unlock resets the
    wrong-PIN counter.
- **When the device's biometrics change,** the feature switches itself off and the
  lock screen explains why.
- **Cleanup:** deleting the vault, or reinstalling on iOS, also deletes the
  biometric key.

## Design

The UI follows the "customer-ready restyle" handoff (navy/blue/cyan, light and
dark, EN/DE). Everything visual lives in `lib/design/`:
- `bv_colors.dart` — colour tokens as a `ThemeExtension` (`context.bv`)
- `bv_theme.dart` — light/dark `ThemeData`
- `bv_text.dart` — type scale (system font; monospace only for values typed on
  another device)
- `bv_icons.dart` — the handoff's stroked icon set (SVG paths, drawn by `BvIcon`)
- `widgets/` — grouped card, segmented control, banner, toast, dialog, action
  sheet, switch/button rows, nav bar, empty state

Golden tests for the lock screen, vault home, settings and network drive in
light/dark × EN/DE live in `test/golden/` (`flutter test test/golden
--update-goldens` after intended visual changes).

## Develop

```bash
flutter pub get
flutter test        # 172 tests incl. 16 golden tests
flutter analyze
flutter run
```

Code layout follows the concept: `lib/features/{lock,vault,settings,network_drive}/{data,logic,ui}`
and `lib/utils` (crypto, secure store, vault storage, privacy guard).

## License

BluVault is free software: you can redistribute it and/or modify it under the
terms of the **GNU General Public License v3** (see [LICENSE](LICENSE)).

- The App Store version is published by NEURABLU AI S.L., the copyright
  holder. Buying it supports development; building the app yourself from this
  source is always possible.
- The **BluVault name and icon are not covered by the license**
  (see [TRADEMARKS.md](TRADEMARKS.md)).
- Pull requests aren't accepted yet; issues are welcome (see
  [CONTRIBUTING.md](CONTRIBUTING.md)).
- Security issues: please report privately (see [SECURITY.md](SECURITY.md)).

Copyright © 2026 NEURABLU AI S.L.

