import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../design/bv_colors.dart';
import '../../../design/bv_text.dart';
import '../../../design/widgets/bv_app_icon.dart';
import '../../../design/widgets/bv_banner.dart';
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
  int _errorSignal = 0;
  int _clearSignal = 0;

  Future<void> _onPin(String pin) async {
    if (_firstPin == null) {
      setState(() {
        if (PinRules.isTooSimple(pin)) {
          _error = _SetupError.tooSimple;
          _errorSignal++;
        } else {
          _error = null;
          _firstPin = pin;
          _clearSignal++;
        }
      });
      return;
    }
    if (pin != _firstPin) {
      setState(() {
        _firstPin = null;
        _error = _SetupError.mismatch;
        _errorSignal++;
      });
      return;
    }
    setState(() => _creating = true);
    await context.read<LockCubit>().setUp(pin);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (_creating) return const _CreatingVault();
    return Scaffold(
      body: PinEntry(
        title: _firstPin == null ? l10n.setupTitle : l10n.setupConfirmTitle,
        message: switch (_error) {
          _SetupError.tooSimple => l10n.setupTooSimple,
          _SetupError.mismatch => l10n.setupMismatch,
          null => null,
        },
        hint: l10n.setupNoRecoveryHint,
        notice: widget.wipedAfterFailures
            ? BvBanner(kind: BvBannerKind.notice, text: l10n.setupWipedNotice)
            : null,
        errorSignal: _errorSignal,
        clearSignal: _clearSignal,
        onCompleted: _onPin,
      ),
    );
  }
}

class _CreatingVault extends StatelessWidget {
  const _CreatingVault();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const BvAppIcon(size: 88),
          const SizedBox(height: 28),
          SizedBox.square(
            dimension: 26,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: context.bv.secure,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            AppLocalizations.of(context).setupCreating,
            style: BvText.rowTitle(context),
          ),
        ],
      ),
    ),
  );
}
