import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../design/bv_colors.dart';
import '../../../design/bv_layout.dart';
import '../../../design/bv_icons.dart';
import '../../../design/bv_text.dart';
import '../../../design/widgets/bv_app_icon.dart';
import '../../../design/widgets/bv_banner.dart';
import '../../../design/widgets/bv_dialog.dart';
import '../../../design/widgets/bv_nav_bar.dart';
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
      final ok = await showBvConfirm(
        context,
        title: l10n.driveWarningTitle,
        body: l10n.driveWarningBody,
        actionLabel: l10n.driveContinue,
        destructive: false,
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
        DriveStopReason.idle => l10n.driveStoppedIdle,
        DriveStopReason.failed => l10n.driveStoppedFailed,
        null => null,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.bv;
    return BlocConsumer<NetworkDriveCubit, NetworkDriveState>(
      listener: (context, state) {
        _setWakelock(on: state is DriveSharing);
        // Requests from the computer count as activity for auto-lock.
        if (state is DriveSharing) AutoLockScope.reportActivity(context);
      },
      builder: (context, state) => Scaffold(
        appBar: BvNavBar(
          title: l10n.driveTitle,
          actions: [
            if (state is DriveSharing)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: c.success,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      l10n.driveSharingStatus,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: c.text,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        body: switch (state) {
          DriveSharing() => SharingView(state: state),
          DriveStarting() => Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox.square(
                    dimension: 30,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: c.secure,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    l10n.driveStartingTitle,
                    textAlign: TextAlign.center,
                    style: BvText.rowTitle(context).copyWith(fontSize: 18),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.driveStartingHint,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: c.muted),
                  ),
                ],
              ),
            ),
          ),
          DriveOff(:final reason) => Column(
            children: [
              Expanded(
                child: ListView(
                  padding: BvLayout.horizontal(
                    context,
                    BvLayout.readable,
                    min: 24,
                  ).copyWith(top: 12, bottom: 16),
                  children: [
                    const _DriveIllustration(),
                    const SizedBox(height: 22),
                    Text(
                      l10n.driveIntroTitle,
                      textAlign: TextAlign.center,
                      style: BvText.title(context, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 10),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 330),
                        child: Text(
                          l10n.driveIntroBody,
                          textAlign: TextAlign.center,
                          style: BvText.callout(context, color: c.muted),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    BvBanner(
                      kind: BvBannerKind.info,
                      text: l10n.driveIntroPrivacy,
                    ),
                    if (_stopMessage(l10n, reason) case final message?) ...[
                      const SizedBox(height: 12),
                      BvBanner(
                        kind: BvBannerKind.error,
                        outlined: true,
                        text: message,
                      ),
                    ],
                  ],
                ),
              ),
              SafeArea(
                top: false,
                minimum: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: BvLayout.horizontal(
                    context,
                    BvLayout.readable,
                  ).copyWith(top: 4, bottom: 4),
                  child: FilledButton(
                    onPressed: _start,
                    child: Text(l10n.driveStart),
                  ),
                ),
              ),
            ],
          ),
        },
      ),
    );
  }
}

/// App icon — dashed cyan line — computer tile.
class _DriveIllustration extends StatelessWidget {
  const _DriveIllustration();

  @override
  Widget build(BuildContext context) {
    final c = context.bv;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const BvAppIcon(size: 76),
        SizedBox(
          width: 54,
          child: CustomPaint(
            size: const Size(54, 2),
            painter: _DashPainter(c.secure),
          ),
        ),
        Container(
          width: 96,
          height: 66,
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c.border),
          ),
          alignment: Alignment.center,
          child: BvIcon(BvIcons.drive, size: 34, color: c.primaryText),
        ),
      ],
    );
  }
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var x = 3.0; x < size.width - 2; x += 8) {
      canvas.drawLine(Offset(x, 1), Offset(x + 3, 1), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}
