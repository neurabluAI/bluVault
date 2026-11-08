import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../logic/network_drive_cubit.dart';
import '../../webdav/vault_drive.dart';
import 'credential_row.dart';

/// Shown while the drive is shared: how to connect, options and activity.
class SharingView extends StatelessWidget {
  /// Creates the view for [state].
  const SharingView({super.key, required this.state});

  /// The sharing session.
  final DriveSharing state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cubit = context.read<NetworkDriveCubit>();
    final time = DateFormat.Hms(
      Localizations.localeOf(context).toLanguageTag(),
    );
    final folderLabels = {
      DriveFolder.notes: l10n.tabNotes,
      DriveFolder.photos: l10n.tabPhotos,
      DriveFolder.files: l10n.tabFiles,
    };

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.driveConnectHint),
                CredentialRow(label: '', value: state.url, large: true),
                CredentialRow(
                  label: l10n.driveUsername,
                  value: state.credentials.username,
                ),
                CredentialRow(
                  label: l10n.drivePassword,
                  value: state.credentials.password,
                  large: true,
                ),
                CredentialRow(
                  label: l10n.driveFingerprint,
                  value: state.fingerprint,
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.driveCertificateHint,
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                Text(l10n.driveOtherSystems, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        ListTile(
          leading: const Icon(Icons.info_outline),
          title: Text(l10n.driveKeepOpen, style: theme.textTheme.bodySmall),
        ),
        SwitchListTile(
          title: Text(l10n.driveAllowChanges),
          subtitle: Text(l10n.driveAllowChangesHint),
          value: !state.readOnly,
          onChanged: (allow) => cubit.setReadOnly(readOnly: !allow),
        ),
        const Divider(),
        ListTile(title: Text(l10n.driveSharedFolders)),
        for (final folder in DriveFolder.values)
          SwitchListTile(
            dense: true,
            title: Text(folderLabels[folder]!),
            subtitle: Text('/${folder.label}'),
            value: !state.excluded.contains(folder),
            onChanged: (shared) =>
                cubit.setFolderShared(folder, shared: shared),
          ),
        const Divider(),
        ListTile(title: Text(l10n.driveDevices)),
        if (state.clients.isEmpty)
          ListTile(dense: true, title: Text(l10n.driveNoDevices)),
        for (final client in state.clients)
          ListTile(
            dense: true,
            leading: const Icon(Icons.computer_outlined),
            title: Text(client.address),
            subtitle: Text(l10n.driveLastSeen(time.format(client.lastSeen))),
            trailing: TextButton(
              onPressed: () => cubit.blockClient(client.address),
              child: Text(l10n.driveBlock),
            ),
          ),
        if (state.blocked.isNotEmpty) ...[
          const Divider(),
          ListTile(title: Text(l10n.driveBlockedDevices)),
          for (final blocked in state.blocked)
            ListTile(
              dense: true,
              leading: Icon(
                Icons.block,
                color: blocked.guessedPasswords
                    ? theme.colorScheme.error
                    : null,
              ),
              title: Text(blocked.address),
              subtitle: Text(
                blocked.guessedPasswords
                    ? l10n.driveBlockedGuessing
                    : l10n.driveBlockedByYou,
              ),
              trailing: TextButton(
                onPressed: () => cubit.unblockClient(blocked.address),
                child: Text(l10n.driveUnblock),
              ),
            ),
        ],
        if (state.log.isNotEmpty) ...[
          const Divider(),
          ListTile(title: Text(l10n.driveActivity)),
          for (final entry in state.log.take(30))
            ListTile(
              dense: true,
              title: Text(
                entry.path,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                '${time.format(entry.time)} · ${entry.client} · '
                '${entry.method} ${entry.status}',
              ),
            ),
        ],
        const SizedBox(height: 88),
      ],
    );
  }
}
