import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../logic/lock_cubit.dart';
import '../logic/lock_state.dart';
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

  @override
  void initState() {
    super.initState();
    // Refresh once per second so the lockout countdown and the keypad
    // re-enable on time.
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      final state = context.read<LockCubit>().state;
      if (state is LockLocked && state.lockedUntil != null) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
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
