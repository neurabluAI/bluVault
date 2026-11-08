import 'package:flutter/material.dart';

import 'app.dart';
import 'utils/crypto_service.dart';
import 'utils/privacy_guard.dart';
import 'utils/secure_store.dart';
import 'utils/vault_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = await VaultStorage.open();
  await PrivacyGuard.excludeFromBackup(storage.root);
  runApp(
    MobileVaultApp(
      store: const KeychainSecureStore(),
      storage: storage,
      crypto: CryptoService(),
    ),
  );
}
