# MobileVault — Concept

> The original design document (BluVault's working title was MobileVault).
> Details may differ from the current implementation; the code is the
> reference.

A very simple Flutter app (iOS + Android) where users save data (notes, files, photos)
and sync it **directly between their phones over the local Wi-Fi**. From a laptop, the
vault can be opened **as a network drive in macOS Finder** (WebDAV), with no laptop app
needed. There is no server
and no cloud. The data is **only ever visible inside the app**: not in the gallery, the
Files app, Downloads, backups, the clipboard, notifications, the app switcher, or on
the network.

---

## 1. Core idea in one sentence

Everything is encrypted on the device before it touches disk. Devices that were paired
in person find each other on the same Wi-Fi and exchange encrypted items over a
mutually authenticated, encrypted channel. Decrypted data lives only in memory while
the vault is unlocked.

## 2. MVP scope

| In scope | Out of scope (MVP) |
|---|---|
| Create a vault on the first device | Any server, cloud, or internet sync |
| Pair a second device **in person** by scanning a QR code | Sync over the internet / different networks |
| Auto-discover paired devices on the same Wi-Fi | Sharing items with other people's vaults |
| Sync notes, files, photos between paired devices | Background sync while the app is closed |
| Unlock with PIN / biometrics, auto-lock | Folder hierarchies, tags |
| Create, view, edit, delete **text notes**; import **files / photos** | Real-time collaborative editing |
| **Network drive** (WebDAV): open the vault from Finder via ⌘K, read-only by default | Laptop app, browser UI, SMB |

## 3. Screens

1. **Welcome** – "Create new vault" or "Join an existing vault".
2. **Set PIN** – 6-digit PIN, optional biometrics; recovery phrase shown once.
3. **Pair device** – the existing device shows a QR code; the new device scans it.
   Both screens show the same 6-digit check code, which the user confirms.
4. **Lock screen** – shown on every cold start, on return from background, and after
   inactivity.
5. **Vault list** – a list of items with an add button and a sync indicator, e.g.
   "2 devices nearby · synced 1 min ago".
6. **Item view / editor** – note editor, or an in-app viewer for images and PDFs.
7. **Devices** – paired devices, last seen, "Sync now", remove/revoke a device.
8. **Settings** – auto-lock timeout, "only sync on trusted Wi-Fi networks", wipe vault.

## 4. How local Wi-Fi sync works

### 4.1 Discovery
- Each unlocked device advertises a Bonjour/mDNS service, `_mvault._tcp`, on the LAN.
- The advertised name is a **random, rotating ID**. It contains no device name, user
  name or vault name, so other people on the same Wi-Fi learn nothing useful.
- It also includes a short HMAC tag derived from the vault key. Paired devices can
  recognise each other, but nobody else can link the advertisements to one vault.

### 4.2 Pairing (one-time, in person)
1. Device A shows a QR code. It contains A's IP and port, A's public key, and a
   one-time pairing secret.
2. Device B scans the QR code and connects to A. The pairing secret authenticates the
   handshake, and both screens then show a 6-digit check code that the user confirms.
3. A sends B the **vault master key** over that encrypted channel, and both devices
   store each other's long-term public key as "trusted".

There's no server, so the key never leaves the two devices.

### 4.3 Sync session
- **Transport:** TCP, encrypted with **mutual TLS** using self-signed device
  certificates pinned at pairing. Alternatively, use the Noise protocol (`Noise_XX`)
  with static device keys. Unknown devices are rejected during the handshake.
- **Protocol:** simple length-prefixed messages.
  1. `HELLO`: device id + vault id hash.
  2. `MANIFEST`: list of `(itemId, version, deleted)`.
  3. Each side requests the items it's missing or has older versions of.
  4. `ITEM`: the **still-encrypted** blob is sent as it is stored, so there's no
     decrypt/re-encrypt step and plaintext never crosses the network, even inside
     the tunnel.
  5. `DONE`.
- **Conflicts:** each item carries a Lamport clock + device id. The highest version
  wins. If two devices edited the same item concurrently, the losing version is kept as
  a "conflict copy" so nothing is silently lost.
- **Deletes:** tombstones are kept until every paired device has acknowledged them.
- **Large files:** sent in 1 MB encrypted chunks and resumed by chunk index.

### 4.4 When sync happens
- Automatically when the app is **unlocked and in the foreground** and a paired device
  is found on the network, plus a manual "Sync now" button.
- iOS doesn't allow long-running network servers in the background, so both devices
  need the app open. The UI makes this clear: "Open MobileVault on your other device to
  sync".
- An optional "trusted networks" setting restricts sync to selected Wi-Fi SSIDs, such
  as home but not café Wi-Fi.

### 4.5 Platform requirements
| Platform | Needed |
|---|---|
| iOS | `NSLocalNetworkUsageDescription` and `NSBonjourServices = [_mvault._tcp]` in Info.plist. The local-network permission prompt appears on first discovery. |
| Android | `INTERNET`, `ACCESS_WIFI_STATE`, `CHANGE_WIFI_MULTICAST_STATE`, and a multicast lock during discovery. `NEARBY_WIFI_DEVICES` is needed on Android 13+ only if the SSID is read for trusted networks. |
| Android (network drive) | `FOREGROUND_SERVICE` + `FOREGROUND_SERVICE_DATA_SYNC` (Android 14+), and `POST_NOTIFICATIONS` for the "drive is shared" notification. |
| iOS (network drive) | Add `_webdavs._tcp` to `NSBonjourServices`. No background mode: the server only runs while the app is in the foreground. |
| Mac (client) | Nothing to install. Finder → ⌘K → `https://<phone-ip>:<port>`. |
| Networks with client isolation | Some guest or public Wi-Fi networks block device-to-device traffic. The app then shows "Devices can't see each other on this network". |

### 4.6 Network drive: open the vault in Finder (no laptop app)

The laptop doesn't need any app. The phone can share the vault as a **WebDAV network
drive**, which macOS Finder supports out of the box. Windows Explorer and Linux file
managers can connect too.

**Flow**
1. On the phone, tap **"Share as network drive"**. This works only while the vault is
   unlocked.
2. The app starts a WebDAV server on the local Wi-Fi interface and shows:
   - the address: `https://192.168.1.23:8443`
   - a one-time username and password, which last for this session only
   - the certificate fingerprint, e.g. `AB:12:…`
3. On the Mac, open Finder, press **⌘K** ("Connect to Server") and enter the address.
   On first connect, Finder warns about the self-signed certificate. You compare the
   fingerprint with the one on the phone and choose *Continue*.
4. Enter the username and password. The vault mounts as a drive called **MobileVault**.
5. When you're done, eject the drive in Finder or tap **"Stop sharing"** on the phone.
   Sharing also stops when the phone locks, after 10 minutes of inactivity (adjustable),
   or when the app leaves the foreground on iOS.

Windows uses "Map network drive" → `https://192.168.1.23:8443`. Linux file managers
use `davs://192.168.1.23:8443`.

**What the drive shows**
```
MobileVault/
  Notes/       <title>.md      ← each note as a Markdown file
  Photos/      <name>.jpg
  Files/       <original name>
```
- **Reading:** `GET` decrypts the item on the phone and **streams** it over TLS. The
  decrypted data is never written to the phone's disk.
- **Writing:** a `PUT` from the Mac is encrypted in chunks while it streams in, then
  stored as a normal vault item. Phones paired over Wi-Fi pick it up on their next sync.
- **Modes:** **read-only** by default, so you can browse, open and copy. A
  "read-write" switch adds new files, edits, renames and deletes.

**Server implementation** (`utils/webdav_server.dart`)
- Built on `shelf` over `dart:io` `HttpServer.bindSecure`, using a self-signed
  certificate the device creates once. Requests are mapped to vault items through a
  virtual file system. Nothing is a real folder on disk.
- It implements the WebDAV commands Finder needs:

| Command | Purpose |
|---|---|
| `OPTIONS` | Announce WebDAV class 1 and 2 support |
| `PROPFIND` | List folders and file details (depth 0/1) |
| `GET`, `HEAD` | Read files, with `Range` support for large files and video |
| `PUT` | Write files (read-write mode only) |
| `MKCOL` | Create folders (read-write mode only) |
| `DELETE` | Delete files (read-write mode only) |
| `MOVE`, `COPY` | Rename, move and copy (read-write mode only) |
| `LOCK`, `UNLOCK` | File locks. **Required:** without them, Finder mounts the drive read-only |
| `PROPPATCH` | Accepted but not stored, so Finder doesn't complain |

- **Finder quirks:**
  - Finder creates `.DS_Store`, `._*` (AppleDouble) and `.Spotlight-V100` files. The
    server keeps them **in memory only** for the session and never saves them to the
    vault.
  - Responses send `Cache-Control: no-store`.
- **Access control:**
  - Clients authenticate with **Basic auth over TLS** using the session credentials.
  - After 5 failed logins, the server stops and the phone shows a warning.
  - The phone shows each new device that connects (IP + client name) with a
    *Disconnect* button.
  - The server listens only on the Wi-Fi interface, never on mobile data.
- **Bonjour:** advertise `_webdavs._tcp` *only while sharing is on*, so file managers
  that browse Bonjour can find it. Finder users still connect with ⌘K.

**Keeping the phone awake**
- **iOS:** the server only runs while the app is in the foreground. While sharing is on,
  the screen stays on (`wakelock_plus`) and the app shows a full-screen "Sharing…"
  status with a big *Stop* button. If you leave the app, sharing stops after the few
  seconds iOS allows.
- **Android:** a **foreground service** with a persistent notification
  ("MobileVault drive is shared · Stop") keeps the server running when you switch apps.
  It still stops when the vault locks.

**Privacy trade-off: be explicit in the UI**

The core rule still holds: **on the phone**, the data is only ever visible inside the
app. The network drive is a **deliberate way out**. Once a file is opened or copied on
the Mac, it's a normal file *on the Mac*:
- Finder can show thumbnail previews, and Quick Look may cache them.
- Apps may keep "Recent files" lists and autosave or temp copies.
- Anything you drag out of the drive is a plain copy.

Because of that:
- Sharing is **off by default**. Turning it on shows a one-time explanation of what
  leaves the phone.
- The drive is **read-only by default**.
- Item types can be **excluded from sharing**, e.g. "never share Photos".
- Sharing sessions are **logged** in the app with time, client IP, and the files read
  or written.

The honest limit: whoever controls the Mac can keep anything you open there.

**Not chosen**
- **SMB** (`smb://`) would feel more native in Finder, but there is no SMB server for
  Dart. It would need native C code on both platforms, which is too heavy for a simple
  app.
- **A dedicated laptop app** was dropped in favour of zero-install access.
- **A browser UI** was dropped because a mounted drive is the more natural experience
  for files.

## 5. "Not visible outside the app": the protection layers

| Leak vector | Measure |
|---|---|
| **Files on disk** | Everything is stored in the app sandbox only (`getApplicationSupportDirectory`, **not** Documents/External). Contents are encrypted with AES-256-GCM, and file names are random UUIDs. |
| **Gallery / Photos** | Camera captures go straight into memory, get encrypted, and the temp file is deleted. Nothing is ever written to the gallery. Imported originals can optionally be deleted from the gallery after import. |
| **Files app / USB access** | iOS: `UIFileSharingEnabled = false` and `LSSupportsOpeningDocumentsInPlace = false`. Android: internal storage only, no `FileProvider` exports. |
| **Backups (iCloud / Google)** | Android: `android:allowBackup="false"` plus `dataExtractionRules`. iOS: set `isExcludedFromBackup` on the vault directory. Keychain items use `…ThisDeviceOnly`. Local Wi-Fi sync is the only way data leaves the device. |
| **Local network** | Data is E2E encrypted and sent as encrypted blobs inside mutual TLS/Noise. Only pinned, paired devices are accepted. mDNS advertisements are anonymous and rotate. The port is only open while the app is unlocked. |
| **App switcher / recents** | Android: `FLAG_SECURE`. iOS: show a blur/cover view on `inactive` lifecycle state. |
| **Screenshots / screen recording** | Android: blocked by `FLAG_SECURE`. iOS: cannot be blocked; detect `UIScreen.capturedDidChange` and the screenshot notification, then hide content and warn. |
| **Clipboard** | Copy is disabled in the viewer by default. If enabled, the app clears the clipboard after 30 s and marks the copy as local-only/sensitive. |
| **Share / Open-in** | No share sheet and no "open in other app". Files are rendered in-app only (images: `Image.memory`, PDFs: in-memory renderer). |
| **Notifications** | Never contain item content. |
| **Network drive** | Off by default and read-only by default. Only runs while the app is unlocked, uses TLS and one-time credentials, and listens on Wi-Fi only. Decrypted data is streamed from memory and never written to the phone's disk. See §4.6 for what this means on the Mac. |
| **Keyboard learning** | Note editor uses `enableSuggestions: false`, `autocorrect: false`, and `enableIMEPersonalizedLearning: false`. |
| **Memory after lock** | When the vault locks, the app drops the decrypted cache, closes the sync listener, and zeroes the key buffers. |

**Honest limit:** a rooted or jailbroken device, or someone filming the screen with a
second camera, can defeat all of this. The app can *detect* root/jailbreak (e.g.
`freerasp`) and warn or refuse. It cannot fully prevent these attacks.

## 6. Key management

```
PIN ──Argon2id──► KEK (key-encryption key, never stored)
                    │
                    ▼
        Vault Master Key (random 256-bit, identical on all paired devices)
        stored WRAPPED in Keychain / Android Keystore
        (flutter_secure_storage, ThisDeviceOnly / StrongBox where available)
                    │
                    ▼
        Per-item keys (random) ── encrypt ──► item ciphertext (AES-256-GCM)

Device identity key (Ed25519/X25519, per device, never leaves the device)
        └─► used for the TLS/Noise handshake; peers pin it at pairing
```

- **PIN per device:** each device has its own PIN and biometrics, but they all share
  the same vault master key.
- **Biometrics** unlock a Keychain/Keystore entry that is bound to user presence and
  holds a second wrap of the master key.
- **Revoking a device:** removing it from the Devices screen deletes its pinned key on
  every other device, so it can't sync any more. Optionally, the remaining devices
  rotate the master key and re-encrypt item keys on their next sync.
- **Recovery:** a 24-word recovery phrase is shown once at vault creation. There's no
  cloud copy, so **if every device is lost and the phrase is lost, the data is gone**.
  That is by design, and onboarding says so clearly.
- **Wrong PIN:** exponential back-off. After 10 failed attempts, the app optionally
  wipes local data.

## 7. Architecture (Flutter, Bloc)

```
lib/
  features/
    onboarding/ ui/ logic/ data/    # create / join vault, recovery phrase
    lock/       ui/ logic/ data/    # PIN, biometrics, auto-lock
    vault/      ui/ logic/ data/    # item list, editor, viewer
    devices/    ui/ logic/ data/    # pairing (QR), device list, revoke
    network_drive/ ui/ logic/ data/ # share toggle, session info, access log
    settings/   ui/ logic/ data/
  utils/
    crypto_service.dart      # AES-GCM, Argon2id, key wrapping, device keys
    secure_store.dart        # Keychain/Keystore wrapper
    vault_storage.dart       # encrypted blob files + encrypted SQLite index
    discovery_service.dart   # mDNS advertise/browse (anonymous, rotating ids)
    peer_transport.dart      # mutual-TLS/Noise socket, message framing
    sync_engine.dart         # manifest diff, Lamport clocks, tombstones, chunks
    webdav_server.dart       # WebDAV over HTTPS, virtual FS over vault items
    privacy_guard.dart       # FLAG_SECURE, blur overlay, screenshot detection
  l10n/
```

- **State:** `flutter_bloc`.
  - A global `LockCubit` gates the whole widget tree. When it is locked, only the lock
    screen is mounted, and discovery and the listener are stopped.
  - A `SyncBloc` exposes the states `idle`, `discovering`, `syncing(peer, progress)`,
    `synced(at)` and `error(networkIsolated | peerUntrusted | …)`.
- **Local index:** SQLCipher (`sqflite_sqlcipher`). It holds item id, type, encrypted
  title, Lamport version, origin device, the tombstone flag, and per-peer sync state.
- **Blobs:** `<sandbox>/vault/<uuid>.bin`. Each file holds a nonce, the ciphertext,
  and the tag, and is sent over the wire unchanged.

## 8. Suggested packages

| Need | Package |
|---|---|
| State | `flutter_bloc`, `equatable` |
| Crypto | `cryptography` (AES-GCM, Argon2id, X25519/Ed25519) |
| Key storage | `flutter_secure_storage` |
| Encrypted DB | `sqflite_sqlcipher` (or `drift` + `sqlcipher_flutter_libs`) |
| LAN discovery | `bonsoir` (mDNS/Bonjour) |
| WebDAV server | `shelf` + `dart:io` `HttpServer.bindSecure`, with WebDAV commands implemented in-house; `basic_utils` for the self-signed certificate |
| Keep awake / background | `wakelock_plus` (iOS), `flutter_foreground_task` (Android foreground service) |
| Transport | `dart:io` `SecureServerSocket` / `SecureSocket` with pinned self-signed certs. Fallback: `ServerSocket` + Noise via `cryptography`. |
| Network info | `network_info_plus` (Wi-Fi state, SSID for trusted networks) |
| Biometrics | `local_auth` |
| Screen protection (mobile) | `screen_protector` |
| Root/jailbreak check | `freerasp` (optional) |
| QR pairing | `mobile_scanner`, `qr_flutter` |
| Pickers | `file_picker`, `image_picker` (temp files deleted right after import) |

## 9. Milestones

1. **M1 – Local vault:** PIN lock, encrypted notes, auto-lock, privacy guard. No network yet.
2. **M2 – Files & photos:** import, in-memory viewer, no gallery/Files leakage.
3. **M3 – Pairing:** QR pairing, check code, device keys, master key handover.
4. **M4 – Wi-Fi sync:** mDNS discovery, secure transport, manifest diff, conflict
   copies, tombstones.
5. **M5 – Network drive:**
   - Read-only WebDAV (`PROPFIND`/`GET`/`LOCK`) over TLS with session credentials,
     tested against Finder.
   - Then the read-write mode.
   - Android foreground service and the iOS keep-awake screen.
   - Sharing access log.
6. **M6 – Polish:** chunked or resumable large files, trusted networks, device revoke
   with key rotation, "client isolation" detection.

## 10. Testing focus

- **Crypto unit tests:** round-trip, wrong key fails, tampered ciphertext fails.
- **Lock logic unit tests:** back-off, auto-lock timer, wipe after N attempts.
- **`sync_engine` unit tests:** run with an in-memory fake transport, so no real
  network is needed.
  - The manifest diff is correct.
  - Concurrent edits produce a conflict copy.
  - A delete propagates and then the tombstone is cleaned up.
  - An interrupted transfer resumes.
  - An unknown or unpaired peer is rejected.
- **Transport tests:** two `peer_transport` instances on `localhost`. A peer with an
  unpinned key fails the handshake, and captured bytes contain no plaintext.
- **Manual device checks:**
  - Two phones on the same Wi-Fi pair and sync.
  - Nothing appears in Photos, Files or Downloads.
  - The backup exclusion is active.
  - The app-switcher snapshot is blurred.
  - A guest network with client isolation shows the correct error.
- **WebDAV unit tests:** run against the in-process server with `package:http`.
  - `PROPFIND` returns correct XML.
  - Wrong credentials give 401, and the server stops after 5 failures.
  - Read-only mode rejects `PUT`/`DELETE`/`MOVE`.
  - `._*` and `.DS_Store` never reach vault storage.
  - `Range` requests return the correct bytes.
  - No plaintext file is written to disk during `GET`/`PUT`.
- **Manual Finder checks** (macOS, current and previous release):
  - ⌘K mounts the drive and the certificate fingerprint matches the phone.
  - Opening, copying and Quick Look work.
  - In read-write mode: drag-in, rename and delete work.
  - Locking the phone or backgrounding the app on iOS unmounts the drive cleanly.
  - Windows "Map network drive" works too.

## Later

- Optional relay or internet sync for devices on different networks. It would still
  be E2E encrypted, with the relay only seeing blobs.
- Direct sync without a router via Wi-Fi Direct (Android) / Multipeer (iOS). This is
  platform-specific and needs native code.
- Sharing single items with another person's vault (public-key encryption per recipient).
- Decoy PIN that opens an empty vault.
