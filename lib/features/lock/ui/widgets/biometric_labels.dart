import 'package:flutter/material.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../data/biometric_unlock.dart';

/// Icon for a [BiometricKind].
IconData biometricIcon(BiometricKind kind) => switch (kind) {
  BiometricKind.face => Icons.face_retouching_natural,
  BiometricKind.fingerprint => Icons.fingerprint,
  _ => Icons.verified_user_outlined,
};

/// "Use Face ID" / "Use fingerprint" button label.
String biometricUseLabel(AppLocalizations l10n, BiometricKind kind) =>
    switch (kind) {
      BiometricKind.face => l10n.biometricUseFace,
      BiometricKind.fingerprint => l10n.biometricUseFingerprint,
      _ => l10n.biometricUseOther,
    };

/// "Unlock with Face ID" / "Unlock with fingerprint" settings label.
String biometricSettingLabel(AppLocalizations l10n, BiometricKind kind) =>
    switch (kind) {
      BiometricKind.face => l10n.settingsBiometricFace,
      BiometricKind.fingerprint => l10n.settingsBiometricFingerprint,
      _ => l10n.settingsBiometricOther,
    };

/// Prompt texts for the system dialog.
BiometricPromptTexts biometricPromptTexts(AppLocalizations l10n) =>
    BiometricPromptTexts(
      title: l10n.biometricPromptTitle,
      cancel: l10n.biometricPromptCancel,
    );
