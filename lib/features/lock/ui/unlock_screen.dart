import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../design/bv_colors.dart';
import '../../../design/bv_icons.dart';
import '../../../design/widgets/bv_banner.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/biometric_unlock.dart';
import '../logic/lock_cubit.dart';
import '../logic/lock_state.dart';
import 'widgets/biometric_labels.dart';
import 'widgets/pin_pad.dart';

/// Lock screen: enter the PIN to open the vault.
class UnlockScreen extends StatefulWidget {
  /// Creates the screen.
  const UnlockScreen({super.key});

  @override
  State<UnlockScreen> createState() => _UnlockScreenState();
}

class _UnlockScreenState extends State<UnlockScreen> {
  Timer? _ticker;
  late final AppLifecycleListener _lifecycle;

  /// Prompt for Face ID / fingerprint automatically once per appearance of
  /// the lock screen (and again after returning from the background), but
  /// never again right after the user cancelled it.
  bool _autoPromptPending = true;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () => _autoPromptPending = true,
      onResume: _maybeAutoPrompt,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeAutoPrompt());
    // Refresh once per second so the lockout countdown and the keypad
    // re-enable on time.
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      final state = context.read<LockCubit>().state;
      if (state is LockLocked && state.lockedUntil != null) setState(() {});
    });
  }

  void _maybeAutoPrompt() {
    if (!mounted || !_autoPromptPending) return;
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    final state = context.read<LockCubit>().state;
    if (state is! LockLocked || state.biometricKind == BiometricKind.none) {
      return;
    }
    _autoPromptPending = false;
    _promptBiometrics();
  }

  void _promptBiometrics() {
    context.read<LockCubit>().unlockWithBiometrics(
      biometricPromptTexts(AppLocalizations.of(context)),
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  static String _format(Duration d) {
    final minutes = d.inMinutes;
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.bv;

    return Scaffold(
      body: BlocBuilder<LockCubit, VaultLockState>(
        builder: (context, state) {
          if (state is! LockLocked) return const SizedBox.shrink();
          final remaining = state.lockedUntil?.difference(
            DateTime.now().toUtc(),
          );
          final lockedOut = remaining != null && remaining > Duration.zero;
          final biometric = state.biometricKind;

          final String? message;
          if (state.verifying) {
            message = l10n.unlockChecking;
          } else if (lockedOut) {
            message = l10n.unlockLockedOut(_format(remaining));
          } else if (state.lastAttemptFailed) {
            message = [
              l10n.unlockWrongPin,
              if (state.attemptsBeforeWipe != null)
                l10n.unlockAttemptsLeft(state.attemptsBeforeWipe!),
            ].join(' ');
          } else {
            message = null;
          }

          return PinEntry(
            title: l10n.unlockTitle,
            message: message,
            messageIsError: !state.verifying,
            notice: state.biometricInvalidated
                ? BvBanner(
                    kind: BvBannerKind.notice,
                    text: l10n.biometricInvalidated,
                  )
                : null,
            enabled: !state.verifying && !lockedOut,
            // Shake and clear after every wrong PIN.
            errorSignal: state.failedAttempts,
            footer: biometric != BiometricKind.none && !lockedOut
                ? TextButton.icon(
                    onPressed: state.verifying ? null : _promptBiometrics,
                    icon: BvIcon(
                      biometric == BiometricKind.fingerprint
                          ? BvIcons.fingerprint
                          : BvIcons.face,
                      size: 22,
                      color: c.primaryText,
                    ),
                    label: Text(biometricUseLabel(l10n, biometric)),
                  )
                : null,
            onCompleted: context.read<LockCubit>().unlock,
          );
        },
      ),
    );
  }
}
