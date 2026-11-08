import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/settings_repository.dart';

/// Current user settings.
class SettingsState extends Equatable {
  /// Creates the state.
  const SettingsState({
    this.autoLockTimeout = const Duration(
      minutes: SettingsRepository.defaultAutoLockMinutes,
    ),
    this.wipeOnFailures = false,
  });

  /// Lock after this much inactivity.
  final Duration autoLockTimeout;

  /// Delete the vault after too many wrong PINs.
  final bool wipeOnFailures;

  @override
  List<Object?> get props => [autoLockTimeout, wipeOnFailures];
}

/// Loads and changes user settings.
class SettingsCubit extends Cubit<SettingsState> {
  /// Creates the cubit.
  SettingsCubit(this._repository) : super(const SettingsState());

  final SettingsRepository _repository;

  /// Loads the stored settings.
  Future<void> load() async {
    emit(
      SettingsState(
        autoLockTimeout: await _repository.autoLockTimeout(),
        wipeOnFailures: await _repository.wipeOnFailures(),
      ),
    );
  }

  /// Changes the inactivity timeout.
  Future<void> setAutoLockTimeout(Duration timeout) async {
    await _repository.setAutoLockTimeout(timeout);
    await load();
  }

  /// Turns deleting the vault after too many wrong PINs on or off.
  Future<void> setWipeOnFailures({required bool enabled}) async {
    await _repository.setWipeOnFailures(enabled: enabled);
    await load();
  }
}
