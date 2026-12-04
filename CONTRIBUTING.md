# Contributing to BluVault

Thanks for helping make BluVault better!

> **Pull requests aren't accepted yet.** The contributor agreement is still
> being finalised. Until then, please open an
> [issue](https://github.com/neurabluAI/bluVault/issues) for bugs, ideas and
> questions — they're very welcome. Pull requests will be closed without
> review for now.

## Before you start

- **Security problems:** please don't open an issue — see
  [SECURITY.md](SECURITY.md).
- **Bigger changes:** open an issue first so we can agree on the approach.
- **Contributor License Agreement (once pull requests open):** on your first
  pull request, a bot will ask you to sign the [CLA](CLA.md) by posting a
  comment. You keep the copyright
  to your work; the CLA lets us ship your contribution in the App Store
  version, whose terms differ from the GPL.

## Development

```bash
flutter pub get
flutter analyze      # must report no issues
flutter test         # all tests must pass
flutter run
```

See [README.md](README.md) for the architecture and
[CONCEPT.md](CONCEPT.md) for the design and security goals.

## Guidelines

- Keep changes focused; one topic per pull request.
- Add or update tests for every behaviour change. Security-relevant code
  (crypto, keys, storage, network drive) needs tests for the failure cases
  too (wrong key, tampered data, locked vault).
- Never write decrypted data to disk, logs, the clipboard or anywhere outside
  the app's memory.
- No analytics, tracking, ads or network calls to third parties.
- Every user-facing text goes into `lib/l10n/app_en.arb` **and**
  `lib/l10n/app_de.arb`.
- Follow the existing structure: `lib/features/<feature>/{data,logic,ui}`.

## License

By contributing, you agree that your contributions are licensed as described
in the [CLA](CLA.md) and published under the [GPLv3](LICENSE). The BluVault
name and icon are not covered by the license — see
[TRADEMARKS.md](TRADEMARKS.md).
