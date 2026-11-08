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
}
