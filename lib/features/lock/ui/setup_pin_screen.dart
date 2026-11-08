import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../logic/lock_cubit.dart';
import '../logic/pin_rules.dart';
import 'widgets/pin_pad.dart';

enum _SetupError { tooSimple, mismatch }

/// First-run screen: choose and confirm a PIN, then create the vault.
class SetupPinScreen extends StatefulWidget {
  /// Creates the screen. [wipedAfterFailures] shows why the vault is new.
  const SetupPinScreen({super.key, this.wipedAfterFailures = false});

  /// The previous vault was deleted after too many wrong PINs.
  final bool wipedAfterFailures;

  @override
  State<SetupPinScreen> createState() => _SetupPinScreenState();
}

class _SetupPinScreenState extends State<SetupPinScreen> {
  String? _firstPin;
  _SetupError? _error;
  bool _creating = false;
  int _padGeneration = 0;

  Future<void> _onPin(String pin) async {
    if (_firstPin == null) {
      setState(() {
        _padGeneration++;
        if (PinRules.isTooSimple(pin)) {
          _error = _SetupError.tooSimple;
        } else {
          _error = null;
          _firstPin = pin;
        }
      });
      return;
    }
    if (pin != _firstPin) {
      setState(() {
        _padGeneration++;
        _firstPin = null;
        _error = _SetupError.mismatch;
      });
      return;
    }
    setState(() => _creating = true);
    await context.read<LockCubit>().setUp(pin);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final message = switch (_error) {
      _SetupError.tooSimple => l10n.setupTooSimple,
      _SetupError.mismatch => l10n.setupMismatch,
      null => null,
    };

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Icon(
                  Icons.lock_outline,
                  size: 48,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 16),
                if (widget.wipedAfterFailures) ...[
                  Text(
                    l10n.setupWipedNotice,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                  const SizedBox(height: 16),
                ],
                Text(
                  _creating
                      ? l10n.setupCreating
                      : _firstPin == null
                      ? l10n.setupTitle
                      : l10n.setupConfirmTitle,
                  style: theme.textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 48,
                  child: message == null
                      ? null
                      : Text(
                          message,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                ),
                if (_creating)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: CircularProgressIndicator(),
                  )
                else
                  PinPad(key: ValueKey(_padGeneration), onCompleted: _onPin),
                const SizedBox(height: 24),
                Text(
                  l10n.setupNoRecoveryHint,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
