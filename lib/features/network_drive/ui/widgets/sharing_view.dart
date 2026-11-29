import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../design/bv_colors.dart';
import '../../../../design/bv_layout.dart';
import '../../../../design/bv_text.dart';
import '../../../../design/widgets/bv_banner.dart';
import '../../../../design/widgets/bv_group.dart';
import '../../../../design/widgets/bv_rows.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../logic/network_drive_cubit.dart';
import '../../webdav/vault_drive.dart';
import '../../webdav/webdav_server.dart';
import 'credential_row.dart';

/// Shown while the drive is shared: credential card, options, devices,
/// activity, and a pinned "Stop sharing" button.
class SharingView extends StatelessWidget {
  /// Creates the view for [state].
  const SharingView({super.key, required this.state});

  /// The sharing session.
  final DriveSharing state;

  /// "AB:CD:EF:12:…" → 4-byte blocks separated by spaces, so it wraps
  /// between blocks.
  static String groupFingerprint(String fingerprint) {
    final bytes = fingerprint.split(':');
    final groups = <String>[];
    for (var i = 0; i < bytes.length; i += 4) {
      groups.add(bytes.sublist(i, (i + 4).clamp(0, bytes.length)).join(':'));
    }
    return groups.join(' ');
  }

  static String _action(AppLocalizations l10n, AccessLogEntry entry) {
    if (entry.status == 401) return l10n.driveActRejected;
    return switch (entry.method) {
      'GET' => l10n.driveActOpened,
      'PUT' => l10n.driveActSaved,
      'DELETE' => l10n.driveActDeleted,
      'MOVE' => l10n.driveActMoved,
      _ => entry.method,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.bv;
    final cubit = context.read<NetworkDriveCubit>();
    final time = DateFormat.Hms(
      Localizations.localeOf(context).toLanguageTag(),
    );
    final folderLabels = {
      DriveFolder.notes: l10n.tabNotes,
      DriveFolder.photos: l10n.tabPhotos,
      DriveFolder.files: l10n.tabFiles,
    };
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: BvLayout.horizontal(
              context,
              BvLayout.readable,
            ).copyWith(top: 4, bottom: 16),
            children: [
              // 1. Credential card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: c.secure),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.driveConnectHint,
                      style: BvText.callout(context)
                          .copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 12),
                    CredentialRow(label: l10n.driveAddress, value: state.url),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 24,
                      runSpacing: 12,
                      children: [
                        CredentialRow(
                          label: l10n.driveUsername,
                          value: state.credentials.username,
                        ),
                        CredentialRow(
                          label: l10n.driveOneTimePassword,
                          value: state.credentials.password,
                          wrap: false,
                          style: BvText.mono(
                            context,
                            23,
                            color: c.secure,
                            spacing: .03,
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Divider(height: 1, color: c.border),
                    ),
                    CredentialRow(
                      label: l10n.driveFingerprint,
                      value: groupFingerprint(state.fingerprint),
                      style: BvText.mono(
                        context,
                        12.5,
                        weight: FontWeight.w400,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l10n.driveCertificateHint,
                      style: BvText.footnote(context),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.driveOtherSystems,
                      style: BvText.footnote(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // 2. Notice
              BvBanner(kind: BvBannerKind.notice, text: l10n.driveKeepOpen),
              const SizedBox(height: 12),
              // 3. Allow changes
              BvGroup(
                children: [
                  BvSwitchRow(
                    title: l10n.driveAllowChanges,
                    subtitle:
                        '${state.readOnly ? l10n.driveReadOnly : l10n.driveReadWrite} · '
                        '${l10n.driveAllowChangesHint}',
                    value: !state.readOnly,
                    onChanged: (allow) => cubit.setReadOnly(readOnly: !allow),
                  ),
                ],
              ),
              // 4. Shared folders
              BvSectionHeader(l10n.driveSharedFolders),
              BvGroup(
                children: [
                  for (final folder in DriveFolder.values)
                    BvSwitchRow(
                      title: folderLabels[folder]!,
                      value: !state.excluded.contains(folder),
                      onChanged: (shared) =>
                          cubit.setFolderShared(folder, shared: shared),
                    ),
                ],
              ),
              // 5. Connected devices
              BvSectionHeader(l10n.driveDevices),
              BvGroup(
                children: [
                  if (state.clients.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text(
                        l10n.driveNoDevices,
                        style: BvText.callout(context, color: c.muted),
                      ),
                    ),
                  for (final client in state.clients)
                    _DeviceRow(
                      address: client.address,
                      detail: l10n.driveLastSeen(time.format(client.lastSeen)),
                      action: BvPillButton(
                        label: l10n.driveBlock,
                        destructive: true,
                        onPressed: () => cubit.blockClient(client.address),
                      ),
                    ),
                ],
              ),
              // 6. Blocked devices
              if (state.blocked.isNotEmpty) ...[
                BvSectionHeader(l10n.driveBlockedDevices),
                BvGroup(
                  children: [
                    for (final blocked in state.blocked)
                      _DeviceRow(
                        address: blocked.address,
                        detail: blocked.guessedPasswords
                            ? l10n.driveBlockedGuessing
                            : l10n.driveBlockedByYou,
                        action: BvPillButton(
                          label: l10n.driveUnblock,
                          onPressed: () => cubit.unblockClient(blocked.address),
                        ),
                      ),
                  ],
                ),
              ],
              // 7. Activity
              if (state.log.isNotEmpty) ...[
                BvSectionHeader(l10n.driveActivity),
                BvGroup(
                  children: [
                    for (final entry in state.log.take(30))
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: time.format(entry.time),
                                    style: BvText.mono(
                                      context,
                                      13,
                                      weight: FontWeight.w400,
                                      color: c.muted,
                                    ),
                                  ),
                                  const TextSpan(text: '  ·  '),
                                  TextSpan(
                                    text: entry.client,
                                    style: BvText.mono(context, 13),
                                  ),
                                  const TextSpan(text: '  ·  '),
                                  TextSpan(text: _action(l10n, entry)),
                                ],
                              ),
                              style: TextStyle(fontSize: 13, color: c.text),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              entry.path,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: BvText.footnote(context),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
        // 8. Pinned footer
        DecoratedBox(
          decoration: BoxDecoration(
            color: c.bg,
            border: Border(top: BorderSide(color: c.border)),
          ),
          child: SafeArea(
            top: false,
            minimum: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: BvLayout.horizontal(
                context,
                BvLayout.readable,
              ).copyWith(top: 12),
              child: FilledButton(
                onPressed: cubit.stop,
                style: FilledButton.styleFrom(
                  backgroundColor: c.danger,
                  foregroundColor: c.onDangerButton,
                ),
                child: Text(l10n.driveStop),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DeviceRow extends StatelessWidget {
  const _DeviceRow({
    required this.address,
    required this.detail,
    required this.action,
  });

  final String address;
  final String detail;
  final Widget action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(address, style: BvText.mono(context, 15)),
              const SizedBox(height: 2),
              Text(detail, style: BvText.footnote(context)),
            ],
          ),
        ),
        const SizedBox(width: 8),
        action,
      ],
    ),
  );
}
