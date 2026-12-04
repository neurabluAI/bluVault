import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../design/bv_colors.dart';
import '../../../design/bv_layout.dart';
import '../../../design/bv_icons.dart';
import '../../../design/bv_text.dart';
import '../../../design/widgets/bv_dialog.dart';
import '../../../design/widgets/bv_group.dart';
import '../../../design/widgets/bv_nav_bar.dart';
import '../../../design/widgets/bv_rows.dart';
import '../../../design/widgets/bv_segmented.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../legal/data/legal_document.dart';
import '../../legal/ui/legal_document_screen.dart';
import '../../lock/logic/lock_cubit.dart';
import '../data/settings_repository.dart';
import '../logic/settings_cubit.dart';
import 'widgets/biometric_setting_tile.dart';

/// The public source code repository.
final Uri sourceCodeUrl = Uri.parse('https://github.com/neurabluAI/bluVault');

/// Locking, security, about, and deleting the vault.
class SettingsScreen extends StatelessWidget {
  /// Creates the screen.
  const SettingsScreen({super.key});

  Future<void> _confirmDeleteVault(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final lock = context.read<LockCubit>();
    final settings = context.read<SettingsCubit>();
    final confirmed = await showBvConfirm(
      context,
      title: l10n.settingsDeleteVault,
      body: l10n.settingsDeleteVaultConfirm,
      actionLabel: l10n.delete,
    );
    if (!confirmed) return;
    await lock.wipe();
    await settings.load();
  }

  static void _open(BuildContext context, Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.bv;
    final chevron = BvIcon(BvIcons.chevron, size: 18, color: c.muted);
    return Scaffold(
      appBar: BvNavBar(title: l10n.settingsTitle),
      body: BlocBuilder<SettingsCubit, SettingsState>(
        builder: (context, state) => ListView(
          padding: BvLayout.horizontal(
            context,
            BvLayout.readable,
          ).copyWith(bottom: 24 + MediaQuery.paddingOf(context).bottom),
          children: [
            BvSectionHeader(l10n.settingsSectionLocking),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.settingsAutoLock, style: BvText.rowTitle(context)),
                  const SizedBox(height: 10),
                  BvSegmented(
                    trackRadius: 10,
                    segmentRadius: 7,
                    labels: [
                      for (final m in SettingsRepository.autoLockChoices)
                        l10n.settingsAutoLockMinutes(m),
                    ],
                    selected: SettingsRepository.autoLockChoices.indexOf(
                      state.autoLockTimeout.inMinutes,
                    ),
                    onSelected: (i) =>
                        context.read<SettingsCubit>().setAutoLockTimeout(
                          Duration(
                            minutes: SettingsRepository.autoLockChoices[i],
                          ),
                        ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.settingsAutoLockHint,
                    style: BvText.footnote(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            BvGroup(
              children: [
                BvButtonRow(
                  icon: BvIcons.lock,
                  label: l10n.lockNow,
                  onTap: context.read<LockCubit>().lock,
                ),
              ],
            ),
            BvSectionHeader(l10n.settingsSectionSecurity),
            const SecuritySettingsGroup(),
            BvSectionHeader(l10n.settingsSectionAbout),
            BvGroup(
              children: [
                BvButtonRow(
                  icon: BvIcons.file,
                  label: l10n.settingsOpenSource,
                  trailing: chevron,
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: l10n.appTitle,
                    applicationLegalese: 'GPLv3 · © 2026 NEURABLU AI S.L.',
                  ),
                ),
                BvButtonRow(
                  icon: BvIcons.code,
                  label: l10n.settingsSourceCode,
                  trailing: chevron,
                  onTap: () => launchUrl(
                    sourceCodeUrl,
                    mode: LaunchMode.externalApplication,
                  ),
                ),
                BvButtonRow(
                  icon: BvIcons.shield,
                  label: l10n.settingsPrivacyPolicy,
                  trailing: chevron,
                  onTap: () => _open(
                    context,
                    const LegalDocumentScreen(document: LegalDocument.privacy),
                  ),
                ),
                BvButtonRow(
                  icon: BvIcons.info,
                  label: l10n.settingsLegalInfo,
                  trailing: chevron,
                  onTap: () => _open(
                    context,
                    const LegalDocumentScreen(document: LegalDocument.imprint),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            BvGroup(
              children: [
                BvButtonRow(
                  icon: BvIcons.trash,
                  label: l10n.settingsDeleteVault,
                  destructive: true,
                  onTap: () => _confirmDeleteVault(context),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              l10n.settingsMadeBy,
              textAlign: TextAlign.center,
              style: BvText.footnote(context).copyWith(fontSize: 12.5),
            ),
          ],
        ),
      ),
    );
  }
}
