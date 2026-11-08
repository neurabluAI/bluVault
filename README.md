# MobileVault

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

## Develop

```bash
flutter pub get
flutter test        # 79 tests: crypto, storage, lock, notes, files, auto-lock, app flows
flutter analyze
flutter run
```

Code layout follows the concept: `lib/features/{lock,vault,settings}/{data,logic,ui}`
and `lib/utils` (crypto, secure store, vault storage, privacy guard).
