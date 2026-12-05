import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quick_keep/auth_view.dart';
import 'package:quick_keep/sync_logic.dart';

void main() {
  group('syncNudgeDue', () {
    const now = 1000000;
    bool due({
      bool signedIn = false,
      bool available = true,
      int items = 5,
      int dismissed = 0,
      int until = 0,
    }) =>
        syncNudgeDue(
            signedIn: signedIn,
            available: available,
            items: items,
            dismissed: dismissed,
            untilMs: until,
            nowMs: now);

    test('shows after the 5th item for a signed-out user', () {
      expect(due(items: 4), isFalse);
      expect(due(items: 5), isTrue);
    });
    test('never for a signed-in user or without the server', () {
      expect(due(signedIn: true), isFalse);
      expect(due(available: false), isFalse);
    });
    test('waits until the snooze ends, stops after 3 dismissals', () {
      expect(due(dismissed: 1, until: now + 1), isFalse);
      expect(due(dismissed: 1, until: now), isTrue);
      expect(due(dismissed: 2, until: 0), isTrue);
      expect(due(dismissed: 3, until: 0), isFalse);
    });
  });

  group('AuthView welcome mode', () {
    Widget wrap(Widget w) => MaterialApp(home: w);

    testWidgets('hides email form behind a link and shows Later',
        (t) async {
      var skipped = false;
      await t.pumpWidget(wrap(AuthView(
        welcome: true,
        onLang: () {},
        onDone: () {},
        onSkip: () => skipped = true,
      )));
      expect(find.text('المتابعة بحساب جوجل'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      await t.tap(find.text('الدخول بالبريد الإلكتروني'));
      await t.pump();
      expect(find.byType(TextField), findsNWidgets(2));
      await t.ensureVisible(find.text('لاحقاً'));
      await t.tap(find.text('لاحقاً'));
      expect(skipped, isTrue);
    });

    testWidgets('normal mode keeps the email form visible', (t) async {
      await t.pumpWidget(wrap(AuthView(
        onLang: () {},
        onDone: () {},
        onSkip: () {},
      )));
      expect(find.byType(TextField), findsNWidgets(2));
      expect(find.text('المتابعة بدون حساب'), findsOneWidget);
    });
  });
}
