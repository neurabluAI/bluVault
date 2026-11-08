import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:flutter/services.dart';

/// Bridge to the native privacy features in `AppDelegate.swift` and
/// `MainActivity.kt`.
///
/// Native side, always active:
/// - Android: `FLAG_SECURE` blocks screenshots, screen recording and the
///   preview in the recent-apps screen.
/// - iOS: a cover view hides the content in the app switcher and while the
///   screen is being recorded or mirrored.
///
/// Dart side (this class): backup exclusion and screenshot notifications.
class PrivacyGuard {
  PrivacyGuard._();

  static const MethodChannel _channel = MethodChannel('mobilevault/privacy');
  static final StreamController<void> _screenshots =
      StreamController<void>.broadcast();
  static bool _listening = false;

  /// Fires when the user takes a screenshot. iOS only, because iOS can't
  /// block screenshots; Android blocks them instead.
  static Stream<void> get screenshotTaken {
    if (!_listening) {
      _listening = true;
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'screenshotTaken') _screenshots.add(null);
      });
    }
    return _screenshots.stream;
  }

  /// Excludes [directory] from iCloud and Finder backups (iOS).
  ///
  /// Android backups are disabled in `AndroidManifest.xml` instead.
  static Future<void> excludeFromBackup(Directory directory) async {
    if (!Platform.isIOS) return;
    try {
      await _channel.invokeMethod<void>('excludeFromBackup', directory.path);
    } on PlatformException catch (e) {
      developer.log('Backup exclusion failed: ${e.code}', name: 'privacy');
    }
  }
}
