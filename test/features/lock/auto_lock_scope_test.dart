import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobilevault/features/lock/ui/widgets/auto_lock_scope.dart';

void main() {
  late int locks;

  Widget scope({Widget? child}) => MaterialApp(
    home: AutoLockScope(
      timeout: const Duration(minutes: 1),
      onLock: () => locks++,
      child: child ?? const Scaffold(body: SizedBox.expand()),
    ),
  );

  setUp(() => locks = 0);

  testWidgets('locks after the inactivity timeout', (tester) async {
    await tester.pumpWidget(scope());
    await tester.pump(const Duration(seconds: 59));
    expect(locks, 0);
    await tester.pump(const Duration(seconds: 2));
    expect(locks, 1);
  });

  testWidgets('a tap restarts the timer', (tester) async {
    await tester.pumpWidget(scope());
    await tester.pump(const Duration(seconds: 50));
    await tester.tapAt(const Offset(100, 100));
    await tester.pump(const Duration(seconds: 50));
    expect(locks, 0);
    await tester.pump(const Duration(seconds: 11));
    expect(locks, 1);
  });

  testWidgets('reportActivity restarts the timer (typing)', (tester) async {
    await tester.pumpWidget(
      scope(
        child: Scaffold(
          body: Builder(
            builder: (context) => TextField(
              onChanged: (_) => AutoLockScope.reportActivity(context),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 50));
    await tester.enterText(find.byType(TextField), 'abc');
    await tester.pump(const Duration(seconds: 50));
    expect(locks, 0);
  });

  testWidgets('leaving the app locks immediately', (tester) async {
    await tester.pumpWidget(scope());
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    expect(locks, greaterThanOrEqualTo(1));
  });

  group('suspendWhile (system pickers)', () {
    late BuildContext scopeContext;
    late DateTime now;

    Widget suspendable() => MaterialApp(
      home: AutoLockScope(
        timeout: const Duration(minutes: 1),
        onLock: () => locks++,
        clock: () => now,
        child: Builder(
          builder: (context) {
            scopeContext = context;
            return const SizedBox.expand();
          },
        ),
      ),
    );

    setUp(() => now = DateTime(2026));

    testWidgets('going to the background during a picker does not lock', (
      tester,
    ) async {
      await tester.pumpWidget(suspendable());
      final picker = Completer<void>();
      final done = AutoLockScope.suspendWhile(
        scopeContext,
        () => picker.future,
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(minutes: 2)); // no inactivity lock
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      picker.complete();
      await done;
      await tester.pump(const Duration(seconds: 3));
      expect(locks, 0);
      await tester.pump(const Duration(minutes: 1, seconds: 1));
      expect(locks, 1); // the inactivity timer runs again afterwards
    });

    testWidgets('a result arriving just before resume does not lock', (
      tester,
    ) async {
      await tester.pumpWidget(suspendable());
      final picker = Completer<void>();
      final done = AutoLockScope.suspendWhile(
        scopeContext,
        () => picker.future,
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      picker.complete(); // Android: onActivityResult before onResume
      await done;
      await tester.pump(const Duration(milliseconds: 500));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(seconds: 3));
      expect(locks, 0);
    });

    testWidgets('staying away longer than the limit locks on return', (
      tester,
    ) async {
      await tester.pumpWidget(suspendable());
      final picker = Completer<void>();
      final done = AutoLockScope.suspendWhile(
        scopeContext,
        () => picker.future,
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      now = now.add(const Duration(minutes: 6));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      expect(locks, 1);
      picker.complete();
      await done;
    });

    testWidgets('a picker finishing while the app stays away locks', (
      tester,
    ) async {
      await tester.pumpWidget(suspendable());
      final picker = Completer<void>();
      final done = AutoLockScope.suspendWhile(
        scopeContext,
        () => picker.future,
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      picker.complete();
      await done;
      await tester.pump(const Duration(seconds: 3));
      expect(locks, 1);
    });
  });
}
