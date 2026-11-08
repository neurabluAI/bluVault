import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: BlocBuilder<LockCubit, VaultLockState>(
              builder: (context, state) {
                if (state is! LockLocked) return const SizedBox.shrink();
                final remaining = state.lockedUntil?.difference(
                  DateTime.now().toUtc(),
                );
                final lockedOut =
                    remaining != null && remaining > Duration.zero;

                final messages = <String>[
                  if (lockedOut) l10n.unlockLockedOut(_format(remaining)),
                  if (!lockedOut && state.lastAttemptFailed)
                    l10n.unlockWrongPin,
                  if (state.lastAttemptFailed &&
                      state.attemptsBeforeWipe != null)
                    l10n.unlockAttemptsLeft(state.attemptsBeforeWipe!),
                ];
                final biometric = state.biometricKind;

                return Column(
                  children: [
                    Icon(
                      Icons.lock_outline,
                      size: 48,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      state.verifying ? l10n.unlockChecking : l10n.unlockTitle,
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    if (state.biometricInvalidated)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          l10n.biometricInvalidated,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ),
                    SizedBox(
                      height: 48,
                      child: Text(
                        messages.join('\n'),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ),
                    PinPad(
                      // A new key after each attempt clears the dots.
                      key: ValueKey(state.failedAttempts),
                      enabled: !state.verifying && !lockedOut,
                      onCompleted: context.read<LockCubit>().unlock,
                    ),
                    if (biometric != BiometricKind.none) ...[
                      const SizedBox(height: 16),
                      TextButton.icon(
                        onPressed: state.verifying ? null : _promptBiometrics,
                        icon: Icon(biometricIcon(biometric)),
                        label: Text(biometricUseLabel(l10n, biometric)),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
