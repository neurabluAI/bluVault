import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../design/widgets/bv_group.dart';
import '../../../../design/widgets/bv_rows.dart';
import '../../../../design/widgets/bv_toast.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../lock/data/biometric_unlock.dart';
import '../../../lock/logic/lock_cubit.dart';
import '../../../lock/ui/widgets/biometric_labels.dart';
import '../../logic/settings_cubit.dart';

/// The "Security" card: Face ID / fingerprint unlock (only on devices with
/// enrolled biometrics) and "Delete vault after 10 wrong PINs".
class SecuritySettingsGroup extends StatefulWidget {
  /// Creates the card.
  const SecuritySettingsGroup({super.key});

  @override
  State<SecuritySettingsGroup> createState() => _SecuritySettingsGroupState();
}

class _SecuritySettingsGroupState extends State<SecuritySettingsGroup> {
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
      showBvToastOn(messenger, failed, kind: BvToastKind.warning);
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final wipe = context.select((SettingsCubit c) => c.state.wipeOnFailures);
    return BvGroup(
      children: [
        if (_kind != BiometricKind.none)
          BvSwitchRow(
            title: biometricSettingLabel(l10n, _kind),
            subtitle: l10n.settingsBiometricHint,
            value: _enabled,
            onChanged: _busy ? null : _toggle,
          ),
        BvSwitchRow(
          title: l10n.settingsWipeOnFailures,
          subtitle: l10n.settingsWipeOnFailuresHint,
          value: wipe,
          onChanged: (enabled) =>
              context.read<SettingsCubit>().setWipeOnFailures(enabled: enabled),
        ),
      ],
    );
  }
}
