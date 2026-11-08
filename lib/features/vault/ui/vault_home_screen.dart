import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../lock/logic/lock_cubit.dart';
import '../../network_drive/ui/network_drive_screen.dart';
import '../../settings/ui/settings_screen.dart';
import '../logic/vault_cubit.dart';
import 'widgets/add_item_sheet.dart';
import '../data/vault_item.dart';
import 'widgets/section_content.dart';

/// The unlocked vault: notes, photos and files in three tabs.
class VaultHomeScreen extends StatelessWidget {
  /// Creates the screen.
  const VaultHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DefaultTabController(
      length: 3,
      child: BlocListener<VaultCubit, VaultState>(
        listenWhen: (a, b) =>
            b.failedImports > 0 && a.failedImports != b.failedImports,
        listener: (context, state) => ScaffoldMessenger.of(context)
            .showSnackBar(
              SnackBar(content: Text(l10n.importFailed(state.failedImports))),
            ),
        child: Scaffold(
          appBar: AppBar(
            title: Text(l10n.notesTitle),
            actions: [
              IconButton(
                tooltip: l10n.driveOpen,
                icon: const Icon(Icons.lan_outlined),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const NetworkDriveScreen(),
                  ),
                ),
              ),
              IconButton(
                tooltip: l10n.lockNow,
                icon: const Icon(Icons.lock_outline),
                onPressed: context.read<LockCubit>().lock,
              ),
              IconButton(
                tooltip: l10n.settingsTitle,
                icon: const Icon(Icons.settings_outlined),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SettingsScreen(),
                  ),
                ),
              ),
            ],
            bottom: TabBar(
              tabs: [
                Tab(text: l10n.tabNotes),
                Tab(text: l10n.tabPhotos),
                Tab(text: l10n.tabFiles),
              ],
            ),
          ),
          floatingActionButton: Builder(
            // Below the DefaultTabController: adds to the visible tab.
            builder: (context) => FloatingActionButton(
              tooltip: l10n.addNote,
              onPressed: () => showAddItemSheet(
                context,
                section:
                    VaultSection.values[DefaultTabController.of(context).index],
              ),
              child: const Icon(Icons.add),
            ),
          ),
          body: BlocBuilder<VaultCubit, VaultState>(
            buildWhen: (a, b) =>
                a.status != b.status ||
                a.importing != b.importing ||
                a.unreadable != b.unreadable,
            builder: (context, state) {
              if (state.status == VaultStatus.loading) {
                return const Center(child: CircularProgressIndicator());
              }
              return Column(
                children: [
                  if (state.importing > 0) ...[
                    const LinearProgressIndicator(),
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.lock_clock_outlined),
                      title: Text(l10n.importing(state.importing)),
                    ),
                  ],
                  if (state.unreadable > 0)
                    ListTile(
                      leading: Icon(
                        Icons.warning_amber,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      title: Text(l10n.notesUnreadable(state.unreadable)),
                    ),
                  const Expanded(
                    child: TabBarView(
                      children: [
                        SectionContent(section: VaultSection.notes),
                        SectionContent(section: VaultSection.photos),
                        SectionContent(section: VaultSection.files),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
