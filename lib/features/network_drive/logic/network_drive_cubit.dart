import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../vault/logic/vault_cubit.dart';
import '../data/drive_credentials.dart';
import '../data/network_address.dart';
import '../data/tls_identity.dart';
import '../webdav/vault_drive.dart';
import '../webdav/webdav_server.dart';

/// Why sharing stopped or couldn't start.
enum DriveStopReason {
  /// The phone isn't on a Wi-Fi network.
  noWifi,

  /// No port could be opened.
  portUnavailable,

  /// Nothing was accessed for [NetworkDriveCubit.idleTimeout].
  idle,

  /// Something else went wrong.
  failed,
}

/// A device that accessed the drive.
class DriveClient extends Equatable {
  /// Creates a client.
  const DriveClient({required this.address, required this.lastSeen});

  /// IP address.
  final String address;

  /// Time of the latest request.
  final DateTime lastSeen;

  @override
  List<Object?> get props => [address, lastSeen];
}

/// A device that may not access the drive any more.
class BlockedClient extends Equatable {
  /// Creates the entry.
  const BlockedClient({required this.address, required this.guessedPasswords});

  /// IP address.
  final String address;

  /// Blocked automatically for trying too many passwords (`true`), or by
  /// the user (`false`).
  final bool guessedPasswords;

  @override
  List<Object?> get props => [address, guessedPasswords];
}

/// State of the network drive.
sealed class NetworkDriveState extends Equatable {
  const NetworkDriveState();

  @override
  List<Object?> get props => [];
}

/// Not sharing.
final class DriveOff extends NetworkDriveState {
  /// Creates the state. [reason] says why the last session ended, if it
  /// didn't end normally.
  const DriveOff({this.reason});

  /// Why sharing stopped, or `null` after a normal stop.
  final DriveStopReason? reason;

  @override
  List<Object?> get props => [reason];
}

/// Preparing certificate and server.
final class DriveStarting extends NetworkDriveState {
  /// Creates the state.
  const DriveStarting();
}

/// The drive is shared.
final class DriveSharing extends NetworkDriveState {
  /// Creates the state.
  const DriveSharing({
    required this.url,
    required this.credentials,
    required this.fingerprint,
    required this.readOnly,
    required this.excluded,
    this.clients = const [],
    this.blocked = const [],
    this.log = const [],
    this.lastActivity,
  });

  /// Address to enter in Finder, e.g. `https://192.168.1.23:8443`.
  final String url;

  /// Session login.
  final DriveCredentials credentials;

  /// Certificate fingerprint to compare in Finder.
  final String fingerprint;

  /// Whether the Mac can only read.
  final bool readOnly;

  /// Folders that are not shared.
  final Set<DriveFolder> excluded;

  /// Devices that accessed the drive, most recent first.
  final List<DriveClient> clients;

  /// Devices that are refused.
  final List<BlockedClient> blocked;

  /// Recent requests, newest first.
  final List<AccessLogEntry> log;

  /// Time of the latest request.
  final DateTime? lastActivity;

  /// Returns a copy with the given fields replaced.
  DriveSharing copyWith({
    bool? readOnly,
    Set<DriveFolder>? excluded,
    List<DriveClient>? clients,
    List<BlockedClient>? blocked,
    List<AccessLogEntry>? log,
    DateTime? lastActivity,
  }) => DriveSharing(
    url: url,
    credentials: credentials,
    fingerprint: fingerprint,
    readOnly: readOnly ?? this.readOnly,
    excluded: excluded ?? this.excluded,
    clients: clients ?? this.clients,
    blocked: blocked ?? this.blocked,
    log: log ?? this.log,
    lastActivity: lastActivity ?? this.lastActivity,
  );

  @override
  List<Object?> get props => [
    url,
    credentials.password,
    fingerprint,
    readOnly,
    excluded,
    clients,
    blocked,
    log,
    lastActivity,
  ];
}

/// Starts and stops the WebDAV network drive.
///
/// It lives under the unlocked part of the widget tree, so locking the vault
/// closes it and stops the server.
class NetworkDriveCubit extends Cubit<NetworkDriveState> {
  /// Creates the cubit.
  NetworkDriveCubit({
    required this._vault,
    required this._identities,
    Future<InternetAddress?> Function()? findAddress,
    this.preferredPort = 8443,
    this.idleTimeout = const Duration(minutes: 10),
    DateTime Function()? clock,
  }) : _findAddress = findAddress ?? findWifiAddress,
       _clock = clock ?? DateTime.now,
       super(const DriveOff());

  final VaultCubit _vault;
  final TlsIdentityStore _identities;
  final Future<InternetAddress?> Function() _findAddress;
  final DateTime Function() _clock;

  /// First port to try; the next few are tried if it's taken.
  final int preferredPort;

  /// Sharing stops after this long without any request.
  final Duration idleTimeout;

  static const int _maxLogEntries = 100;

  WebDavServer? _server;
  VaultDrive? _drive;
  Timer? _idleTimer;

  /// Starts sharing. [readOnly] is the initial mode.
  Future<void> start({bool readOnly = true}) async {
    if (state is! DriveOff) return;
    _emit(const DriveStarting());
    try {
      final address = await _findAddress();
      if (address == null) {
        _emit(const DriveOff(reason: DriveStopReason.noWifi));
        return;
      }
      final identity = await _identities.loadOrCreate();
      final credentials = DriveCredentials.random();
      final drive = VaultDrive(_vault);
      final server = WebDavServer(
        drive: drive,
        username: credentials.username,
        password: credentials.password,
        readOnly: readOnly,
        onAccess: _onAccess,
        onRequest: _onRequest,
        // Request lines (no credentials or content) in debug builds only.
        onDebug: kDebugMode ? (line) => debugPrint('[webdav] $line') : null,
        onClientBlocked: (client) =>
            _addBlocked(client, guessedPasswords: true),
      );
      final port = await _bind(server, address, identity);
      if (port == null) {
        _emit(const DriveOff(reason: DriveStopReason.portUnavailable));
        return;
      }
      if (isClosed) {
        await server.stop();
        return;
      }
      _server = server;
      _drive = drive;
      _restartIdleTimer();
      final host = address.type == InternetAddressType.IPv6
          ? '[${address.address}]'
          : address.address;
      _emit(
        DriveSharing(
          url: 'https://$host:$port',
          credentials: credentials,
          fingerprint: identity.fingerprint,
          readOnly: readOnly,
          excluded: drive.excluded,
        ),
      );
    } on Object catch (e, stack) {
      developer.log('Start failed', name: 'drive', error: e, stackTrace: stack);
      await _server?.stop();
      _server = null;
      _emit(const DriveOff(reason: DriveStopReason.failed));
    }
  }

  Future<int?> _bind(
    WebDavServer server,
    InternetAddress address,
    TlsIdentity identity,
  ) async {
    final ports = preferredPort == 0
        ? [0]
        : [for (var p = preferredPort; p < preferredPort + 8; p++) p, 0];
    for (final port in ports) {
      try {
        await server.start(address, port, identity.toSecurityContext());
        return server.port;
      } on SocketException {
        continue;
      }
    }
    return null;
  }

  /// Stops sharing. [reason] is shown to the user if given.
  Future<void> stop({DriveStopReason? reason}) async {
    _idleTimer?.cancel();
    final server = _server;
    _server = null;
    _drive = null;
    await server?.stop();
    _emit(DriveOff(reason: reason));
  }

  /// Switches between read-only and read-write. Clients see the change
  /// after reconnecting.
  void setReadOnly({required bool readOnly}) {
    final current = state;
    if (current is! DriveSharing) return;
    _server?.readOnly = readOnly;
    _emit(current.copyWith(readOnly: readOnly));
  }

  /// Shares or hides [folder].
  void setFolderShared(DriveFolder folder, {required bool shared}) {
    final current = state;
    final drive = _drive;
    if (current is! DriveSharing || drive == null) return;
    if (shared) {
      drive.excluded.remove(folder);
    } else {
      drive.excluded.add(folder);
    }
    _emit(current.copyWith(excluded: {...drive.excluded}));
  }

  /// Refuses all further requests from the client at [address].
  void blockClient(String address) {
    _server?.blockedClients.add(address);
    _addBlocked(address, guessedPasswords: false);
  }

  /// Lets a blocked device connect again.
  void unblockClient(String address) {
    final current = state;
    if (current is! DriveSharing) return;
    _server?.unblock(address);
    _emit(
      current.copyWith(
        blocked: current.blocked.where((b) => b.address != address).toList(),
      ),
    );
  }

  void _addBlocked(String address, {required bool guessedPasswords}) {
    final current = state;
    if (current is! DriveSharing) return;
    _emit(
      current.copyWith(
        clients: current.clients.where((c) => c.address != address).toList(),
        blocked: [
          BlockedClient(address: address, guessedPasswords: guessedPasswords),
          ...current.blocked.where((b) => b.address != address),
        ],
      ),
    );
  }

  void _onAccess(AccessLogEntry entry) {
    final current = state;
    if (current is! DriveSharing) return;
    _restartIdleTimer();
    final now = _clock();
    final clients = [
      DriveClient(address: entry.client, lastSeen: now),
      ...current.clients.where((c) => c.address != entry.client),
    ];
    _emit(
      current.copyWith(
        clients: clients,
        log: [entry, ...current.log.take(_maxLogEntries - 1)],
        lastActivity: now,
      ),
    );
  }

  /// Any authenticated request (also Finder's frequent listings) counts as
  /// activity. The state is updated at most every 20 s.
  void _onRequest() {
    _restartIdleTimer();
    final current = state;
    if (current is! DriveSharing) return;
    final now = _clock();
    final last = current.lastActivity;
    if (last == null || now.difference(last) > const Duration(seconds: 20)) {
      _emit(current.copyWith(lastActivity: now));
    }
  }

  void _restartIdleTimer() {
    _idleTimer?.cancel();
    _idleTimer = Timer(
      idleTimeout,
      () => unawaited(stop(reason: DriveStopReason.idle)),
    );
  }

  void _emit(NetworkDriveState next) {
    if (!isClosed) emit(next);
  }

  @override
  Future<void> close() async {
    _idleTimer?.cancel();
    await _server?.stop();
    _server = null;
    return super.close();
  }
}
