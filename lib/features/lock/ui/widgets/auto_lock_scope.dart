import 'dart:async';

import 'package:flutter/widgets.dart';

/// Locks the vault when the app leaves the foreground or after [timeout]
/// without user activity.
///
/// Taps and scrolls count as activity automatically. Typing on the soft
/// keyboard doesn't produce pointer events, so text fields call
/// [AutoLockScope.reportActivity] on every change.
///
/// System pickers (camera, photos, files) briefly send the app to the
/// background on Android. Wrap them in [AutoLockScope.suspendWhile] so the
/// vault doesn't lock mid-import.
class AutoLockScope extends StatefulWidget {
  /// Creates the scope.
  const AutoLockScope({
    super.key,
    required this.timeout,
    required this.onLock,
    required this.child,
    this.maxSuspendedBackground = const Duration(minutes: 5),
    this.clock = DateTime.now,
  });

  /// Inactivity timeout.
  final Duration timeout;

  /// Called when the vault should lock.
  final VoidCallback onLock;

  /// The unlocked part of the app.
  final Widget child;

  /// While suspended, the vault still locks if the app stayed in the
  /// background longer than this.
  final Duration maxSuspendedBackground;

  /// Time source, replaceable in tests.
  final DateTime Function() clock;

  /// Restarts the inactivity timer of the nearest scope, if there is one.
  static void reportActivity(BuildContext context) {
    _of(context)?._restartTimer();
  }

  /// Runs [action] (e.g. a system picker) without locking when the app goes
  /// to the background meanwhile.
  static Future<T> suspendWhile<T>(
    BuildContext context,
    Future<T> Function() action,
  ) async {
    final state = _of(context);
    if (state == null) return action();
    state._suspend();
    try {
      return await action();
    } finally {
      state._resume();
    }
  }

  static _AutoLockScopeState? _of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_AutoLockMarker>()?.state;

  @override
  State<AutoLockScope> createState() => _AutoLockScopeState();
}

class _AutoLockScopeState extends State<AutoLockScope> {
  Timer? _timer;
  late final AppLifecycleListener _lifecycle;
  int _suspensions = 0;
  DateTime? _hiddenAt;
  Timer? _returnCheck;

  /// How long the app may take to come back to the foreground after a
  /// picker returns. On Android the result arrives before `onResume`.
  static const Duration _returnGrace = Duration(seconds: 2);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: _onBackground,
      onPause: _onBackground,
      onShow: _onForeground,
      onResume: _onForeground,
    );
    _restartTimer();
  }

  @override
  void didUpdateWidget(AutoLockScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.timeout != widget.timeout) _restartTimer();
  }

  void _onBackground() {
    if (_suspensions > 0) {
      _hiddenAt ??= widget.clock();
    } else {
      widget.onLock();
    }
  }

  void _onForeground() {
    _returnCheck?.cancel();
    final hiddenAt = _hiddenAt;
    _hiddenAt = null;
    if (hiddenAt != null &&
        widget.clock().difference(hiddenAt) > widget.maxSuspendedBackground) {
      widget.onLock();
    }
  }

  void _suspend() {
    _suspensions++;
    _timer?.cancel();
  }

  void _resume() {
    if (_suspensions > 0) _suspensions--;
    if (_suspensions > 0 || !mounted) return;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle == AppLifecycleState.hidden ||
        lifecycle == AppLifecycleState.paused) {
      // Lock unless the app comes back to the foreground right away (the
      // picker finished while the user was elsewhere).
      _returnCheck?.cancel();
      _returnCheck = Timer(_returnGrace, () {
        final now = WidgetsBinding.instance.lifecycleState;
        if (now != AppLifecycleState.resumed &&
            now != AppLifecycleState.inactive) {
          widget.onLock();
        }
      });
    }
    _restartTimer();
  }

  void _restartTimer() {
    _timer?.cancel();
    if (_suspensions > 0) return;
    _timer = Timer(widget.timeout, widget.onLock);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _returnCheck?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _AutoLockMarker(
      state: this,
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => _restartTimer(),
        onPointerSignal: (_) => _restartTimer(),
        child: widget.child,
      ),
    );
  }
}

class _AutoLockMarker extends InheritedWidget {
  const _AutoLockMarker({required this.state, required super.child});

  final _AutoLockScopeState state;

  @override
  bool updateShouldNotify(_AutoLockMarker oldWidget) => false;
}
