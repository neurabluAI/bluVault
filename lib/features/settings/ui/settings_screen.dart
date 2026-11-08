import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../lock/logic/lock_cubit.dart';
import '../data/settings_repository.dart';
import '../logic/settings_cubit.dart';
import 'widgets/biometric_setting_tile.dart';

/// Auto-lock, brute-force protection and vault deletion.
class SettingsScreen extends StatelessWidget {
  /// Creates the screen.
  const SettingsScreen({super.key});

  Future<void> _confirmDeleteVault(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final lock = context.read<LockCubit>();
    final settings = context.read<SettingsCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.settingsDeleteVault),
        content: Text(l10n.settingsDeleteVaultConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await lock.wipe();
    await settings.load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: BlocBuilder<SettingsCubit, SettingsState>(
        builder: (context, state) => ListView(
          children: [
            ListTile(
              title: Text(l10n.settingsAutoLock),
              subtitle: Text(l10n.settingsAutoLockHint),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SegmentedButton<int>(
                segments: [
                  for (final minutes in SettingsRepository.autoLockChoices)
                    ButtonSegment(
                      value: minutes,
                      label: Text(l10n.settingsAutoLockMinutes(minutes)),
                    ),
                ],
                selected: {state.autoLockTimeout.inMinutes},
                onSelectionChanged: (selection) => context
                    .read<SettingsCubit>()
                    .setAutoLockTimeout(Duration(minutes: selection.first)),
              ),
            ),
            const SizedBox(height: 16),
            const BiometricSettingTile(),
            SwitchListTile(
              title: Text(l10n.settingsWipeOnFailures),
              subtitle: Text(l10n.settingsWipeOnFailuresHint),
              value: state.wipeOnFailures,
              onChanged: (enabled) => context
                  .read<SettingsCubit>()
                  .setWipeOnFailures(enabled: enabled),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.lock_outline),
              title: Text(l10n.lockNow),
              onTap: context.read<LockCubit>().lock,
            ),
            ListTile(
              leading: Icon(
                Icons.delete_forever_outlined,
                color: theme.colorScheme.error,
              ),
              title: Text(
                l10n.settingsDeleteVault,
                style: TextStyle(color: theme.colorScheme.error),
              ),
              onTap: () => _confirmDeleteVault(context),
            ),
          ],
        ),
      ),
    );
  }
}
