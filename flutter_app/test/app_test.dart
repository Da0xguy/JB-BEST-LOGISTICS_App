import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jb_best_logistics_mobile/app/router.dart';
import 'package:jb_best_logistics_mobile/app/theme/app_theme.dart';
import 'package:jb_best_logistics_mobile/main.dart';
import 'package:jb_best_logistics_mobile/services/api_client.dart';
import 'package:jb_best_logistics_mobile/services/demo_server.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:go_router/go_router.dart';

late ProviderContainer container;

GoRouter get router => container.read(routerProvider);

Future<void> open(WidgetTester tester,
    {Size size = const Size(390, 844), double textScale = 1}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  container = ProviderContainer(overrides: [
    apiClientProvider.overrideWithValue(
        ApiClient(demo: DemoServer(delay: Duration.zero))),
  ]);
  addTearDown(container.dispose);
  await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const JbBestLogisticsApp()));
  await settle(tester);
}

/// Pages poll and pulse forever, so pump a fixed time instead of settling.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await settle(tester);
  await tester.tap(finder);
  await settle(tester);
}

Future<void> fill(WidgetTester tester, String label, String value) async {
  final field = find.descendant(
      of: find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.label == label),
      matching: find.byType(TextFormField));
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
  await tester.pump();
}

Future<void> signIn(WidgetTester tester, String email) async {
  router.go('/login');
  await settle(tester);
  await fill(tester, 'Email', email);
  await fill(tester, 'Password', 'sample-password');
  await tap(tester, find.text('Sign in'));
}

void main() {
  setUp(() {
    AppText.useBrandFonts = false;
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('a guest can book a pickup and get a label', (tester) async {
    await open(tester);
    await tap(tester, find.text('Pickup'));
    await tap(tester, find.text('Continue'));
    expect(find.text('Check the highlighted details.'), findsOneWidget);

    await fill(tester, 'Your name', 'Sam Rivers');
    await fill(tester, 'Phone', '4045550100');
    await fill(tester, 'Street address', '1 Peachtree St');
    await fill(tester, 'City', 'Atlanta');
    await fill(tester, 'ZIP code', '30303');
    await tap(tester, find.text('Continue'));

    await fill(tester, 'Recipient name or business', 'Coastal Prints');
    await fill(tester, 'Street address', '218 W Broughton St');
    await fill(tester, 'City', 'Savannah');
    await fill(tester, 'ZIP code', '31401');
    await tap(tester, find.text('Continue'));

    await tap(tester, find.text('Large'));
    await tap(tester, find.text('Continue'));
    expect(find.text('Large package'), findsOneWidget);
    await tap(tester, find.text('Book pickup'));

    expect(find.text('Pickup booked'), findsOneWidget);
    await tap(tester, find.text('Track this shipment'));
    expect(find.textContaining('Savannah'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sign-in returns to the page that asked for it', (tester) async {
    await open(tester);
    router.go('/bills');
    await settle(tester);
    expect(find.text('Welcome back'), findsOneWidget);
    await fill(tester, 'Email', 'dana@example.com');
    await fill(tester, 'Password', 'sample-password');
    await tap(tester, find.text('Sign in'));
    expect(find.text('Bills'), findsWidgets);
    expect(router.canPop(), isTrue);
  });

  testWidgets('a new email code can be requested after a short wait',
      (tester) async {
    await open(tester);
    router.go('/create-account');
    await settle(tester);
    await fill(tester, 'Full name', 'Sam Rivers');
    await fill(tester, 'Email', 'sam@example.com');
    await fill(tester, 'Password', 'sample-password');
    await tap(tester, find.text('Create account'));
    expect(find.text('Check your email'), findsOneWidget);
    expect(find.text('Send a new code'), findsNothing);
    for (var i = 0; i < 31; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tap(tester, find.text('Send a new code'));
    expect(find.textContaining('New code sent'), findsOneWidget);
    await fill(tester, '6-digit code', '123456');
    await tap(tester, find.text('Confirm email'));
    expect(find.text('Hi, Sam'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('customers cannot open team workspaces', (tester) async {
    await open(tester);
    await signIn(tester, 'dana@example.com');
    router.go('/admin');
    await settle(tester);
    expect(find.text('Automatic dispatch'), findsNothing);
    expect(find.text('Services'), findsWidgets);
  });

  testWidgets('a team member can only reach their workspace', (tester) async {
    await open(tester);
    await signIn(tester, 'staff@example.com');
    expect(find.text('Mailboxes'), findsOneWidget);
    router.go('/home');
    await settle(tester);
    expect(find.text('Mailboxes'), findsOneWidget);
  });

  testWidgets('admin assigns a waiting pickup to a free rider',
      (tester) async {
    await open(tester);
    await signIn(tester, 'admin@example.com');
    await tap(tester, find.text('Dispatch'));
    await tap(tester, find.text('Assign a rider'));
    await tap(tester, find.text('Imani Cole'));
    expect(find.text('Every pickup has a rider.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('a rider moves a job to the next step', (tester) async {
    await open(tester);
    await signIn(tester, 'rider@example.com');
    await tap(tester, find.text('Mark delivered'));
    await tap(tester, find.text('Mark delivered').last);
    expect(find.text('No open jobs'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  // Small phone, and large accessibility text: nothing may overflow.
  for (final (name, size, scale) in [
    ('small phone', const Size(320, 568), 1.0),
    ('large text', const Size(360, 740), 1.6),
    ('tablet', const Size(820, 1180), 1.0),
  ]) {
    testWidgets('every screen fits: $name', (tester) async {
      await open(tester, size: size, textScale: scale);
      Future<void> visit(String path) async {
        router.go(path);
        await settle(tester);
        for (final list in find.byType(Scrollable).evaluate().toList()) {
          final state = (list as StatefulElement).state as ScrollableState;
          if (state.mounted && state.position.hasContentDimensions) {
            state.position.jumpTo(state.position.maxScrollExtent);
          }
        }
        await settle(tester);
        fits(tester, path);
      }

      const open_ = [
        '/home', '/track', '/services', '/account', '/pickup', '/visit', //
        '/shipment/JB7K2M9QXW4T8RLA5C3N', '/shipment/NOPE123',
      ];
      for (final path in [
        ...open_,
        '/login',
        '/create-account',
        '/forgot-password',
      ]) {
        await visit(path);
      }
      await signIn(tester, 'dana@example.com');
      for (final path in [
        ...open_,
        '/shipments', '/appointments', '/mailbox', '/bills', '/profile', //
        '/notifications',
      ]) {
        await visit(path);
      }
    });

    testWidgets('team workspaces fit: $name', (tester) async {
      await open(tester, size: size, textScale: scale);
      for (final (email, tabs) in [
        ('rider@example.com', <String>[]),
        ('staff@example.com', ['Receive', 'Visits', 'Mailboxes']),
        ('admin@example.com', ['Dispatch', 'Shipments', 'Team']),
      ]) {
        await signIn(tester, email);
        fits(tester, email);
        for (final tab in tabs) {
          await tester.tap(find.text(tab).last);
          await settle(tester);
          fits(tester, '$email $tab');
        }
        await tester.tap(find.byTooltip('Sign out'));
        await settle(tester);
      }
    });
  }
}

/// Fails with the widget that overflowed.
void fits(WidgetTester tester, String where) {
  final error = tester.takeException();
  if (error == null) return;
  fail('$where: ${error is FlutterError ? error.toStringDeep() : error}');
}
