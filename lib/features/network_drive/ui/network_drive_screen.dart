import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../lock/ui/widgets/auto_lock_scope.dart';
import '../../settings/data/settings_repository.dart';
import '../logic/network_drive_cubit.dart';
import 'widgets/sharing_view.dart';

/// Shares the vault as a WebDAV drive while this screen is open.
///
/// Leaving the screen stops sharing. The screen stays on while sharing,
/// because iOS stops the server as soon as the app goes to the background.
class NetworkDriveScreen extends StatefulWidget {
  /// Creates the screen.
  const NetworkDriveScreen({super.key});

  @override
  State<NetworkDriveScreen> createState() => _NetworkDriveScreenState();
}

class _NetworkDriveScreenState extends State<NetworkDriveScreen> {
  late final NetworkDriveCubit _drive;

  @override
  void initState() {
    super.initState();
    _drive = context.read<NetworkDriveCubit>();
  }

  @override
  void dispose() {
    _setWakelock(on: false);
    _drive.stop();
    super.dispose();
  }

  static void _setWakelock({required bool on}) {
    (on ? WakelockPlus.enable() : WakelockPlus.disable()).catchError((_) {});
  }

  Future<void> _start() async {
    final settings = context.read<SettingsRepository>();
    if (!await settings.driveWarningSeen()) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.driveWarningTitle),
          content: Text(l10n.driveWarningBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.driveContinue),
            ),
          ],
        ),
      );
      if (ok != true) return;
      await settings.setDriveWarningSeen();
    }
    await _drive.start();
  }

  String? _stopMessage(AppLocalizations l10n, DriveStopReason? reason) =>
      switch (reason) {
        DriveStopReason.noWifi => l10n.driveStoppedNoWifi,
        DriveStopReason.portUnavailable => l10n.driveStoppedPort,
        DriveStopReason.tooManyFailedLogins => l10n.driveStoppedFailedLogins,
        DriveStopReason.idle => l10n.driveStoppedIdle,
        DriveStopReason.failed => l10n.driveStoppedFailed,
        null => null,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return BlocConsumer<NetworkDriveCubit, NetworkDriveState>(
      listener: (context, state) {
        _setWakelock(on: state is DriveSharing);
        // Requests from the computer count as activity for auto-lock.
        if (state is DriveSharing) AutoLockScope.reportActivity(context);
      },
      builder: (context, state) => Scaffold(
        appBar: AppBar(title: Text(l10n.driveTitle)),
        floatingActionButton: state is DriveSharing
            ? FloatingActionButton.extended(
                onPressed: _drive.stop,
                icon: const Icon(Icons.stop_circle_outlined),
                label: Text(l10n.driveStop),
              )
            : null,
        body: switch (state) {
          DriveSharing() => SharingView(state: state),
          DriveStarting() => Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(l10n.driveStarting, textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
          DriveOff(:final reason) => ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Icon(
                Icons.lan_outlined,
                size: 56,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                l10n.driveIntroTitle,
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(l10n.driveIntroBody, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              Text(
                l10n.driveWarningBody,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
              if (_stopMessage(l10n, reason) case final message?) ...[
                const SizedBox(height: 16),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _start,
                icon: const Icon(Icons.play_arrow),
                label: Text(l10n.driveStart),
              ),
            ],
          ),
        },
      ),
    );
  }
}
