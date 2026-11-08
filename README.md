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

## Develop

```bash
flutter pub get
flutter test        # 61 tests: crypto, storage, lock logic, notes, auto-lock, full app flow
flutter analyze
flutter run
```

Code layout follows the concept: `lib/features/{lock,vault,settings}/{data,logic,ui}`
and `lib/utils` (crypto, secure store, vault storage, privacy guard).
