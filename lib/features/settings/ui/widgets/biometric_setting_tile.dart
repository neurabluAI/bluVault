import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../../lock/data/biometric_unlock.dart';
import '../../../lock/logic/lock_cubit.dart';
import '../../../lock/ui/widgets/biometric_labels.dart';

/// "Unlock with Face ID / fingerprint" switch. Hidden when the device has
/// no enrolled biometrics.
class BiometricSettingTile extends StatefulWidget {
  /// Creates the tile.
  const BiometricSettingTile({super.key});

  @override
  State<BiometricSettingTile> createState() => _BiometricSettingTileState();
}

class _BiometricSettingTileState extends State<BiometricSettingTile> {
  BiometricKind _kind = BiometricKind.none;
  bool _enabled = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final status = await context.read<LockCubit>().biometricStatus();
    if (!mounted) return;
    setState(() {
      _kind = status.kind;
      _enabled = status.enabled;
    });
  }

  Future<void> _toggle(bool enabled) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = AppLocalizations.of(context).settingsBiometricFailed;
    setState(() => _busy = true);
    var ok = false;
    try {
      ok = await context.read<LockCubit>().setBiometricsEnabled(
        enabled: enabled,
      );
    } on Object {
      ok = false;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok && enabled) {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_kind == BiometricKind.none) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return SwitchListTile(
      secondary: Icon(biometricIcon(_kind)),
      title: Text(biometricSettingLabel(l10n, _kind)),
      subtitle: Text(l10n.settingsBiometricHint),
      value: _enabled,
      onChanged: _busy ? null : _toggle,
    );
  }
}
