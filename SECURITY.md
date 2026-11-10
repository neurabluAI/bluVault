# Security policy

bluVault exists to keep data safe, so security reports are our highest
priority.

## Reporting a vulnerability

**Please do not open a public issue for security problems.**

Report privately via GitHub: open the **Security** tab of this repository and
choose **"Report a vulnerability"**. Please include:

- what an attacker can achieve (e.g. read vault content, bypass the PIN,
  reach the network drive without the session password),
- steps to reproduce, and the app version and device/OS,
- any proof of concept.

We aim to acknowledge reports within 3 working days and to keep you updated
until the issue is fixed. Once a fix is released, we're happy to credit you,
unless you prefer to stay anonymous.

## Scope

In scope:

- the encryption and key handling (`lib/utils/crypto_service.dart`,
  `lib/features/lock/`),
- vault storage (`lib/utils/vault_storage.dart`,
  `lib/features/vault/data/`),
- the network drive (`lib/features/network_drive/`) and the local media
  server (`lib/features/vault/data/media_server.dart`),
- data leaking outside the app (backups, screenshots, clipboard, temporary
  files, caches).

Known limits, not considered vulnerabilities on their own (see
[CONCEPT.md](CONCEPT.md)):

- a rooted/jailbroken or otherwise compromised device,
- someone filming the screen, or a compromised computer the user connects to
  the network drive,
- iOS cannot block screenshots (the app warns instead).

## Supported versions

Only the latest release in the App Store / on `main` receives security
fixes.
