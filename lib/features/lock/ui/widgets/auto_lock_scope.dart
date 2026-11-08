import 'dart:async';

import 'package:flutter/widgets.dart';

/// Locks the vault when the app leaves the foreground or after [timeout]
/// without user activity.
///
/// Taps and scrolls count as activity automatically. Typing on the soft
/// keyboard doesn't produce pointer events, so text fields call
/// [AutoLockScope.reportActivity] on every change.
class AutoLockScope extends StatefulWidget {
  /// Creates the scope.
  const AutoLockScope({
    super.key,
    required this.timeout,
    required this.onLock,
    required this.child,
  });

  /// Inactivity timeout.
  final Duration timeout;

  /// Called when the vault should lock.
  final VoidCallback onLock;

  /// The unlocked part of the app.
  final Widget child;

  /// Restarts the inactivity timer of the nearest scope, if there is one.
  static void reportActivity(BuildContext context) {
    context
        .getInheritedWidgetOfExactType<_AutoLockMarker>()
        ?.state
        ._restartTimer();
  }

  @override
  State<AutoLockScope> createState() => _AutoLockScopeState();
}

class _AutoLockScopeState extends State<AutoLockScope> {
  Timer? _timer;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: widget.onLock,
      onPause: widget.onLock,
    );
    _restartTimer();
  }

  @override
  void didUpdateWidget(AutoLockScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.timeout != widget.timeout) _restartTimer();
  }

  void _restartTimer() {
    _timer?.cancel();
    _timer = Timer(widget.timeout, widget.onLock);
  }

  @override
  void dispose() {
    _timer?.cancel();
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
