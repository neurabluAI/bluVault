import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../design/bv_icons.dart';
import '../../../design/bv_layout.dart';
import '../../../design/bv_text.dart';
import '../../../design/widgets/bv_banner.dart';
import '../../../design/widgets/bv_nav_bar.dart';
import '../../../design/widgets/bv_segmented.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../lock/logic/lock_cubit.dart';
import '../../network_drive/ui/network_drive_screen.dart';
import '../../settings/ui/settings_screen.dart';
import '../data/vault_item.dart';
import '../logic/vault_cubit.dart';
import 'widgets/add_item_sheet.dart';
import 'widgets/section_content.dart';

/// The unlocked vault: large title, Notes · Photos · Files.
class VaultHomeScreen extends StatefulWidget {
  /// Creates the screen.
  const VaultHomeScreen({super.key, this.initialSection = VaultSection.notes});

  /// Tab shown first.
  final VaultSection initialSection;

  @override
  State<VaultHomeScreen> createState() => _VaultHomeScreenState();
}

class _VaultHomeScreenState extends State<VaultHomeScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs =
      TabController(
        length: 3,
        vsync: this,
        initialIndex: widget.initialSection.index,
      )..addListener(() {
        if (mounted) setState(() {});
      });

  /// Counts the user dismissed, so a banner reappears only for new problems.
  int _dismissedUnreadable = 0;
  int _dismissedFailed = 0;

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _push(Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(right: 4, bottom: 6),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Color.fromRGBO(0, 30, 94, .35),
                offset: Offset(0, 8),
                blurRadius: 20,
              ),
            ],
          ),
          child: FloatingActionButton(
            tooltip: l10n.addSheetTitle,
            onPressed: () => showAddItemSheet(
              context,
              section: VaultSection.values[_tabs.index],
            ),
            child: const BvIcon(BvIcons.plus, size: 28, color: Colors.white),
          ),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<VaultCubit, VaultState>(
          buildWhen: (a, b) =>
              a.status != b.status ||
              a.importing != b.importing ||
              a.unreadable != b.unreadable ||
              a.failedImports != b.failedImports,
          builder: (context, state) {
            final banners = <Widget>[
              if (state.importing > 0)
                BvBanner(
                  kind: BvBannerKind.progress,
                  text: l10n.importing(state.importing),
                ),
              if (state.unreadable > 0 &&
                  state.unreadable != _dismissedUnreadable)
                BvBanner(
                  kind: BvBannerKind.warning,
                  text: l10n.notesUnreadable(state.unreadable),
                  onDismiss: () =>
                      setState(() => _dismissedUnreadable = state.unreadable),
                ),
              if (state.failedImports > 0 &&
                  state.failedImports != _dismissedFailed)
                BvBanner(
                  kind: BvBannerKind.error,
                  text: l10n.importFailed(state.failedImports),
                  onDismiss: () =>
                      setState(() => _dismissedFailed = state.failedImports),
                ),
            ];
            return Column(
              children: [
                BvMaxWidth(
                  maxWidth: BvLayout.content + 32,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 8, 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.appTitle,
                            style: BvText.largeTitle(context),
                          ),
                        ),
                        BvIconButton(
                          icon: BvIcons.drive,
                          tooltip: l10n.driveOpen,
                          onPressed: () => _push(const NetworkDriveScreen()),
                        ),
                        BvIconButton(
                          icon: BvIcons.lock,
                          tooltip: l10n.lockNow,
                          onPressed: context.read<LockCubit>().lock,
                        ),
                        BvIconButton(
                          icon: BvIcons.sliders,
                          tooltip: l10n.settingsTitle,
                          onPressed: () => _push(const SettingsScreen()),
                        ),
                      ],
                    ),
                  ),
                ),
                BvMaxWidth(
                  maxWidth: BvLayout.content + 32,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
                    child: BvSegmented(
                      labels: [l10n.tabNotes, l10n.tabPhotos, l10n.tabFiles],
                      selected: _tabs.index,
                      onSelected: _tabs.animateTo,
                    ),
                  ),
                ),
                for (final banner in banners)
                  BvMaxWidth(
                    maxWidth: BvLayout.content + 32,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                      child: banner,
                    ),
                  ),
                Expanded(
                  child: state.status == VaultStatus.loading
                      ? const Center(child: CircularProgressIndicator())
                      : TabBarView(
                          controller: _tabs,
                          children: const [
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
    );
  }
}
